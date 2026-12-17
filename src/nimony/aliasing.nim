#
#
#           Nimony contract prover: aliasing
#        (c) Copyright 2026 Andreas Rumpf
#
#    See the file "license.txt", included in this
#    distribution, for details about the copyright.
#

## Which variables the contract prover may keep facts about, and which
## writes can change a variable without naming it (doc/language.md,
## "Aliasing").
##
## A variable is *owned* when nothing but a write that names it can change
## it: a local, `result`, a parameter that is not `var`, `out` or `lent`.
## Every other variable is *shared*: a global, a `var`/`out`/`lent`
## parameter, a local whose address is taken, a local a nested routine names.
## What is known about a shared variable lasts until the next *barrier*:
##
## - a call of a routine that is not a `func` (a `func` writes nothing but
##   the variables it is handed as `var`, see doc/language.md, "Func");
## - a write through a `ptr`, a `ref` or a view;
## - a write to a global or a `var` parameter, which may be another name
##   of a different shared variable;
## - the destruction of a local whose `=destroy` is not a `func`;
## - a `yield`, where the caller's loop body runs.
##
## A barrier keeps what is known about the variables it writes by name: the
## write itself accounts for them.

import std / [assertions, tables, hashes, sets]
include ".." / lib / nifprelude
include ".." / lib / compat2
import ".." / lib / symparser
import nimony_model, decls, programs, typenav, typeprops

type
  WrittenRoot* = object
    sym*: SymId     ## the variable the write is to; `NoSymId` if the written
                    ## location is part of no variable (it lies behind a
                    ## `ptr`, a `ref` or a view)
    barrier*: bool  ## the write can change a variable without naming it

proc isSharedStorage*(tc: var TypeCache; s: SymId): bool =
  ## Can a write to the variable `s` be seen under another name? A global and
  ## a `var`, `out` or `lent` parameter can. A local cannot: two named
  ## variables never share storage, and an address taken of a local only
  ## makes a pointer, which no fact is about.
  let li = getLocalInfo(tc, s)
  case li.kind
  of NoSym:
    # not declared in the scopes we are in: another module's global, or a
    # local of a body that is only being scanned ahead
    result = not isLocalName(pool.syms[s])
  of GvarY, TvarY, GletY, TletY:
    result = true
  of ParamY:
    result = li.typ.typeKind in {MutT, OutT, LentT}
  else:
    result = false

proc routineParams(tc: var TypeCache; fn: Cursor; tt: var Cursor): Cursor =
  ## The `(params …)` of the routine the callee `fn` names, `tt` its type; a
  ## nil cursor for a routine value or a symbol that does not load.
  result = default(Cursor)
  if fn.isSymbol and (getLocalInfo(tc, fn.symId).kind != NoSym or
      tryLoadSym(fn.symId).status == LacksNothing):
    tt = getType(tc, fn)
    if tt.stmtKind in {ProcS, FuncS, IteratorS, ConverterS, MethodS}:
      let p = skipProcTypeToParams(tt)
      if p.isParamsTag: result = p

proc isBarrierCallee*(tc: var TypeCache; fn: Cursor): bool =
  ## Is a call of `fn` a barrier? Only a `func` is not: everything else may
  ## write a global or what lies behind a `ref`. A method runs an override
  ## that is not known here, and a routine value any routine.
  var tt = default(Cursor)
  let params = routineParams(tc, fn, tt)
  if cursorIsNil(params) or tt.stmtKind == MethodS:
    result = true
  else:
    var pragmas = params
    skip pragmas # params
    skip pragmas # return type
    result = calleeEffect(tt, pragmas) == HasSideEffect

proc resultOutsideFirstArg*(tc: var TypeCache; call: Cursor): bool =
  ## Does the call take its first argument by value? Then a `var T` it returns
  ## is no part of that argument's own storage, which is read-only to the
  ## callee: it lies behind a pointer the argument holds (`s[i]` for a `seq`).
  var n = call
  inc n
  var tt = default(Cursor)
  var params = routineParams(tc, n, tt)
  result = false
  if not cursorIsNil(params) and tt.stmtKind != MethodS:
    params = sub(params)
    if params.hasMore:
      result = takeLocal(params, SkipFinalParRi).typ.typeKind notin {MutT, OutT, LentT}

proc writtenRootOf*(tc: var TypeCache; loc: Cursor;
                    inits: Table[SymId, Cursor]): WrittenRoot =
  ## The variable a write to the location `loc` is to. A field, a tuple field
  ## and an array element are part of their variable. So is what a routine
  ## returns as `var T` from its first argument: an element of a `seq` or a
  ## `string`. An inline temp stands for the location it was bound to
  ## (`inits`). A location behind a `ptr`, a `ref` or a view is part of no
  ## variable; a write to it is a barrier.
  var n = loc
  var guard = 0
  result = WrittenRoot(sym: NoSymId, barrier: true)
  while guard < 64:
    inc guard
    if n.kind == Symbol:
      if n.symId in inits:
        n = inits.getOrQuit(n.symId)
        continue
      return WrittenRoot(sym: n.symId, barrier: isSharedStorage(tc, n.symId))
    if not n.isTagLit: return
    case n.exprKind
    of DotX, TupatX, ArratX, AtX, HaddrX, HderefX:
      inc n
    of ConvKinds:
      inc n
      skip n # type
    of BaseobjX:
      inc n
      skip n # type
      skip n # intlit
    of CallKinds:
      inc n
      var tt = default(Cursor)
      var params = routineParams(tc, n, tt)
      # an override may return a location from anywhere
      if cursorIsNil(params) or tt.stmtKind == MethodS: return
      params = sub(params)
      if not params.hasMore: return
      var t = takeLocal(params, SkipFinalParRi).typ
      if t.typeKind notin {MutT, OutT}:
        # by value: the result lies in what the argument owns, unless the
        # argument is itself only a pointer or a view
        if t.typeKind == SinkT: t = sub(t)
        if t.typeKind in {PtrT, RefT, PointerT, CstringT, LentT} or isViewType(t):
          return
      skip n # fn
      if not n.hasMore: return
    else:
      return

func isRvalueBase(loc: Cursor): bool =
  ## Is the location `loc` rooted in no variable at all, but in a temporary
  ## value (a constructor, a literal)? A write to it is seen by nobody.
  var n = loc
  var guard = 0
  result = false
  while guard < 64:
    inc guard
    if n.kind == Symbol: return false
    if not n.isTagLit: return true
    case n.exprKind
    of DotX, TupatX, ArratX, AtX, HaddrX, HderefX, DerefX, PatX, DdotX, AddrX:
      inc n
    of ConvKinds:
      inc n
      skip n
    of BaseobjX:
      inc n
      skip n
      skip n
    of CallKinds:
      return false
    else:
      return true

proc isBarrierCall*(tc: var TypeCache; call: Cursor; inits: Table[SymId, Cursor];
                    named: var seq[SymId]): bool =
  ## Is the call `call` a barrier, by its callee or by what it is handed as
  ## `var`? `named` receives the variables it writes by name.
  var n = call
  inc n
  var tt = default(Cursor)
  var params = routineParams(tc, n, tt)
  result = isBarrierCallee(tc, n)
  if cursorIsNil(params) and n.isSymbol and getLocalInfo(tc, n.symId).kind != NoSym:
    # a routine value: its type still tells which arguments are `var`
    let p = skipProcTypeToParams(getType(tc, n))
    if p.isParamsTag: params = p
  let known = not cursorIsNil(params)
  if known: params = sub(params)
  skip n # fn
  while n.hasMore:
    var isVar = n.exprKind == HaddrX
    if known and params.hasMore:
      let prev = params
      let t = takeLocal(params, SkipFinalParRi).typ
      if t.typeKind in {MutT, OutT}: isVar = true
      elif t.typeKind == VarargsT: params = prev
    if isVar and not isRvalueBase(n):
      let w = writtenRootOf(tc, n, inits)
      if w.barrier: result = true
      if w.sym != NoSymId: named.add w.sym
    skip n

# --- The variables whose address is taken or that a nested routine names ---
#
# One walk answers two questions. The prover's: which locals are shared
# because their address is taken anywhere (`addr x`) or a nested routine
# names them. And the optimizer's (`(aliased)`, doc/tags.md), which is wider
# in one way: a pointer handed to a callee that keeps it (doc/language.md,
# "Aliasing": "a routine that keeps the address of its `var` parameter past
# the call is as unsafe as one that keeps the address of a local") leaves a
# pointer behind that a later store or call can write through. A routine's
# parameters that escape this way are themselves `(aliased)`, so a caller
# reads from the callee's declaration whether handing it a location by
# address leaves a pointer behind.

type
  EscapeInfo* = object
    ## The module's routines and what is known of their escaping locals.
    ## Without `active` only the prover's question is answered.
    active*: bool
    routines*: Table[SymId, Cursor]     ## routine name -> its declaration
                                        ## (`collectAccessors` fills it)
    memo: Table[SymId, HashSet[SymId]]  ## routine -> its escaping locals/params
    # Tarjan's walk over the module's call graph: the routines of one cycle
    # count as unknown callees of each other, whichever is reached first
    index, low: Table[SymId, int]
    counter: int
    stack: seq[SymId]
    onStack: HashSet[SymId]
    walking: seq[SymId]                 ## the routines whose bodies are walked
    inCycle: HashSet[SymId]             ## the cycle being computed again
    thisModule*: string

  AliasWalk = object
    types: Table[SymId, Cursor]         ## the routine's locals -> their types
    shared: HashSet[SymId]              ## the prover's: address taken, or
                                        ## named by a nested routine
    escaped: HashSet[SymId]             ## `(aliased)`

proc isLocation(n: Cursor): bool =
  ## A variable or a path into one: something `haddr` can take.
  var n = n
  while true:
    if n.kind == Symbol: return true
    if n.kind != TagLit: return false
    let k = n.exprKind
    if k in {DotX, TupatX, ArratX, AtX}:
      inc n
    else:
      return k in {DdotX, HderefX, DerefX, PatX}

proc escapedOf(tc: var TypeCache; ei: var EscapeInfo; s: SymId): HashSet[SymId]

proc routineDecl(ei: EscapeInfo; s: SymId; isOwn: var bool): Cursor =
  ## The declaration of the routine `s`; nil for a local (a routine value).
  result = default(Cursor)
  isOwn = false
  if isLocalName(pool.syms[s]): return
  if ei.routines.hasKey(s):
    isOwn = true
    result = ei.routines.getOrQuit(s)
  elif pool.symModule(s) == ei.thisModule:
    # one of ours not indexed: what the frontend published has no
    # `(aliased)` written into it
    discard
  else:
    let res = tryLoadSym(s)
    if res.status == LacksNothing and res.decl.symKind.isRoutine:
      result = res.decl

proc nthParam(params: Cursor; idx: int): Cursor =
  ## The `idx`-th `(param …)`, the last one again for a `varargs` tail; nil
  ## past the end.
  result = default(Cursor)
  if not params.isParamsTag: return
  var p = params
  p = sub(p)
  var i = 0
  var last = default(Cursor)
  while p.hasMore:
    last = p
    if i == idx: return p
    skip p
    inc i
  if not cursorIsNil(last) and asLocal(last).typ.typeKind == VarargsT:
    result = last

proc paramEscapes(tc: var TypeCache; ei: var EscapeInfo; fn: SymId; idx: int;
                  paramType: var Cursor): bool =
  ## Does the callee `fn` keep the address of its `idx`-th parameter past the
  ## call? Unknown callees do: a routine value, a method, an extern routine,
  ## one being computed. `paramType` receives the parameter's type, nil when
  ## unknown.
  paramType = default(Cursor)
  var isOwn = false
  let decl = routineDecl(ei, fn, isOwn)
  if cursorIsNil(decl): return true
  let r = asRoutine(decl, SkipInclBody)
  let p = nthParam(r.params, idx)
  if not cursorIsNil(p): paramType = asLocal(p).typ
  if r.exported.isTagLit:
    # a magic: the compiler's own operation, it keeps nothing
    return false
  if r.kind == MethodY or hasPragma(r.pragmas, ImportcP) or
      hasPragma(r.pragmas, ImportcppP) or hasPragma(r.pragmas, ImportjsP) or
      r.body.kind == DotToken or cursorIsNil(p):
    return true
  let psym = asLocal(p).name
  if psym.kind != SymbolDef: return true
  if isOwn:
    if fn in ei.inCycle: return true
    if fn notin ei.onStack and not ei.memo.hasKey(fn):
      discard escapedOf(tc, ei, fn)
    if fn in ei.onStack:
      # a cycle through the routine being walked: computed again once it is
      # complete, with every routine of it an unknown callee
      if ei.walking.len > 0:
        let cur = ei.walking[^1]
        ei.low[cur] = min(ei.low.getOrQuit(cur), ei.low.getOrQuit(fn))
      return true
    result = psym.symId in ei.memo.getOrQuit(fn)
  else:
    result = hasPragma(asLocal(p).pragmas, AliasedP)

proc paramEscapes(tc: var TypeCache; ei: var EscapeInfo; fn: Cursor; idx: int;
                  paramType: var Cursor): bool =
  if fn.isSymbol:
    result = paramEscapes(tc, ei, fn.symId, idx, paramType)
  else:
    paramType = default(Cursor)
    result = true

proc standsForLocation(ei: EscapeInfo; init: Cursor): bool =
  ## Does an inline temp bound to `init` name a location (a path into a
  ## variable, an address, the `var T`/`lent T` result of a call) rather than
  ## hold a value of its own?
  if isLocation(init) or init.exprKind in {HaddrX, AddrX}:
    result = true
  elif init.exprKind in ConvKinds:
    var i = init.childCursor
    skip i # type
    result = standsForLocation(ei, i)
  elif init.exprKind in CallKinds:
    let fn = init.childCursor
    result = true
    if fn.isSymbol:
      var isOwn = false
      let decl = routineDecl(ei, fn.symId, isOwn)
      if not cursorIsNil(decl):
        result = asRoutine(decl).retType.typeKind in {MutT, OutT, LentT}
  else:
    result = false

proc addrRoot(tc: var TypeCache; ei: var EscapeInfo; n: Cursor;
              inits: Table[SymId, Cursor]; followVarResults: bool): SymId =
  ## The variable whose own storage the operand `n` of an `addr` lies in. A
  ## call is followed into its first argument, an inline temp into what it
  ## stands for; a dereference ends the walk, and so does a call that takes
  ## its first argument by value: what it returns lies in the buffer that
  ## argument points to (`addr s[0]` for a `seq`).
  ##
  ## With `followVarResults`, for a pointer that may outlive its expression:
  ## a call returning `var T`/`lent T` is followed into its first argument
  ## also when that is passed by value, if the callee keeps its address
  ## (doc/language.md, "Var return type": such a first parameter is passed by
  ## reference), and an inline temp holding a value is storage of its own.
  result = NoSymId
  var r = n
  var guard = 0
  while guard < 64:
    inc guard
    if r.isSymbol:
      if r.symId in inits:
        let init = inits.getOrQuit(r.symId)
        if followVarResults and not standsForLocation(ei, init): return r.symId
        r = init
        continue
      return r.symId
    if not r.isTagLit: return NoSymId
    case r.exprKind
    of DotX, TupatX, ArratX, AtX, AddrX, HaddrX, HderefX:
      r = r.childCursor
    of ConvKinds:
      r = r.childCursor
      skip r # type
    of BaseobjX:
      r = r.childCursor
      skip r # type
      skip r # intlit
    of CallKinds:
      if followVarResults:
        var fn = r.childCursor
        var pt = default(Cursor)
        let esc = paramEscapes(tc, ei, fn, 0, pt)
        if not cursorIsNil(pt) and pt.typeKind notin {MutT, OutT} and not esc:
          return NoSymId
        skip fn
        if not fn.hasMore: return NoSymId
        r = fn
      else:
        if resultOutsideFirstArg(tc, r): return NoSymId
        r = r.childCursor
        skip r # fn
        if not r.hasMore: return NoSymId
    else:
      return NoSymId

proc collectDefs(n: var Cursor; defs: var HashSet[SymId]) =
  if n.kind == SymbolDef:
    defs.incl n.symId
    inc n
  elif n.isTagLit:
    n.into:
      while n.hasMore: collectDefs(n, defs)
  else:
    inc n

proc markUses(n: var Cursor; defs: HashSet[SymId]; dest: var HashSet[SymId]) =
  if n.kind == Symbol:
    # a local name the routine does not declare is a local of an enclosing one
    if n.symId notin defs and isLocalName(pool.syms[n.symId]):
      dest.incl n.symId
    inc n
  elif n.isTagLit:
    n.into:
      while n.hasMore: markUses(n, defs, dest)
  else:
    inc n

proc isByAddrType(t: Cursor): bool {.inline.} =
  not cursorIsNil(t) and t.typeKind in {MutT, OutT, LentT}

proc markEscaped(tc: var TypeCache; ei: var EscapeInfo; w: var AliasWalk;
                 inits: Table[SymId, Cursor]; n: Cursor) =
  let r = addrRoot(tc, ei, n, inits, true)
  if r != NoSymId: w.escaped.incl r

proc aliasWalk(tc: var TypeCache; ei: var EscapeInfo; w: var AliasWalk;
               inits: var Table[SymId, Cursor]; n: var Cursor; bound = false) =
  ## Flow-insensitive: a pointer taken late in a loop counts for the whole
  ## body. `inits` receives what the inline temps stand for. `bound`: `n` is
  ## bound by address where it stands (a call argument, the operand of an
  ## `hderef`, what an inline temp stands for), so an `haddr` there does not
  ## escape by itself.
  if not n.isTagLit or n.substructureKind == PragmasU:
    skip n
    return
  let sk = n.stmtKind
  if sk in {ProcS, FuncS, IteratorS, ConverterS, MethodS}:
    # a nested routine: the enclosing locals it names are shared, and its
    # own locals are its own business (`escapedOf` walks it for `(aliased)`;
    # `lambdalifting` turns what it captures into fields of an environment)
    var defs = initHashSet[SymId]()
    var r = n
    collectDefs(r, defs)
    r = n
    markUses(r, defs, w.shared)
    skip n
    return
  let active = ei.active
  if sk in {TemplateS, MacroS, TypeS}:
    # nothing in here runs
    ei.active = false
  case n.exprKind
  of AddrX:
    let r = addrRoot(tc, ei, n.childCursor, inits, false)
    if r != NoSymId: w.shared.incl r
    if ei.active: markEscaped(tc, ei, w, inits, n.childCursor)
  of HaddrX:
    # a hidden pointer that is not just handed on (a `var T` result, a view)
    if ei.active and not bound: markEscaped(tc, ei, w, inits, n.childCursor)
  else: discard
  if n.symKind in {LetY, CursorY, VarY, ResultY, PatternvarY} and
      n.childCursor.kind == SymbolDef:
    let local = asLocal(n)
    let name = local.name.symId
    w.types[name] = local.typ
    let isInline = hasPragma(local.pragmas, InlineP)
    if isInline and n.symKind in {LetY, CursorY, VarY}:
      inits[name] = local.val
    n.into:
      skip n # name
      while n.hasMore:
        aliasWalk(tc, ei, w, inits, n, bound = isInline)
  elif ei.active and n.exprKind in CallKinds:
    # A location handed to the callee by address escapes if the callee keeps
    # its address. So does one bound to a by-value parameter the callee keeps
    # the address of: it may be passed by reference.
    n.into:
      let fn = n
      aliasWalk(tc, ei, w, inits, n) # the callee
      var idx = 0
      while n.hasMore:
        var pt = default(Cursor)
        let esc = paramEscapes(tc, ei, fn, idx, pt)
        let unknownType = cursorIsNil(pt)
        var byAddr = n.exprKind == HaddrX or isByAddrType(pt)
        if not byAddr and unknownType and n.isSymbol:
          byAddr = isByAddrType(w.types.getOrDefault(n.symId))
        if esc and (byAddr or (not unknownType and isLocation(n))):
          markEscaped(tc, ei, w, inits, n)
        aliasWalk(tc, ei, w, inits, n, bound = byAddr)
        inc idx
  else:
    let inner = n.exprKind == HderefX # `(hderef (haddr x))` is `x`
    n.into:
      while n.hasMore: aliasWalk(tc, ei, w, inits, n, bound = inner)
  ei.active = active

proc collectAliased*(tc: var TypeCache; n: var Cursor;
                     inits: var Table[SymId, Cursor]; dest: var HashSet[SymId]) =
  ## Pre-pass over a routine body: the locals that are shared because their
  ## address is taken anywhere in it (`addr x`, `unsafeAddr x`) or because a
  ## nested routine names them. Flow-insensitive: a pointer taken late in a
  ## loop counts for the whole body. `inits` receives what the inline temps
  ## stand for.
  var ei = EscapeInfo(active: false)
  var w = AliasWalk(shared: move dest)
  aliasWalk(tc, ei, w, inits, n)
  dest = move w.shared

proc walkRoutine(tc: var TypeCache; ei: var EscapeInfo; r: Routine): HashSet[SymId] =
  var w = AliasWalk()
  if r.params.isParamsTag:
    var p = r.params
    p = sub(p)
    while p.hasMore:
      let param = takeLocal(p, SkipFinalParRi)
      if param.name.kind == SymbolDef:
        w.types[param.name.symId] = param.typ
  var inits = initTable[SymId, Cursor]()
  var body = r.body
  let active = ei.active
  ei.active = true
  aliasWalk(tc, ei, w, inits, body)
  ei.active = active
  result = ensureMove w.escaped

proc escapedOf(tc: var TypeCache; ei: var EscapeInfo; s: SymId): HashSet[SymId] =
  ## The locals and parameters of the module's routine `s` a pointer to may
  ## outlive the expression that makes it. Empty while `s` is part of a cycle
  ## of calls still being walked; `ei.memo` has the final answer.
  if ei.memo.hasKey(s): return ei.memo.getOrQuit(s)
  result = initHashSet[SymId]()
  let decl = ei.routines.getOrDefault(s)
  if cursorIsNil(decl) or s in ei.onStack or s in ei.inCycle: return
  let r = asRoutine(decl, SkipInclBody)
  if r.isGeneric or r.body.kind == DotToken or hasPragma(r.pragmas, AssemblerP):
    ei.memo[s] = result
    return
  ei.index[s] = ei.counter
  ei.low[s] = ei.counter
  inc ei.counter
  ei.stack.add s
  ei.onStack.incl s
  ei.walking.add s
  var esc = walkRoutine(tc, ei, r)
  discard ei.walking.pop()
  if ei.walking.len > 0:
    let caller = ei.walking[^1]
    ei.low[caller] = min(ei.low.getOrQuit(caller), ei.low.getOrQuit(s))
  if ei.low.getOrQuit(s) == ei.index.getOrQuit(s):
    var members: seq[SymId] = @[]
    while true:
      let m = ei.stack.pop()
      ei.onStack.excl m
      members.add m
      if m == s: break
    if members.len == 1:
      ei.memo[s] = esc
    else:
      # every routine of the cycle again, the others as unknown callees: the
      # same answer whichever of them the walk reached first
      for m in members: ei.inCycle.incl m
      for m in members:
        ei.memo[m] = walkRoutine(tc, ei, asRoutine(ei.routines.getOrQuit(m), SkipInclBody))
      ei.inCycle.clear()
    result = ei.memo.getOrQuit(s)

proc toplevelWalk(tc: var TypeCache; ei: var EscapeInfo; w: var AliasWalk;
                  n: var Cursor; inits: var Table[SymId, Cursor]) =
  if n.stmtKind in {StmtsS, PragmaxS}:
    n.into:
      while n.hasMore: toplevelWalk(tc, ei, w, n, inits)
  elif n.stmtKind in {ProcS, FuncS, IteratorS, ConverterS, MethodS, MacroS,
                      TemplateS, TypeS}:
    skip n
  else:
    aliasWalk(tc, ei, w, inits, n)

proc collectAliasedToplevel*(tc: var TypeCache; ei: var EscapeInfo; n: var Cursor;
                             inits: var Table[SymId, Cursor];
                             dest, escaped: var HashSet[SymId]) =
  ## `collectAliased` for the module's own statements; its routines have
  ## their own. `escaped` receives every local and parameter of the module a
  ## pointer to may outlive the expression that makes it: what `(aliased)`
  ## marks. `ei.routines` must hold the module's routines.
  var w = AliasWalk(shared: move dest)
  ei.active = true
  toplevelWalk(tc, ei, w, n, inits)
  dest = move w.shared
  for s in w.escaped: escaped.incl s
  var syms: seq[SymId] = @[]
  for s in ei.routines.keys: syms.add s
  for s in syms:
    for e in escapedOf(tc, ei, s): escaped.incl e
