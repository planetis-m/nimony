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

The operands of a block-memory intrinsic with a byte count (`intrinsics.ptSpan`)
are passed by address here too: they are declared as locations, but the row works
on the memory that starts there.

]##

import std / [sets, tables, hashes, assertions, syncio]
include ".." / lib / nifprelude
include ".." / lib / compat2
import ".." / nimony / [nimony_model, decls, programs, typenav, sizeof, typeprops, builtintypes, xints]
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

proc addTempAddr(c: var Context; dest: var TokenBuf; n: var Cursor; typ: Cursor;
                 addrKind: ExprKind) =
  ## `(expr (stmts (var tmp TYP N)) (ADDRKIND tmp))`: storage for the value `n`.
  let info = n.info
  c.needsXelim = true
  copyIntoKind dest, ExprX, info:
    let symId = pool.symId("`constRefTemp." & $c.tmpCounter)
    inc c.tmpCounter
    copyIntoKind dest, StmtsS, info:
      copyIntoKind dest, VarS, info:
        addSymDef dest, symId, info
        dest.addEmpty2 info # export marker, pragma
        copyTree dest, typ
        # value:
        tr c, dest, n
    copyIntoKind dest, addrKind, info:
      dest.addSymUse symId, info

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
    addTempAddr c, dest, n, argType, HaddrX
  else:
    copyIntoKind dest, HaddrX, info:
      tr c, dest, n

proc spanOperands(callee: Cursor): int =
  ## How many leading operands of a call to `callee` are the start of a memory
  ## span (`intrinsics.ptSpan`).
  result = 0
  if callee.kind == Symbol:
    let res = tryLoadSym(callee.symId)
    if res.status == LacksNothing and res.decl.symKind.isRoutine:
      let name = extractPragma(asRoutine(res.decl, SkipExclBody).pragmas, IntrinsicP)
      if not cursorIsNil(name) and name.isStringLit:
        let op = intrinsicOpByName(pool.strings[name.strId], icPortable)
        if op.isSpanOp: result = memLocOperands(op)

proc keepsBits(c: var Context; dest, src: Cursor): bool =
  ## Is a value of type `src` converted to `dest` still the same bytes?
  var isDistinct = false
  let d = toTypeImpl(skipDistinct(dest, isDistinct))
  let s = toTypeImpl(skipDistinct(src, isDistinct))
  if d.typeKind != s.typeKind and
      (d.typeKind in {BoolT, FloatT} or s.typeKind == FloatT):
    # `bool(x)` and `cast[bool](x)` give 0 or 1
    result = false
  else:
    let size = getSize(src, c.ptrSize, c.sizeofCache)
    result = not size.isNaN and size == getSize(dest, c.ptrSize, c.sizeofCache)

proc spanLoc(c: var Context; n: Cursor): Cursor =
  ## The location that `n` names, seen through conversions that keep its bytes, or
  ## a nil cursor if `n` is only a value.
  result = n
  while true:
    case result.kind
    of Symbol:
      let res = tryLoadSym(result.symId)
      if res.status == LacksNothing and
          (not res.decl.symKind.isLocal or res.decl.symKind == EfldY):
        result = default(Cursor)               # an enum field, a proc
      return
    of TagLit:
      case result.exprKind
      of ParX:
        inc result
      of DconvX:
        inc result
        skip result
      of CastX, ConvX, HconvX:
        inc result
        let destType = result
        skip result
        if not keepsBits(c, destType, getType(c.typeCache, result)):
          return default(Cursor)
      of DerefX, HderefX, DdotX, PatX, AtX:
        return
      of DotX, TupatX, ArratX:
        if cursorIsNil(spanLoc(c, result.childCursor)): result = default(Cursor)
        return
      of BaseobjX:
        var obj = result.childCursor
        skip obj                               # type
        skip obj                               # inheritance distance
        if cursorIsNil(spanLoc(c, obj)): result = default(Cursor)
        return
      of NoExpr, ErrX, SufX, AddrX, NilX, InfX, NeginfX, NanX, FalseX, TrueX, AndX, OrX,
         XorX, NotX, NegX, SizeofX, AlignofX, OffsetofX, OconstrX, AconstrX, BracketX,
         CurlyX, CurlyatX, KvX, OvfX, AddX, SubX, MulX, DivX, ModX, ShrX, ShlX, BitandX,
         BitorX, BitxorX, BitnotX, EqX, NeqX, LeX, LtX, CallX, CmdX, CchoiceX, OchoiceX,
         PragmaxX, StaticX, QuotedX, HaddrX, NewrefX, NewobjX, TupX, TupconstrX,
         SetconstrX, TabconstrX, AshrX, CallstrlitX, InfixX, PrefixX, HcallX, CompilesX,
         DeclaredX, DefinedX, AstToStrX, BindSymX, BindSymNameX, InstanceofX, ProccallX,
         HighX, LowX, TypeofX, UnpackX, FieldsX, FieldpairsX, EnumtostrX, IsmainmoduleX,
         InstantiationinfoX, DefaultobjX, DefaulttupX, DefaultdistinctX, DelayX,
         Delay0X, SuspendX, ExprX, DoX, PlussetX, MinussetX, MulsetX, XorsetX, EqsetX,
         LesetX, LtsetX, InsetX, CardX, SuccX, PredX, EmoveX, DestroyX, DupX, CopyX,
         WasmovedX, SinkhX, TraceX, InternalTypeNameX, InternalFieldPairsX, FailedX,
         IsX, EnvpX, ToClosureX, PluginCallX, CanFormCyclesX, SupportsCopyMemX:
        return default(Cursor)
    else:
      return default(Cursor)

proc trSpanOperand(c: var Context; dest: var TokenBuf; n: var Cursor; formal: Cursor) =
  ## `n` as the address of the memory a block-memory row works on.
  let info = n.info
  if formal.typeKind in {MutT, OutT}:
    copyIntoKind dest, AddrX, info:
      if n.exprKind == HaddrX:
        n.into:
          tr c, dest, n
      else:
        # a pointer already: a `var` parameter, a call that returns `var T`
        copyIntoKind dest, DerefX, info:
          tr c, dest, n
  else:
    var loc = spanLoc(c, n)
    if cursorIsNil(loc):
      addTempAddr c, dest, n, formal, AddrX
    else:
      copyIntoKind dest, AddrX, info:
        tr c, dest, loc
      skip n, SkipFull # translated from `loc`, without the conversions around it

proc trCall(c: var Context; dest: var TokenBuf; n: var Cursor) =
  var spans = spanOperands(n.childCursor)
  var fnType = skipProcTypeToParams(getType(c.typeCache, n.childCursor))
  assert fnType.tagEnum == ParamsTagId
  dest.addParLe(n.cursorTagId, n.info)
  n.into: # skip `(call)`
    tr c, dest, n # handle `fn`

    var w = initArgWalker(fnType)
    var formals = sub(fnType)
    while spans > 0:
      discard nextArgRole(w, c.ptrSize, c.sizeofCache)
      trSpanOperand c, dest, n, takeLocal(formals, SkipFinalParRi).typ
      dec spans
    while n.hasMore:
      case nextArgRole(w, c.ptrSize, c.sizeofCache)
      of argPlain: tr c, dest, n
      of argConstRef: trConstRef c, dest, n
      of argCompileTime: skip n  # a compile-time value produces no code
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
