#
#
#           Nimony
#        (c) Copyright 2025 Andreas Rumpf
#
# See the file "license.txt", included in this
# distribution, for details about the copyright.
#

## Helpers for matching value (`static`) generic parameters and the compile-time
## values bound to them. These are the parts of the static-parameter machinery
## that do *not* depend on the `Match` object.
##
## The explicit-generic-argument pipeline is split across three modules and is
## the same for routine calls, explicit routine instantiation and type
## instantiation:
## - **sem** (`semLocalTypeImpl` with `AllowValues` at explicit generic-arg
##   sites): semcheck each argument as a compile-time value or a type.
## - **bind** (`sigmatch.matchExplicitGenericArg` / `staticValueToBind` /
##   `bindStaticTypevar`, plus the `Match`-bound `foldValueExpr`): validate the
##   sem'd argument against the parameter and canonicalize the bound value.
## - **structural helpers** (this module): `Match`-free predicates such as
##   `isStaticValue`, `staticValueType` and `staticValueTypeMatches`.

import std/assertions
include ".." / lib / nifprelude
import nimony_model, decls, programs, builtintypes, typenav, typeprops
import ".." / lib / symparser
import ".." / models / tags

proc isStaticTypevar*(s: SymId): bool =
  let res = tryLoadSym(s)
  assert res.status == LacksNothing
  result = res.decl.symKind == StaticTypevarY

proc sameStaticSymbol*(a, b: SymId): bool =
  result = pool.symSameEntity(a, b)

proc isConstantImpl(n: Cursor; allowOps: bool): bool =
  ## The walk behind `isStaticValue` and `isConstantArg`. `allowOps` is the
  ## latter's tier-1 extension: `staticParam` references, `nil`/`inf`/`nan`, the
  ## fixed primitive opcode set and conversions over constant operands.
  if not n.hasMore: return false
  case n.kind
  of IntLit, UIntLit, FloatLit, CharLit, StrLit:
    result = true
  of Symbol:
    let res = tryLoadSym(n.symId)
    result = res.status == LacksNothing and
      (res.decl.symKind in {ConstY, EfldY, StaticTypevarY} or
       allowOps and res.decl.symKind == StaticParamY)
  of TagLit:
    case n.exprKind
    of FalseX, TrueX:
      result = true
    of NilX, InfX, NeginfX, NanX:
      result = allowOps
    of SufX:
      var elem = n
      inc elem
      result = isConstantImpl(elem, allowOps)
    of AconstrX, SetconstrX, TupconstrX, OconstrX:
      var elem = n
      elem = sub(elem)
      skip elem # type
      result = true
      while elem.hasMore:
        if elem.substructureKind in {KvU, RangeU}:
          elem = sub(elem)
          skip elem # key or range start
          if not isConstantImpl(elem, allowOps):
            result = false
            break
          skip elem
          if not elem.hasMore:
            break
          inc elem
        else:
          if not isConstantImpl(elem, allowOps):
            result = false
            break
          skip elem
    of AddX, SubX, MulX, NegX, EqX, NeqX, LeX, LtX, ConvX, HconvX, DconvX:
      # `(op T a b)` / `(neg T a)` / `(conv T a)`: skip the type, check operands
      result = allowOps
      if allowOps:
        var it = sub(n)
        skip it # type
        while it.hasMore:
          if not isConstantImpl(it, allowOps):
            result = false
            break
          skip it
    of ExprX:
      # a `(expr x)` wrapper around a single value, as left by sem for
      # parenthesized expressions
      result = false
      if allowOps:
        var it = sub(n)
        result = it.hasMore
        while it.hasMore:
          if not isConstantImpl(it, allowOps):
            result = false
            break
          skip it
    else:
      result = false
  else:
    result = false

proc isStaticValue*(n: Cursor): bool =
  ## A canonical compile-time value as bound to a `staticTypevar`: a primitive
  ## literal, a const/enum-field/value-typevar symbol, or a typed aggregate
  ## constructor (array/set/tuple/object) whose elements are themselves static.
  isConstantImpl(n, allowOps = false)

proc isValueArg*(n: Cursor): bool =
  ## Whether `n`, checked under `AllowValues`, came out as a value, not a type.
  case n.kind
  of Symbol:
    let res = tryLoadSym(n.symId)
    result = res.status == LacksNothing and res.decl.symKind notin {TypeY, TypevarY}
  of TagLit:
    case n.typeKind
    of NoType: result = true
    of AndT, OrT, NotT: result = isValueArg(n.childCursor) # shared with the operators
    else: result = false
  else:
    result = n.kind in {IntLit, UIntLit, FloatLit, CharLit, StrLit}

proc rangeBaseKind*(t: Cursor): NimonyType =
  ## The kind of `t`, or of its base type when it is a range.
  var t = toTypeImpl(t)
  if t.typeKind == RangetypeT:
    t = toTypeImpl(t.childCursor)
  result = t.typeKind

proc hasDefaultSuffix*(n: Cursor; bits: int): bool =
  ## Whether the `(suf …)` literal `n` has the type it would have without its
  ## suffix: `int` or `float64`.
  var lit = n
  inc lit
  var suffix = lit
  skip suffix
  let s = pool.strings[suffix.strId]
  result = lit.kind == IntLit and s == "i" & $bits or
           lit.kind == FloatLit and s == "f64"

proc dropDefaultSuffixes*(dest: var TokenBuf; n: Cursor; bits: int) =
  ## Copies the value `n`; `16'i64` becomes `16`, also inside an aggregate, so
  ## that a symbolic one such as `[N, 1]` still matches it element by element.
  if n.exprKind == SufX and hasDefaultSuffix(n, bits):
    dest.addSubtree n.childCursor
  elif n.isTagLit:
    var it = n
    dest.addParLe(it.cursorTagId, it.info)
    it.into:
      while it.hasMore:
        dropDefaultSuffixes(dest, it, bits)
        skip it
      dest.addParRi(it.endInfo)
  else:
    dest.addSubtree n

proc staticValueType*(a: Cursor; bits: int): Cursor =
  ## The type of a static value: a symbol's declared type, an aggregate
  ## constructor's leading type node or what `typenav` says of an expression.
  result = default(Cursor)
  if not a.hasMore: return
  case a.kind
  of Symbol:
    let res = tryLoadSym(a.symId)
    if res.status == LacksNothing and isLocal(res.decl.symKind):
      result = asLocal(res.decl).typ
  of TagLit:
    case a.exprKind
    of AconstrX, SetconstrX, TupconstrX, OconstrX:
      var typ = a
      inc typ
      result = typ
    else:
      var types = createTypeCache(bits)
      result = getType(types, a)
  else:
    var types = createTypeCache(bits)
    result = getType(types, a)

proc staticOpenArrayElemType*(t: Cursor): Cursor =
  ## If `t` (following type aliases) is an `openArray[E]` or `varargs[E]`,
  ## its element type `E`; otherwise nil.
  result = default(Cursor)
  var t = t
  var depth = 0
  while t.isSymbol and depth < 20:
    let res = tryLoadSym(t.symId)
    if res.status != LacksNothing or res.decl.symKind != TypeY:
      return default(Cursor)
    let decl = asTypeDecl(res.decl)
    if decl.typevars.typeKind == InvokeT:
      t = decl.typevars
      break
    elif decl.body.isSymbol:
      t = decl.body
    else:
      return default(Cursor)
    inc depth
  if t.typeKind == InvokeT:
    inc t
    if t.isSymbol and pool.symString(t.symId) == OpenArrayHeadName:
      inc t
      result = t
  elif t.typeKind == VarargsT:
    t = sub(t)
    if t.hasMore:
      result = t

proc staticValueTypeMatches*(elemType, valueType: Cursor): bool =
  ## Whether a static value of type `valueType` may bind a value parameter whose
  ## declared element type is `elemType`, including `static[openArray[T]]`/
  ## `varargs[T]` satisfied by an `array[N, T]` constructor.
  if cursorIsNil(valueType):
    return false
  if sameTrees(elemType, valueType):
    return true
  if elemType.isSymbol and valueType.isSymbol:
    return sameStaticSymbol(elemType.symId, valueType.symId)
  if elemType.typeKind == VarargsT and valueType.typeKind == ArrayT:
    var elem = elemType
    elem = sub(elem)
    if not elem.hasMore:
      return true
    var arrElem = valueType
    inc arrElem
    return sameTrees(elem, arrElem)
  let openArrayElem = staticOpenArrayElemType(elemType)
  if not cursorIsNil(openArrayElem) and valueType.typeKind == ArrayT:
    var arrElem = valueType
    inc arrElem
    return sameTrees(openArrayElem, arrElem)
  false

proc isConstantArg*(n: Cursor): bool =
  ## Tier-1 constant expression, the argument restriction of a `staticParam`:
  ## literals, `const` / enum field / `staticParam` / `staticTypevar`
  ## references, the fixed primitive opcode set (`+ - *`, unary `-` and the
  ## comparisons), conversions of such values and aggregate constructors over
  ## them. Anything else would need general CTFE, which is never implicit: such
  ## an argument must be written `static(expr)` at the call site.
  isConstantImpl(n, allowOps = true)
