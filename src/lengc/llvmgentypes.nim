#
#
#           Leng Compiler
#        (c) Copyright 2024 Andreas Rumpf
#
#    See the file "license.txt", included in this
#    distribution, for details about the copyright.
#

# included from llvmcodegen.nim
# Generates LLVM IR types from Leng types.

func integralBitsLLVM(t: Cursor; c: LLVMCode): int {.inline.} =
  let res = intVal(t)
  if res == -1: c.bits else: int(res)

# Forward decl: the genTypeLLVM <-> ensureTypeDef <-> genTypeDefBodyLLVM cycle.
proc ensureTypeDef(c: var LLVMCode; symId: SymId): LLType

proc genTypeLLVM(c: var LLVMCode; n: var Cursor): LLType =
  ## Returns the LLType for a NIF type node.
  case n.typeKind
  of VoidT:
    result = c.prim.voidT
    skip n
  of IT:
    n.into:
      if n.kind == IntLit:
        result = c.llIntBits(integralBitsLLVM(n, c))
        inc n
      else:
        result = c.llIntBits(c.bits)
      while n.hasMore:
        skip n
  of UT:
    n.into:
      if n.kind == IntLit:
        result = c.llIntBits(integralBitsLLVM(n, c))
        inc n
      else:
        result = c.llIntBits(c.bits)
      while n.hasMore:
        skip n
  of FT:
    n.into:
      var bits = 64
      if n.kind == IntLit:
        bits = integralBitsLLVM(n, c)
        inc n
      while n.hasMore:
        skip n
      result = if bits == 32: c.prim.f32 elif bits == 128: newLLFloatType(128)
               else: c.prim.f64
  of BoolT:
    n.into:
      while n.hasMore:
        skip n
    result = c.prim.i8 # Use i8 for bool to match C ABI (i1 has different ABI)
  of CT:
    n.into:
      if n.kind == IntLit:
        result = c.llIntBits(integralBitsLLVM(n, c))
        inc n
      else:
        result = c.prim.i8
      while n.hasMore:
        skip n
  of NoType:
    if n.kind == Symbol:
      let d = c.m.getDeclOrNil(n.symId)
      if d != nil and d.kind == TypeY:
        let decl = asTypeDecl(d.pos)
        if decl.body.typeKind == ProctypeT:
          result = c.prim.ptrT
          inc n
          return
      result = ensureTypeDef(c, n.symId) # aggregate -> named ref; non-aggregate -> inline
      inc n
    else:
      error c.m, "node is not a type: ", n
  of PtrT, AptrT:
    result = c.prim.ptrT
    skip n
  of FlexarrayT:
    n.into:
      let elemType = genTypeLLVM(c, n)
      result = newLLArrayType(0, elemType)
      while n.hasMore: skip n
  of ProctypeT:
    result = c.prim.ptrT
    skip n
  of VarargsT:
    result = c.prim.ptrT # placeholder; handled specially in signatures
    skip n
  of EnumT:
    n.into:
      result = genTypeLLVM(c, n)
      while n.hasMore:
        skip n
  of ArrayT:
    n.into:
      let elemType = genTypeLLVM(c, n)
      var sz = 0
      if n.kind == IntLit:
        sz = int(intVal(n))
        skip n
      elif n.kind == UIntLit:
        sz = int(uintVal(n))
        skip n
      result = newLLArrayType(sz, elemType)
      while n.hasMore: skip n
  of ObjectT, UnionT:
    let typeDecl = tracebackTypeC(c.m, n)
    if not cursorIsNil(typeDecl) and typeDecl.stmtKind == TypeS:
      let decl = asTypeDecl(typeDecl)
      if decl.name.kind == SymbolDef:
        result = ensureTypeDef(c, decl.name.symId)
      else:
        result = c.prim.ptrT
    else:
      result = c.prim.ptrT
    skip n
  of ParamsT:
    error c.m, "params type not allowed in expression context: ", n

proc genTypeLLVMReadOnly(c: var LLVMCode; n: Cursor): LLType =
  var nn = n
  result = genTypeLLVM(c, nn)

proc typeAlignBits(c: var LLVMCode; n: Cursor): int
proc aggrLayoutBits(c: var LLVMCode; n: Cursor; packed: bool): (int, int)

proc declIsPacked(decl: TypeDecl): bool =
  result = false
  if decl.pragmas.substructureKind == PragmasU:
    var p = decl.pragmas
    p.loopInto:
      if p.pragmaKind == PackedP: result = true
      skip p

proc typeSizeBits(c: var LLVMCode; n: Cursor): int =
  case n.typeKind
  of IT, UT, CT:
    var nn = n
    inc nn
    if nn.kind == IntLit:
      let bits = intVal(nn)
      result = if bits == -1: c.bits else: int(bits)
    else:
      result = c.bits
  of FT:
    var nn = n
    inc nn
    if nn.kind == IntLit:
      let bits = intVal(nn)
      result = if bits == -1: 64 else: int(bits)
    else:
      result = 64
  of BoolT:
    result = 8
  of PtrT, AptrT, ProctypeT:
    result = c.bits
  of FlexarrayT:
    result = 0
  of EnumT:
    var nn = n
    inc nn
    result = typeSizeBits(c, nn)
  of ArrayT:
    var nn = n
    inc nn
    let elemBits = typeSizeBits(c, nn)
    skip nn
    var count = 0
    if nn.kind == IntLit:
      count = int(intVal(nn))
    elif nn.kind == UIntLit:
      count = int(uintVal(nn))
    result = elemBits * count
  of NoType:
    if n.kind == Symbol:
      let d = c.m.getDeclOrNil(n.symId)
      if d != nil and d.kind == TypeY:
        let decl = asTypeDecl(d.pos)
        if decl.body.typeKind in {ObjectT, UnionT}:
          result = aggrLayoutBits(c, decl.body, declIsPacked(decl))[0]
        else:
          result = typeSizeBits(c, decl.body)
      else:
        result = c.bits
    else:
      result = c.bits
  of ObjectT, UnionT:
    result = aggrLayoutBits(c, n, packed = false)[0]
  of VoidT, VarargsT, ParamsT:
    result = 0

proc typeAlignBits(c: var LLVMCode; n: Cursor): int =
  case n.typeKind
  of IT, UT, CT, FT, BoolT:
    result = typeSizeBits(c, n)
    if result > c.bits: result = c.bits
  of PtrT, AptrT, ProctypeT:
    result = c.bits
  of EnumT:
    var nn = n
    inc nn
    result = typeAlignBits(c, nn)
  of ArrayT, FlexarrayT:
    result = typeAlignBits(c, n.firstSon)
  of NoType:
    if n.kind == Symbol:
      let d = c.m.getDeclOrNil(n.symId)
      if d != nil and d.kind == TypeY:
        let decl = asTypeDecl(d.pos)
        if decl.body.typeKind in {ObjectT, UnionT}:
          result = aggrLayoutBits(c, decl.body, declIsPacked(decl))[1]
        else:
          result = typeAlignBits(c, decl.body)
      else:
        result = c.bits
    else:
      result = c.bits
  of ObjectT, UnionT:
    result = aggrLayoutBits(c, n, packed = false)[1]
  else:
    result = 8

proc aggrLayoutBits(c: var LLVMCode; n: Cursor; packed: bool): (int, int) =
  ## Size and alignment of an object or union body, laid out as LLVM does it.
  ## `packed` is on the declaration, so the caller passes it.
  var size = 0
  var maxAlign = 8
  let overlap = n.typeKind == UnionT
  template add(member: (int, int)) =
    let (sz, al0) = member
    let al = if packed or al0 < 8: 8 else: al0
    if al > maxAlign: maxAlign = al
    if overlap: size = max(size, sz)
    else: size = (size + al - 1) div al * al + sz
  var nn = n
  nn.into:
    if not overlap:
      if nn.kind == Symbol: add (typeSizeBits(c, nn), typeAlignBits(c, nn))
      inc nn
    while nn.hasMore:
      if nn.substructureKind == FldU:
        let fdecl = takeFieldDecl(nn)
        add (typeSizeBits(c, fdecl.typ), typeAlignBits(c, fdecl.typ))
      elif nn.typeKind in {ObjectT, UnionT}:
        add aggrLayoutBits(c, nn, packed)
        skip nn
      elif isUnionBranch(nn):
        let b = asUnionBranch(nn)
        if b.body.typeKind == ObjectT: add aggrLayoutBits(c, b.body, packed)
        skip nn
      else:
        skip nn
  result = ((size + maxAlign - 1) div maxAlign * maxAlign, maxAlign)

proc findFieldBits(c: var LLVMCode; n: Cursor; packed: bool; base: int;
                   fld: SymId; offset: var int; typ: var Cursor): bool =
  ## Bit offset and type of `fld` in an object or union body, by the layout
  ## `aggrLayoutBits` computes.
  result = false
  var size = 0
  let overlap = n.typeKind == UnionT
  template place(member: (int, int)): int =
    let (sz, al0) = member
    let al = if packed or al0 < 8: 8 else: al0
    let at = if overlap: 0 else: (size + al - 1) div al * al
    size = at + sz
    base + at
  var nn = n
  nn.into:
    if not overlap:
      if nn.kind == Symbol:
        let at = place((typeSizeBits(c, nn), typeAlignBits(c, nn)))
        let d = c.m.getDeclOrNil(nn.symId)
        if d != nil and d.kind == TypeY:
          let decl = asTypeDecl(d.pos)
          if decl.body.typeKind == ObjectT and
              findFieldBits(c, decl.body, declIsPacked(decl), at, fld, offset, typ):
            return true
      inc nn
    while nn.hasMore:
      if nn.substructureKind == FldU:
        let fdecl = takeFieldDecl(nn)
        let at = place((typeSizeBits(c, fdecl.typ), typeAlignBits(c, fdecl.typ)))
        if fdecl.name.kind == SymbolDef and fdecl.name.symId == fld:
          offset = at
          typ = fdecl.typ
          return true
      elif nn.typeKind in {ObjectT, UnionT}:
        let at = place(aggrLayoutBits(c, nn, packed))
        if findFieldBits(c, nn, packed, at, fld, offset, typ): return true
        skip nn
      elif isUnionBranch(nn):
        let b = asUnionBranch(nn)
        if b.body.typeKind == ObjectT:
          let at = place(aggrLayoutBits(c, b.body, packed))
          if findFieldBits(c, b.body, packed, at, fld, offset, typ): return true
        skip nn
      else:
        skip nn

# ---- Named-type definitions: lazily emitted by ensureTypeDef on first use. ----

type
  UnionCandidate = object
    typ*: LLType
    sizeBits*: int
    alignBits*: int

proc genObjectBodyLLVM(c: var LLVMCode; n: var Cursor; packed = false): LLType
proc genUnionBodyLLVM(c: var LLVMCode; n: var Cursor; packed = false): LLType

func dataBits(c: LLVMCode; t: LLType): int =
  ## The bits of `t` without padding.
  case t.kind
  of llInt: result = t.intBits
  of llFloat: result = t.floatBits
  of llPtr: result = c.bits
  of llArray: result = dataBits(c, t.arrElem) * t.arrLen
  of llStruct:
    result = 0
    var body = t
    if t.name.len > 0:
      for nt in c.module.typeDefs:
        if nt.name == t.name: body = nt.body
    if body != nil:
      for i in 0 ..< body.structFields.len:
        result += dataBits(c, body.structFields[i].typ)
  else: result = 0

proc collectUnionCandidates(c: var LLVMCode; n: Cursor;
    candidates: var seq[UnionCandidate]; packed: bool) =
  ## `alignBits` is the natural alignment, also with `packed`: it only decides
  ## which member stands for the union.
  var nn = n
  nn.into:
    while nn.hasMore:
      if nn.substructureKind == FldU:
        var decl = takeFieldDecl(nn)
        let sz = typeSizeBits(c, decl.typ)
        let al = typeAlignBits(c, decl.typ)
        var t = decl.typ
        candidates.add UnionCandidate(typ: genTypeLLVM(c, t),
          sizeBits: sz, alignBits: al)
      elif isUnionBranch(nn):
        # Discriminated-union branch: only the payload contributes to layout.
        # A field-less branch adds no candidate.
        let b = asUnionBranch(nn)
        if b.body.typeKind == ObjectT:
          var obj = b.body
          candidates.add UnionCandidate(
            typ: genObjectBodyLLVM(c, obj, packed),
            sizeBits: aggrLayoutBits(c, b.body, packed)[0],
            alignBits: aggrLayoutBits(c, b.body, packed = false)[1])
        skip nn
      else:
        skip nn

proc genUnionBodyLLVM(c: var LLVMCode; n: var Cursor; packed = false): LLType =
  ## One member stands for the union: the most aligned one, then the largest.
  var candidates: seq[UnionCandidate] = @[]
  collectUnionCandidates(c, n, candidates, packed)
  let (sizeBits, alignBits) = aggrLayoutBits(c, n, packed)
  skip n
  if candidates.len == 0:
    return newLLStructType(@[])
  var maxSize = candidates[0].sizeBits
  var repIdx = 0
  for i in 1 ..< candidates.len:
    if candidates[i].sizeBits > maxSize: maxSize = candidates[i].sizeBits
    if candidates[i].alignBits > candidates[repIdx].alignBits or
       (candidates[i].alignBits == candidates[repIdx].alignBits and
        candidates[i].sizeBits > candidates[repIdx].sizeBits):
      repIdx = i
  let rep = candidates[repIdx]
  var fields: seq[LLStructField] = @[]
  if rep.alignBits <= 8:
    fields.add LLStructField(typ: newLLArrayType(maxSize div 8, c.prim.i8))
  elif dataBits(c, rep.typ) != rep.sizeBits:
    # Another member can have a field where this one has padding, and LLVM would
    # not copy it. Integers without gaps take its place.
    fields.add LLStructField(typ: newLLArrayType(sizeBits div alignBits,
                                                 newLLIntType(alignBits)))
  else:
    fields.add LLStructField(typ: rep.typ)
    let paddingBytes = (maxSize - rep.sizeBits) div 8
    if paddingBytes > 0:
      fields.add LLStructField(typ: newLLArrayType(paddingBytes, c.prim.i8))
  result = newLLStructType(fields, packed)

func flushBitfieldAccum(fields: var seq[LLType]; bitfieldAccum: var int64) =
  if bitfieldAccum > 0:
    var storeBits = 8
    while storeBits < bitfieldAccum: storeBits *= 2
    if storeBits > 64: storeBits = 64
    fields.add newLLIntType(int storeBits)
    bitfieldAccum = 0

proc accumulateBitfield(c: var LLVMCode; fields: var seq[LLType];
                        bitfieldAccum: var int64; bitfieldUnit: var int;
                        bits: int64; typ: Cursor) =
  let unitBits = typeSizeBits(c, typ)
  if bitfieldUnit == 0:
    bitfieldUnit = unitBits
  if unitBits != bitfieldUnit or bitfieldAccum + bits > bitfieldUnit:
    flushBitfieldAccum(fields, bitfieldAccum)
    bitfieldUnit = unitBits
  bitfieldAccum += bits

proc addObjectFieldsLLVM(c: var LLVMCode; n: var Cursor; fields: var seq[LLType];
                         bitfieldAccum: var int64; bitfieldUnit: var int;
                         packed: bool) =
  let kind = n.typeKind
  n.into:
    if kind == ObjectT:
      if n.kind == DotToken:
        inc n
      elif n.kind == Symbol:
        # The base is embedded by value, so this module needs its definition.
        fields.add ensureTypeDef(c, n.symId)
        inc n
      else:
        error c.m, "expected `Symbol` or `.` for inheritance but got: ", n
    while n.hasMore:
      if n.substructureKind == FldU:
        var decl = takeFieldDecl(n)
        let bits = extractBitfieldBits(decl.pragmas)
        if bits > 0:
          accumulateBitfield(c, fields, bitfieldAccum, bitfieldUnit, bits, decl.typ)
        else:
          flushBitfieldAccum(fields, bitfieldAccum)
          bitfieldUnit = 0
          var t = decl.typ
          fields.add genTypeLLVM(c, t)
      elif n.typeKind == UnionT:
        flushBitfieldAccum(fields, bitfieldAccum)
        bitfieldUnit = 0
        fields.add genUnionBodyLLVM(c, n, packed)
      elif n.typeKind == ObjectT:
        flushBitfieldAccum(fields, bitfieldAccum)
        bitfieldUnit = 0
        addObjectFieldsLLVM(c, n, fields, bitfieldAccum, bitfieldUnit, packed)
      else:
        error c.m, "expected `fld` but got: ", n

proc genObjectBodyLLVM(c: var LLVMCode; n: var Cursor; packed = false): LLType =
  let kind = n.typeKind
  if kind == UnionT:
    return genUnionBodyLLVM(c, n, packed)
  var fields: seq[LLType] = @[]
  var bitfieldAccum = 0'i64
  var bitfieldUnit = 0
  addObjectFieldsLLVM(c, n, fields, bitfieldAccum, bitfieldUnit, packed)
  flushBitfieldAccum(fields, bitfieldAccum)
  var sfields: seq[LLStructField] = @[]
  for ft in fields:
    sfields.add LLStructField(typ: ft)
  result = newLLStructType(sfields, packed)

type
  FieldAccess* = object
    index*: int
    path*: seq[(LLType, int)] ## a field inside a `case` branch: the branch's type
                              ## and the index in it, once per nesting level

proc searchFieldIdx(c: var LLVMCode; body: var Cursor; fldSym: SymId;
                    access: var FieldAccess; bitfieldAccum: var int64;
                    bitfieldUnit: var int; packed: bool): bool =
  let kind = body.typeKind
  result = false
  body.into:
    if kind == ObjectT:
      if body.kind == Symbol:
        inc body
        access.index = 1
      elif body.kind == DotToken:
        inc body
    while body.hasMore and not result:
      if body.substructureKind == FldU:
        let decl = takeFieldDecl(body)
        let bits = extractBitfieldBits(decl.pragmas)
        if bits > 0:
          let unitBits = typeSizeBits(c, decl.typ)
          if bitfieldUnit == 0:
            bitfieldUnit = unitBits
          if unitBits != bitfieldUnit or bitfieldAccum + bits > bitfieldUnit:
            if bitfieldAccum > 0: inc access.index
            bitfieldAccum = 0
            bitfieldUnit = unitBits
          if decl.name.kind == SymbolDef and decl.name.symId == fldSym:
            return true
          bitfieldAccum += bits
        else:
          if bitfieldAccum > 0:
            inc access.index
            bitfieldAccum = 0
            bitfieldUnit = 0
          if decl.name.kind == SymbolDef and decl.name.symId == fldSym:
            return true
          inc access.index
      elif body.typeKind == UnionT:
        if bitfieldAccum > 0:
          inc access.index
          bitfieldAccum = 0
          bitfieldUnit = 0
        let unionIdx = access.index
        var unionBody = body
        skip unionBody
        var search = body
        search.into:
          while search.hasMore:
            if search.substructureKind == FldU:
              let fdecl = takeFieldDecl(search)
              if fdecl.name.kind == SymbolDef and fdecl.name.symId == fldSym:
                access = FieldAccess(index: unionIdx) # at the union's own address
                return true
            else:
              # An untagged branch is the object itself; a discriminated-union
              # branch carries it.
              var obj = search
              if isUnionBranch(search): obj = asUnionBranch(search).body
              if obj.typeKind == ObjectT:
                var branchCur = obj
                let brType = genObjectBodyLLVM(c, branchCur, packed)
                var inner = FieldAccess()
                var brBfAccum = 0'i64
                var brBfUnit = 0
                if searchFieldIdx(c, obj, fldSym, inner, brBfAccum, brBfUnit, packed):
                  access = FieldAccess(index: unionIdx, path: @[(brType, inner.index)])
                  for step in inner.path: access.path.add step
                  return true
              skip search
        body = unionBody
        inc access.index
      elif body.typeKind == ObjectT:
        if bitfieldAccum > 0:
          inc access.index
          bitfieldAccum = 0
          bitfieldUnit = 0
        if searchFieldIdx(c, body, fldSym, access, bitfieldAccum, bitfieldUnit, packed):
          return true
      else:
        skip body
  return false

proc fieldIndex(c: var LLVMCode; objBody: Cursor; fldSym: SymId): int =
  result = 0
  if objBody.typeKind == UnionT:
    return 0
  var body = objBody
  var bitfieldAccum = 0'i64
  var bitfieldUnit = 0
  var access = FieldAccess()
  discard searchFieldIdx(c, body, fldSym, access, bitfieldAccum, bitfieldUnit, packed = false) # only the index
  result = access.index

proc fieldAccessLLVM(c: var LLVMCode; objBody: Cursor;
    fldSym: SymId; packed: bool): FieldAccess =
  if objBody.typeKind == UnionT:
    result = FieldAccess(index: 0)
    return result
  var body = objBody
  var bitfieldAccum = 0'i64
  var bitfieldUnit = 0
  result = FieldAccess()
  discard searchFieldIdx(c, body, fldSym, result, bitfieldAccum, bitfieldUnit, packed)

proc genTypeDefBodyLLVM(c: var LLVMCode; body: var Cursor; packed = false): LLType =
  ## Build the body `LLType` for a named type. Returns nil for kinds we can't
  ## render (ensureTypeDef then emits `= type opaque`); empty objects become `{}`.
  case body.typeKind
  of ObjectT, UnionT:
    # Empty object -> `{}` (sized 0), never nil: nil would serialize as opaque
    # (unsized) and break `alloca %Empty`.
    result = genObjectBodyLLVM(c, body, packed)
  of ArrayT:
    body.into:
      let elemType = genTypeLLVM(c, body)
      var sz = 0
      if body.kind == IntLit:
        sz = int(intVal(body))
        skip body
      elif body.kind == UIntLit:
        sz = int(uintVal(body))
        skip body
      result = newLLArrayType(sz, elemType)
      while body.hasMore: skip body
  of EnumT:
    body.into:
      result = genTypeLLVM(c, body)
      while body.hasMore:
        skip body
  of ProctypeT:
    let procType = takeProcType(body)
    var retType: LLType
    if procType.returnType.kind == DotToken:
      retType = c.prim.voidT
    else:
      var rt = procType.returnType
      retType = genTypeLLVM(c, rt)
    var paramTypes: seq[LLType] = @[]
    if procType.params.kind == TagLit:
      var p = procType.params
      p.loopInto:
        let paramDecl = takeParamDecl(p)
        var t = paramDecl.typ
        paramTypes.add genTypeLLVM(c, t)
    result = newLLFuncType(retType, paramTypes, false)
  else:
    result = nil

func typeDefByName(c: var LLVMCode; name: string): int =
  ## Index of `name` in c.module.typeDefs, or -1. Linear scan: type count is small.
  for i, nt in c.module.typeDefs:
    if nt.name == name: return i
  return -1

proc ensureTypeDef(c: var LLVMCode; symId: SymId): LLType =
  ## Aggregates (object/union) get a `%Name = type <body>` def; non-aggregates
  ## (enum→scalar, array) resolve inline — LLVM forbids forward refs to non-struct
  ## named types. The placeholder is inserted before the body so recursion returns
  ## a ref instead of looping.
  let name = mangleToC(c.m.pool.symString(symId))
  if typeDefByName(c, name) >= 0:
    return LLType(kind: llStruct, name: name) # already registered aggregate (incl. placeholder)
  let d = c.m.getDeclOrNil(symId)
  if d == nil or d.kind != TypeY:
    return c.prim.ptrT # unresolved symbol -> opaque pointer
  let decl = asTypeDecl(d.pos)
  var body = decl.body
  if body.typeKind notin {ObjectT, UnionT}:
    # Non-aggregate: inline the underlying LLType, no %Name def.
    result = genTypeDefBodyLLVM(c, body)
    if result == nil: result = c.prim.ptrT
    return
  # Aggregate: placeholder before the body for recursion safety (above).
  var packed = false
  if decl.pragmas.substructureKind == PragmasU:
    var p = decl.pragmas
    p.loopInto:
      if p.pragmaKind == PackedP: packed = true
      skip p
  let idx = c.module.typeDefs.len
  c.module.typeDefs.add LLNamedType(name: name, body: nil) # placeholder
  let bodyType = genTypeDefBodyLLVM(c, body, packed)
  if bodyType != nil:
    c.module.typeDefs[idx] = LLNamedType(name: name, body: bodyType)
    # else: placeholder stays nil => serializes as `= type opaque`
  result = LLType(kind: llStruct, name: name)

proc collectStructFieldTypes(c: var LLVMCode; body: var Cursor; types: var seq[LLType];
                             bitfieldAccum: var int64; bitfieldUnit: var int;
                             packed: bool) =
  template flushBf() =
    if bitfieldAccum > 0:
      var storeBits = 8
      while storeBits < bitfieldAccum: storeBits *= 2
      if storeBits > 64: storeBits = 64
      types.add newLLIntType(storeBits)
      bitfieldAccum = 0
      bitfieldUnit = 0
  while body.hasMore:
    if body.substructureKind == FldU:
      var fdecl = takeFieldDecl(body)
      let bits = extractBitfieldBits(fdecl.pragmas)
      if bits > 0:
        let unitBits = typeSizeBits(c, fdecl.typ)
        if bitfieldUnit == 0:
          bitfieldUnit = unitBits
        if unitBits != bitfieldUnit or bitfieldAccum + bits > bitfieldUnit:
          flushBf()
          bitfieldUnit = unitBits
        bitfieldAccum += bits
      else:
        flushBf()
        var t = fdecl.typ
        types.add genTypeLLVM(c, t)
    elif body.typeKind == UnionT:
      flushBf()
      types.add genUnionBodyLLVM(c, body, packed)
    elif body.typeKind == ObjectT:
      flushBf()
      body.into:
        collectStructFieldTypes(c, body, types, bitfieldAccum, bitfieldUnit, packed)
    else:
      inc body
  flushBf()

proc isPackedType(c: var LLVMCode; typeSym: Cursor): bool

proc getStructFieldTypes(c: var LLVMCode; typeSym: Cursor): seq[LLType] =
  result = @[]
  if typeSym.kind == Symbol:
    let d = c.m.getDeclOrNil(typeSym.symId)
    if d != nil and d.kind == TypeY:
      let decl = asTypeDecl(d.pos)
      var body = decl.body
      if body.typeKind == UnionT:
        result.add genTypeLLVMReadOnly(c, body)
      elif body.typeKind == ObjectT:
        var bitfieldAccum = 0'i64
        var bitfieldUnit = 0
        body.into:
          if body.kind == Symbol:
            result.add ensureTypeDef(c, body.symId)
            inc body
          elif body.kind == DotToken:
            inc body
          collectStructFieldTypes(c, body, result, bitfieldAccum, bitfieldUnit, isPackedType(c, typeSym))

proc isPackedType(c: var LLVMCode; typeSym: Cursor): bool =
  result = false
  if typeSym.kind == Symbol:
    let d = c.m.getDeclOrNil(typeSym.symId)
    if d != nil and d.kind == TypeY:
      let tdecl = asTypeDecl(d.pos)
      if tdecl.pragmas.substructureKind == PragmasU:
        var p = tdecl.pragmas
        p.loopInto:
          if p.pragmaKind == PackedP:
            result = true
          skip p

func specialFloat(k: LengExpr; typ: LLType): LLValue =
  case k
  of InfC: result = llFloatText("0x7FF0000000000000", typ)
  of NeginfC: result = llFloatText("0xFFF0000000000000", typ)
  of NanC: result = llFloatText("0x7FF8000000000000", typ)
  else: raiseAssert "expected a non-finite float"

proc operandStr(v: LLValue): string {.inline.} =
  ## Typed operand text "<type> <value>" for one constant-initializer element
  result = ""
  operand(v, result)

proc genGlobalConstr(c: var LLVMCode; n: var Cursor;
    declaredType: Cursor): LLValue =
  ## Generate a constant value as an LLValue. Scalar leaves use the proper
  ## value kinds (llvInt/llvGlobal/llvZero/…); only composed aggregates and
  ## escaped string literals fall back to llvRawText (pre-formatted text).
  template rawConst(t: LLType; v: string): LLValue =
    LLValue(kind: llvRawText, rawText: v, typ: t)
  case n.kind
  of IntLit:
    let typ = genTypeLLVMReadOnly(c, declaredType)
    result = llIntText($intVal(n), typ)
    inc n
  of UIntLit:
    let typ = genTypeLLVMReadOnly(c, declaredType)
    result = llIntText($uintVal(n), typ)
    inc n
  of FloatLit:
    let typ = genTypeLLVMReadOnly(c, declaredType)
    # LLVM spells a float as the double encoding of the rounded value.
    let v = floatVal(n)
    let rounded = if typ.kind == llFloat and typ.floatBits == 32: float(float32(v)) else: v
    result = llFloatText(llFloatHexText(rounded), typ)
    inc n
  of CharLit:
    let typ = genTypeLLVMReadOnly(c, declaredType)
    result = llIntText($ord(n.charLit), typ)
    inc n
  of StrLit:
    if genTypeLLVMReadOnly(c, declaredType).kind == llPtr:
      result = LLValue()
      genExprLLVM(c, n, result) # a `cstring`: the characters are a global of their own
      return
    let s = c.m.pool.strings[n.litId]
    inc n
    if s.len == 0:
      result = llZeroInit(newLLArrayType(0, c.prim.i8))
    else:
      var escaped = "c\""
      for ch in s:
        let o = ord(ch)
        if o < 32 or o > 126 or ch == '"' or ch == '\\':
          escaped.add '\\'
          escaped.add "0123456789ABCDEF"[o shr 4]
          escaped.add "0123456789ABCDEF"[o and 0xF]
        else:
          escaped.add ch
      escaped.add '"'
      result = rawConst(newLLArrayType(s.len, c.prim.i8), escaped)
  of Symbol:
    let name = mangleSym(c, n.symId)
    c.requestedSyms.incl n.symId
    let typ = genTypeLLVMReadOnly(c, declaredType)
    result = llGlobalRef(name, typ)
    inc n
  of DotToken:
    let typ = genTypeLLVMReadOnly(c, declaredType)
    result = llZeroInit(typ)
    inc n
  else:
    case n.exprKind
    of InfC, NeginfC, NanC:
      result = specialFloat(n.exprKind, genTypeLLVMReadOnly(c, declaredType))
      skip n
    of FalseC:
      result = llIntText("0", c.prim.i8)
      skip n
    of TrueC:
      result = llIntText("1", c.prim.i8)
      skip n
    of NilC:
      result = llNull(c.prim.ptrT)
      skip n
    of OconstrC:
      var resultTyp: LLType = nil
      var resultVal: string = ""
      n.into:
        let typeSym = n
        let fieldTypes = getStructFieldTypes(c, n)
        let packed = isPackedType(c, n)
        var objBody = default(Cursor)
        var baseType = declaredType
        if n.kind == Symbol:
          let d = c.m.getDeclOrNil(n.symId)
          if d != nil and d.kind == TypeY:
            objBody = asTypeDecl(d.pos).body
            if objBody.typeKind == ObjectT and objBody.firstSon.kind == Symbol:
              baseType = objBody.firstSon
        skip n # type
        var typeParts: seq[LLType] = @[]
        var valParts: seq[string] = @[]
        var offsets: seq[int] = @[] # in bits, one per part
        var ends: seq[int] = @[]
        var endsOpen = false # the last part is a flexible array
        while n.hasMore:
          var nifType = baseType # a part without a name is the base object ...
          var offset = 0
          # ... or, first in an object with methods, the pointer to its vtable
          let isVtable = n.substructureKind != KvU and n.exprKind != OconstrC
          if n.substructureKind == KvU:
            n.into:
              if cursorIsNil(objBody) or not findFieldBits(c, objBody, packed, 0, n.symId, offset, nifType):
                error c.m, "field not found in object constant: ", n
              skip n
              let tc = genGlobalConstr(c, n, nifType)
              typeParts.add tc.typ
              valParts.add operandStr(tc)
              while n.hasMore: skip n
          else:
            let tc = genGlobalConstr(c, n, nifType)
            typeParts.add tc.typ
            valParts.add operandStr(tc)
          let size = if isVtable: c.bits else: typeSizeBits(c, nifType)
          offsets.add offset
          ends.add offset + size
          # inherited fields can come out of order
          var i = offsets.high
          while i > 0 and offsets[i - 1] > offsets[i]:
            swap offsets[i - 1], offsets[i]
            swap ends[i - 1], ends[i]
            swap typeParts[i - 1], typeParts[i]
            swap valParts[i - 1], valParts[i]
            dec i
          endsOpen = nifType.typeKind == FlexarrayT
      var needsAnon = false
      for i in 0 ..< min(typeParts.len, fieldTypes.len):
        if not typeEq(typeParts[i], fieldTypes[i]):
          needsAnon = true
          break
      if typeParts.len != fieldTypes.len:
        needsAnon = true
      # The parts of a variant are only the active branch, so its type is an
      # anonymous struct with every gap written out: each part must be where
      # the declared type has it. The global gets the declared alignment.
      if needsAnon:
        var types: seq[LLType] = @[]
        var vals: seq[string] = @[]
        var pos = 0
        template pad(upTo: int) =
          if upTo > pos:
            let padBytes = (upTo - pos) div 8
            types.add newLLArrayType(padBytes, c.prim.i8)
            vals.add "[" & $padBytes & " x i8] zeroinitializer"
        for i in 0 ..< typeParts.len:
          pad offsets[i]
          types.add typeParts[i]
          vals.add valParts[i]
          pos = ends[i]
        if not endsOpen: pad typeSizeBits(c, typeSym)
        typeParts = types
        valParts = vals
      let valStr = valParts.join(", ")
      if needsAnon:
        var sfields: seq[LLStructField] = @[]
        for ft in typeParts: sfields.add LLStructField(typ: ft)
        # packed: a packed base puts fields at offsets LLVM would align
        resultTyp = newLLStructType(sfields, packed = true)
        resultVal = "<{ " & valStr & " }>"
      else:
        var dt = declaredType
        resultTyp = genTypeLLVM(c, dt)
        if packed:
          resultVal = "<{ " & valStr & " }>"
        else:
          resultVal = "{ " & valStr & " }"
      result = rawConst(resultTyp, resultVal)
    of AconstrC:
      n.into:
        var elemTypeCursor = declaredType
        var elemType: LLType = c.prim.i8
        if declaredType.typeKind == FlexarrayT:
          var et = declaredType
          inc et
          elemType = genTypeLLVMReadOnly(c, et)
          elemTypeCursor = et
        elif declaredType.typeKind == ArrayT:
          var at = declaredType
          inc at
          elemType = genTypeLLVMReadOnly(c, at)
          elemTypeCursor = at
        else:
          if n.typeKind == FlexarrayT:
            var et = n
            inc et
            elemType = genTypeLLVMReadOnly(c, et)
            elemTypeCursor = et
          elif n.typeKind == ArrayT:
            var at = n
            inc at
            elemType = genTypeLLVMReadOnly(c, at)
            elemTypeCursor = at
          elif n.kind == Symbol:
            let d = c.m.getDeclOrNil(n.symId)
            if d != nil and d.kind == TypeY:
              let tdecl = asTypeDecl(d.pos)
              if tdecl.body.typeKind == ArrayT:
                var at = tdecl.body
                inc at
                elemType = genTypeLLVMReadOnly(c, at)
                elemTypeCursor = at
        var arrTypeCur = n
        skip n # type
        var elems: seq[string] = @[]
        var elemTypes: seq[LLStructField] = @[]
        var mixed = false
        while n.hasMore:
          let tc = genGlobalConstr(c, n, elemTypeCursor)
          elems.add operandStr(tc)
          elemTypes.add LLStructField(typ: tc.typ)
          if elemType.kind == llStruct and not typeEq(tc.typ, elemType): mixed = true
        if elems.len == 0 and arrTypeCur.typeKind != FlexarrayT:
          # `(aconstr T)`: the all-zero array, whatever `T`'s length
          result = rawConst(genTypeLLVMReadOnly(c, arrTypeCur), "zeroinitializer")
        elif mixed:
          # variants with an anonymous type: same size and place, but no array
          result = rawConst(newLLStructType(elemTypes, packed = true),
                            "<{ " & elems.join(", ") & " }>")
        else:
          let arrTyp = newLLArrayType(elems.len, elemType)
          result = rawConst(arrTyp, "[ " & elems.join(", ") & " ]")
    of CastC, ConvC:
      n.into:
        skip n
        result = genGlobalConstr(c, n, declaredType)
        while n.hasMore: skip n
    of SufC:
      n.into:
        result = genGlobalConstr(c, n, declaredType)
        skip n
        while n.hasMore: skip n
    of AddrC, HaddrC:
      n.into:
        if n.kind == Symbol:
          let name = mangleSym(c, n.symId)
          c.requestedSyms.incl n.symId
          result = llGlobalRef(name, c.prim.ptrT)
          inc n
        else:
          error c.m, "unsupported address constant; only plain symbols are currently handled: ", n
        while n.hasMore: skip n
    else:
      error c.m, "unhandled expression in global constant: ", n
