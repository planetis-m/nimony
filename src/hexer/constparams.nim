#
#
#           Hexer Compiler
#        (c) Copyright 2025 Andreas Rumpf
#
#    See the file "license.txt", included in this
#    distribution, for details about the copyright.
#

##[

Implements "pass by const" by introducing more hidden pointers.
We do this right before inlining and before codegen as it interacts with the
codegen's `maybeByConstRef` logic — and, unlike the raise lowering that used to
share this file, it cannot move ahead of `cps`: the state procs and init
wrappers `cps` generates have const-ref params of their own and need the same
derefs as everyone else's. See `eraiser.nim`, which absorbed the half that left.

]##

import std / [sets, tables, hashes, assertions, syncio]
include ".." / lib / nifprelude
include ".." / lib / compat2
import ".." / nimony / [nimony_model, decls, programs, typenav, sizeof, typeprops, builtintypes, xints, expreval]
import ".." / models / tags
import ".." / lib / intrinsics
import duplifier, passes
include ".." / nimony / nif_annotations

type
  Context = object
    constRefParams: HashSet[SymId]
    ptrSize, tmpCounter: int
    typeCache: TypeCache
    sizeofCache: SizeofCache  ## shared size-by-symbol memoization
    needsXelim: bool
    keepOverflowFlag: bool

when not defined(nimony):
  proc tr(c: var Context; dest: var TokenBuf; n: var Cursor)
    {.ensuresNif: addedAny(dest).}

proc passByConstRef(typ, pragmas: Cursor; ptrSize: int;
                    cache: var SizeofCache): bool =
  result = sizeof.passByConstRef(typ, pragmas, ptrSize, cache) or
           typeprops.isInheritable(typ, false)

proc passByConstRef(c: var Context; typ, pragmas: Cursor): bool =
  result = passByConstRef(typ, pragmas, c.ptrSize, c.sizeofCache)

type
  ArgRole* = enum
    argPlain        ## nothing to do here beyond walking into it
    argConstRef     ## has to arrive as an address
    argCompileTime  ## `typedesc`/`static`: a value with no runtime existence

  ArgWalker* = object
    ## Walks the formal parameters of a call's callee in step with its actuals.
    formals: Cursor   ## the formals not consumed yet
    byRefFirst: bool  ## the next formal is the first one and the routine
                      ## returns a location in it (`firstParamPassedByRef`)

proc initArgWalker*(params: Cursor): ArgWalker =
  ## `params` is the `(params …)` of the callee's type. It is only peeked
  ## into, never left.
  ArgWalker(formals: sub(params), byRefFirst: firstParamPassedByRef(params))

proc nextArgRole*(w: var ArgWalker; ptrSize: int; cache: var SizeofCache): ArgRole =
  ## Classify the next actual against the formal parameter list, advancing
  ## past the formal it consumed.
  ##
  ## Answers "how does this actual reach the callee?" — and `argConstRef` is
  ## the interesting one: the callee gets an address, so the actual needs
  ## storage to have an address of.
  ##
  ## Two walkers need this and must agree exactly, because both walk formals
  ## and actuals in step: `trCall` below, and `coro_transform`'s lifetime
  ## extension, which asks the same question a pass earlier to find out what a
  ## coroutine has to keep in its frame. A rule one of them has and the other
  ## lacks does not fail — it silently pairs an argument with the wrong
  ## parameter from that point on. So the rules live here once: a `varargs`
  ## formal serves every remaining actual and must not be advanced past; a
  ## closure's environment actual has no formal at all; the first parameter of
  ## a routine returning a location in it (`var T`, `lent T`, a view) arrives
  ## by reference; and the const-ref question is asked before the
  ## compile-time one. What the two walkers *do*
  ## with a role is where they are allowed to differ.
  if w.formals.hasMore:
    assert w.formals.isTagLit
    let previousFormalParam = w.formals
    let param = takeLocal(w.formals, SkipFinalParRi)
    let pk = param.typ.typeKind
    let forced = w.byRefFirst
    w.byRefFirst = false
    if forced:
      result = argConstRef
    elif pk in {MutT, OutT, LentT}:
      result = argPlain
    elif pk == VarargsT:
      w.formals = previousFormalParam
      result = argPlain
    elif passByConstRef(param.typ, param.pragmas, ptrSize, cache):
      result = argConstRef
    elif pk in {TypedescT, StaticT}:
      result = argCompileTime
    else:
      result = argPlain
  else:
    result = argPlain

proc rememberConstRefParams(c: var Context; params: Cursor) =
  if not params.isTagLit: return
  var byRefFirst = firstParamPassedByRef(params)
  var n = params
  n = sub(n) # skips (params; bounds the walk under vpr
  while n.hasMore:
    let r = takeLocal(n, SkipFinalParRi)
    let forced = byRefFirst
    byRefFirst = false
    if r.name.kind == SymbolDef and (forced or passByConstRef(c, r.typ, r.pragmas)):
      c.constRefParams.incl r.name.symId

proc trProcDecl(c: var Context; dest: var TokenBuf; n: var Cursor) =
  let decl = n
  var r = asRoutine(n)
  var c2 = Context(ptrSize: c.ptrSize, typeCache: move(c.typeCache),
    sizeofCache: move(c.sizeofCache), needsXelim: c.needsXelim)

  copyInto(dest, n):
    let isConcrete = c2.typeCache.takeRoutineHeader(dest, decl, n)
    if isConcrete:
      let symId = r.name.symId
      if isLocalDecl(symId):
        c2.typeCache.registerLocal(symId, r.kind, decl)
    if isConcrete and n.kind != DotToken:
      # No body (`.`): an importc or forward declaration stays bodyless.
      c2.typeCache.openScope()
      rememberConstRefParams c2, r.params
      let info = n.info
      copyIntoKind dest, StmtsS, info:
        if n.stmtKind == StmtsS:
          n.into:
            while n.hasMore:
              tr c2, dest, n
        else:
          tr c2, dest, n
      c2.typeCache.closeScope()
    else:
      takeTree dest, n
  c.typeCache = move(c2.typeCache)
  c.sizeofCache = move(c2.sizeofCache)
  c.needsXelim = c2.needsXelim

func yieldsAddress(n: Cursor): bool =
  ## Does this expression already evaluate to an address? Not the same question
  ## as "is its head an `addr`": `coro_transform`'s lifetime extension hands us
  ## `(expr (stmts (var tmp ...)) (haddr tmp))`, whose value is an address even
  ## though the tree it sits in is an `expr`.
  var n = n
  while n.exprKind == ExprX:
    inc n
    while not isLastSon(n): skip n
  result = n.exprKind in {AddrX, HaddrX}

proc bindToTemp(c: var Context; dest: var TokenBuf; n: var Cursor; typ: Cursor): SymId =
  ## `(stmts (var tmp TYP n))`, the statement part of the caller's `(expr …)`.
  let info = n.info
  c.needsXelim = true
  copyIntoKind dest, StmtsS, info:
    result = pool.symId("`constRefTemp." & $c.tmpCounter)
    inc c.tmpCounter
    copyIntoKind dest, VarS, info:
      addSymDef dest, result, info
      dest.addEmpty2 info # export marker, pragma
      copyTree dest, typ
      # value:
      tr c, dest, n

proc trConstRef(c: var Context; dest: var TokenBuf; n: var Cursor) =
  let info = n.info
  if yieldsAddress(n):
    # Already carries an address: this call is inside a coroutine, and
    # `coro_transform` gave the argument storage in the frame rather than let
    # us put it on a state proc's stack, which dies at the next suspension.
    tr c, dest, n
  elif constructsValue(n):
    # We cannot take the address of a literal so we have to copy it to a
    # temporary first:
    let argType = getType(c.typeCache, n)
    copyIntoKind dest, ExprX, info:
      let symId = bindToTemp(c, dest, n, argType)
      copyIntoKind dest, HaddrX, info:
        dest.addSymUse symId, info
  else:
    copyIntoKind dest, HaddrX, info:
      tr c, dest, n

proc locationOperands(params: Cursor): int =
  ## How many leading operands of the callee are locations (`intrinsics.ptLoc`):
  ## 0 unless it is a block-memory row. `params` is followed by the return type
  ## and the pragmas.
  result = 0
  var n = params
  skip n
  skip n
  if n.isTagLit:
    let row = extractPragma(n, IntrinsicP)
    if not cursorIsNil(row):
      let op = intrinsicOpByName(pool.strings[row.strId], icPortable)
      if op.isMemOp: result = memLocOperands(op)

proc namesLocation(n: Cursor): bool =
  ## Is `n` storage as it stands? A constructor is: every back end gives it a
  ## slot. A constant may be replaced by its value, so it is not.
  if n.kind == Symbol:
    let res = tryLoadSym(n.symId)
    result = res.status != LacksNothing or
      res.decl.symKind in {VarY, LetY, CursorY, PatternvarY, ParamY, ResultY,
                           GvarY, GletY, TvarY, TletY}
  else:
    result = n.exprKind in {DotX, DdotX, TupatX, AtX, ArratX, PatX, DerefX,
                            HderefX, HaddrX, OconstrX, AconstrX, TupconstrX}

proc foldSizes(c: var Context; dest: var TokenBuf; n: var Cursor) =
  ## Copies `n` with every known `sizeof` replaced by its value.
  if n.exprKind == SizeofX:
    var err = false
    let size = asSigned(getSize(n.childCursor, c.ptrSize, c.sizeofCache), err)
    if err:
      takeTree dest, n
    else:
      dest.addIntLit size, n.info
      skip n
  elif n.isTagLit:
    copyInto dest, n:
      while n.hasMore: foldSizes c, dest, n
  else:
    takeTree dest, n

proc constByteCount(c: var Context; n: Cursor): xint =
  ## The value of a byte count such as `3 * sizeof(T)`, NaN if it is not
  ## known here.
  var n = n
  var buf = createTokenBuf(8)
  foldSizes c, buf, n
  result = tryEvalOrdinal(c.ptrSize * 8, cursorAt(buf, 0))

proc needsTemp(c: var Context; n, typ, count: Cursor): bool =
  ## Must the operand `n` of a block-memory row be bound to a temporary? Never
  ## the written one: a `var` formal gets a location, or a pointer to one. A read
  ## value has the `sizeof(typ)` bytes of its type and no more, so a row that
  ## reads past them keeps its operand: it is a location seen through a
  ## conversion (`copyMemIns(d[0], int(ids[0]), n)`) or a mistake.
  if typ.typeKind in {MutT, OutT} or namesLocation(n): return false
  if cursorIsNil(count): return true
  let size = constByteCount(c, count)
  if not size.isNaN:
    return size <= getSize(typ, c.ptrSize, c.sizeofCache)
  var inner = n
  while inner.exprKind in {ConvX, HconvX, DconvX, CastX, BaseobjX, ParX, ExprX}:
    inner = inner.childCursor
    while not isLastSon(inner): skip inner
  result = not namesLocation(inner)

proc trCall(c: var Context; dest: var TokenBuf; n: var Cursor) =
  var fnType = skipProcTypeToParams(getType(c.typeCache, n.childCursor))
  assert fnType.tagEnum == ParamsTagId
  dest.addParLe(n.cursorTagId, n.info)
  n.into: # skip `(call)`
    tr c, dest, n # handle `fn`

    var w = initArgWalker(fnType)
    var locs = locationOperands(fnType)
    var count = default(Cursor)
    if locs > 0:
      var it = n
      for i in 0 ..< locs: skip it
      if it.hasMore: count = it
    while n.hasMore:
      let formal = w.formals
      case nextArgRole(w, c.ptrSize, c.sizeofCache)
      of argPlain:
        if locs > 0 and needsTemp(c, n, asLocal(formal).typ, count):
          let info = n.info
          copyIntoKind dest, ExprX, info:
            let tmp = bindToTemp(c, dest, n, asLocal(formal).typ)
            dest.addSymUse tmp, info
        else:
          tr c, dest, n
      of argConstRef: trConstRef c, dest, n
      of argCompileTime: skip n  # a compile-time value produces no code
      dec locs
    dest.addParRi(n.endInfo)

proc trLocal(c: var Context; dest: var TokenBuf; n: var Cursor) =
  let kind = n.symKind
  copyInto dest, n:
    c.typeCache.takeLocalHeader(dest, n, kind)
    tr(c, dest, n)

proc trScope(c: var Context; dest: var TokenBuf; n: var Cursor) =
  c.typeCache.openScope()
  dest.addParLe(n.cursorTagId, n.info)
  n.into:
    while n.hasMore:
      tr c, dest, n
  dest.addParRi()
  c.typeCache.closeScope()

proc trPragmaBlock(c: var Context; dest: var TokenBuf; n: var Cursor) =
  n.into: # pragmax
    let oldKeepOverflowFlag = c.keepOverflowFlag
    n.into: # pragmas
      while n.hasMore:
        if n.pragmaKind == KeepOverflowFlagP:
          c.keepOverflowFlag = true
        elif n.pragmaKind != CastP:
          bug "unknown pragma block: " & toString(n, false)
        skip n
    tr(c, dest, n)
    c.keepOverflowFlag = oldKeepOverflowFlag

proc checkedArithOp(c: var Context; dest: var TokenBuf; n: var Cursor) =
  let info = n.info
  dest.addParLe(ExprX, info)
  dest.addParLe(StmtsS, info)
  let typ = n.childCursor

  let target = pool.symId("`constRefTemp." & $c.tmpCounter)
  inc c.tmpCounter
  copyIntoKind dest, VarS, info:
    addSymDef dest, target, info
    dest.addEmpty2 info # export marker, pragma
    copyTree dest, typ
    dest.addDotToken() # value
  dest.addParLe(globalTags.registerTag("keepovf"), info)
  dest.copyInto n:
    tr(c, dest, n) # type
    tr(c, dest, n) # operand A
    tr(c, dest, n) # operand B
  dest.addSymUse target, info
  dest.addParRi() # "keepovf"
  dest.addParRi() # stmts
  dest.addSymUse target, info
  dest.addParRi() # expr
  c.needsXelim = true

proc trObjConstr(c: var Context; dest: var TokenBuf; n: var Cursor) =
  takeInto dest, n:
    takeTree dest, n # type
    while n.hasMore:
      if n.substructureKind == KvU:
        takeInto dest, n:
          takeTree dest, n # key
          tr c, dest, n
          if n.hasMore:
            # optional inheritance
            takeTree dest, n
      else:
        # V-Table:
        takeTree dest, n

proc tr(c: var Context; dest: var TokenBuf; n: var Cursor) =
  case n.kind
  of Symbol:
    if c.constRefParams.contains(n.symId):
      copyIntoKind dest, DerefX, n.info:
        dest.addSubtree n
    else:
      dest.addSubtree n
    inc n
  of SymbolDef, Ident, IntLit, UIntLit, FloatLit, CharLit, StrLit, UnknownToken, DotToken, EofToken:
    takeTree dest, n
  of TagLit:
    let ek = n.exprKind
    case ek
    of CallKinds:
      trCall c, dest, n
    of PragmaxX:
      trPragmaBlock c, dest, n
    of AddX, SubX, MulX, DivX, ModX:
      # `overflowFlag()` reports the last signed `+`, `-` or `*`
      # (`doc/language.md`, "Signed overflow"): `div`, `mod`, unsigned and
      # float arithmetic stay plain, as outside the block.
      if c.keepOverflowFlag and ek in {AddX, SubX, MulX} and
          toTypeImpl(n.childCursor).typeKind == IntT:
        checkedArithOp c, dest, n
      else:
        copyInto dest, n:
          while n.hasMore: tr c, dest, n
    of DotX:
      takeInto dest, n:
        tr c, dest, n
        while n.hasMore:
          dest.takeTree n
    of OconstrX:
      trObjConstr c, dest, n
    else:
      case n.stmtKind
      of ProcS, FuncS, MethodS, ConverterS:
        trProcDecl c, dest, n
      of LocalDecls:
        trLocal c, dest, n
      of ScopeS:
        trScope c, dest, n
      of MacroS, TemplateS, TypeS:
        takeTree dest, n
      of CallS, CmdS, IteratorS, BlockS, EmitS, AsgnS, IfS, WhenS, BreakS,
         ContinueS, ForS, WhileS, CoroforS, CaseS, RetS, RaiseS, TryS,
         YldS, StmtsS, AlwaysS,
         PragmasS, PragmaxS, InclS, ExclS, IncS, DecS, IncludeS, ImportS,
         ImportasS, FromimportS, ImportexceptS, ExportS, ExportexceptS,
         CommentS, DiscardS, UnpackdeclS, AssumeS, AssertS, InvariantS, CallstrlitS,
         InfixS, PrefixS, HcallS, StaticstmtS, BindS, MixinS, UsingS,
         AsmS, DeferS, LabS, JmpS, NoStmt:
        # generic container: copy the head and recurse into the children
        copyInto dest, n:
          while n.hasMore: tr c, dest, n
  else:
    raiseAssert "BUG: unexpected ParRi in constparams.tr" # classic ParRi only

proc injectConstParamDerefs*(pass: var Pass; ptrSize: int; needsXelim: var bool) =
  var n = pass.n  # Extract cursor locally
  var c = Context(ptrSize: ptrSize, typeCache: createTypeCache(pass.bits),
                  needsXelim: needsXelim)
  c.typeCache.openScope()
  tr(c, pass.dest, n)  # Write to pass.dest
  c.typeCache.closeScope()
  needsXelim = c.needsXelim
