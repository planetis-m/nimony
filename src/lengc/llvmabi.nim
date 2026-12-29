# included from llvmcodegen.nim
# Lowers objects and arrays passed by value to what the platform's C ABI wants.
# An IR struct argument gets one register per scalar, which no C ABI does.

proc abiRule(c: LLVMCode): AbiRule =
  var cpu = when defined(amd64): "amd64" elif defined(arm64): "arm64" else: ""
  var win = defined(windows)
  for f in c.m.facts:
    case f.normalize
    of "amd64", "arm64": cpu = f.normalize
    of "i386", "arm", "riscv64", "riscv32", "powerpc64", "powerpc64el", "wasm32": cpu = ""
    of "windows": win = true
    of "linux", "macosx": win = false
    else: discard
  result =
    if cpu == "amd64": (if win: arWin64 else: arSysV)
    elif cpu == "arm64" and not win: arAapcs64
    else: arNone

proc abiLeaves(c: var LLVMCode; n: Cursor; packed: bool; base: int;
               leaves: var seq[AbiLeaf]): bool =
  ## The scalars of `n` with their offsets; all members of a union count.
  ## False for a type this cannot describe (bit fields).
  case n.typeKind
  of ObjectT, UnionT:
    var size = 0
    let overlap = n.typeKind == UnionT
    template place(member: (int, int)): int =
      let (sz, al0) = member
      let al = if packed or al0 < 8: 8 else: al0
      let at = if overlap: 0 else: (size + al - 1) div al * al
      size = at + sz
      base + at
    var nn = n
    result = true
    nn.into:
      if not overlap:
        if nn.kind == Symbol:
          let at = place((typeSizeBits(c, nn), typeAlignBits(c, nn)))
          if not abiLeaves(c, nn, false, at, leaves): return false
        inc nn
      while nn.hasMore:
        if nn.substructureKind == FldU:
          let fdecl = takeFieldDecl(nn)
          if extractBitfieldBits(fdecl.pragmas) > 0: return false
          let at = place((typeSizeBits(c, fdecl.typ), typeAlignBits(c, fdecl.typ)))
          if not abiLeaves(c, fdecl.typ, false, at, leaves): return false
        elif nn.typeKind in {ObjectT, UnionT}:
          let at = place(aggrLayoutBits(c, nn, packed = false))
          if not abiLeaves(c, nn, false, at, leaves): return false
          skip nn
        elif isUnionBranch(nn):
          let b = asUnionBranch(nn)
          if b.body.typeKind == ObjectT:
            let at = place(aggrLayoutBits(c, b.body, packed))
            if not abiLeaves(c, b.body, packed, at, leaves): return false
          skip nn
        else:
          skip nn
  of ArrayT:
    let elem = n.firstSon
    let elemBits = typeSizeBits(c, elem)
    result = true
    if elemBits > 0:
      for i in 0 ..< typeSizeBits(c, n) div elemBits:
        if not abiLeaves(c, elem, false, base + i * elemBits, leaves): return false
  of NoType:
    result = false
    if n.kind == Symbol:
      let d = c.m.getDeclOrNil(n.symId)
      if d != nil and d.kind == TypeY:
        let decl = asTypeDecl(d.pos)
        result = abiLeaves(c, decl.body, declIsPacked(decl), base, leaves)
  of EnumT:
    result = abiLeaves(c, n.firstSon, packed, base, leaves)
  of FlexarrayT, VoidT, VarargsT, ParamsT:
    result = true
  else:
    leaves.add AbiLeaf(offset: base, size: typeSizeBits(c, n),
                       isFloat: n.typeKind == FT)
    result = leaves[^1].size <= 64

proc isAggr(c: var LLVMCode; t: Cursor): bool =
  case t.typeKind
  of ObjectT, UnionT, ArrayT: result = true
  of NoType:
    result = false
    if t.kind == Symbol:
      let d = c.m.getDeclOrNil(t.symId)
      if d != nil and d.kind == TypeY:
        result = isAggr(c, asTypeDecl(d.pos).body)
  else: result = false

proc classifySysV(leaves: seq[AbiLeaf]; bits: int; parts: var seq[LLType];
                  gprs, sses: var int): bool =
  ## False: in memory.
  if bits > 128: return false
  var isInt = [false, false]
  for lf in leaves:
    if lf.offset mod lf.size != 0: return false   # misaligned field
    if not lf.isFloat: isInt[lf.offset div 64] = true
  for w in 0 ..< (bits + 63) div 64:
    let rest = min(bits - w * 64, 64)
    if isInt[w]:
      inc gprs
      parts.add newLLIntType(rest)
    else:
      inc sses
      parts.add newLLFloatType(if rest <= 32: 32 else: 64)
  result = true

proc classify(c: var LLVMCode; st: var AbiState; t: Cursor; isRet: bool): AbiPass =
  result = AbiPass(kind: akAsIs)
  if st.rule == arNone: return
  if not isAggr(c, t):
    if isRet: discard
    elif t.typeKind == FT: st.sses = max(st.sses - 1, 0)
    else: st.gprs = max(st.gprs - max(1, typeSizeBits(c, t) div 64), 0)
    return
  let bits = typeSizeBits(c, t)
  if bits == 0: return
  var leaves: seq[AbiLeaf] = @[]
  if bits <= 256 and not abiLeaves(c, t, false, 0, leaves): return
  let al = max(typeAlignBits(c, t) div 8, 1)
  var mem = false
  case st.rule
  of arSysV:
    var g = 0
    var s = 0
    if classifySysV(leaves, bits, result.parts, g, s) and
        (isRet or (g <= st.gprs and s <= st.sses)):
      if not isRet:
        st.gprs -= g
        st.sses -= s
    else: mem = true
  of arAapcs64:
    var hfa = leaves.len > 0 and bits <= 256
    for lf in leaves:
      if not lf.isFloat or lf.size != leaves[0].size: hfa = false
    if hfa and bits div leaves[0].size <= 4:
      result.parts.add newLLArrayType(bits div leaves[0].size,
                                      newLLFloatType(leaves[0].size))
    elif bits <= 64: result.parts.add newLLIntType(64)
    elif bits <= 128: result.parts.add newLLArrayType(2, newLLIntType(64))
    else: mem = true
  of arWin64:
    if bits in [8, 16, 32, 64]: result.parts.add newLLIntType(bits)
    else: mem = true
  of arNone: discard
  if mem:
    result.kind = akByRef
    result.parts = @[]
    let typ = serialize(genTypeLLVMReadOnly(c, t))
    if isRet:
      result.attrs = " sret(" & typ & ") align " & $al
      if st.rule == arSysV: dec st.gprs
    elif st.rule == arSysV:
      result.attrs = " byval(" & typ & ") align " & $max(al, 8)
  else:
    result.kind = akParts

proc initAbiState(c: LLVMCode): AbiState =
  AbiState(rule: abiRule(c), gprs: 6, sses: 8)

func byRefType(p: AbiPass): LLType =
  LLType(kind: llPtr, ptrAttrs: p.attrs)

func partsType(p: AbiPass): LLType =
  if p.parts.len == 1: result = p.parts[0]
  else:
    var fields: seq[LLStructField] = @[]
    for x in p.parts: fields.add LLStructField(typ: x)
    result = newLLStructType(fields)

proc abiTemp(c: var LLVMCode; typ: Cursor): LLValue =
  ## Room for the value and for the registers that stand for it.
  let name = c.nextTemp() & ".abi"
  c.emitAlloca(name, newLLArrayType(max(typeSizeBits(c, typ) div 8, 16), c.prim.i8), 16)
  result = llReg(name, c.prim.ptrT)

proc partPtr(c: var LLVMCode; p: LLValue; i: int): LLValue =
  if i == 0: return p
  let byteT = c.prim.i8
  let offset = llIntTextC($(i * 8), c.prim.i64)
  result = c.emitGEP(byteT, p, [offset])

proc addAbiParams(p: AbiPass; typ: LLType; res: var seq[LLType]) =
  case p.kind
  of akAsIs: res.add typ
  of akParts:
    for x in p.parts: res.add x
  of akByRef: res.add byRefType(p)

proc lowerArg(c: var LLVMCode; p: AbiPass; typ: Cursor; arg: LLValue;
              res: var seq[LLValue]) =
  case p.kind
  of akAsIs: res.add arg
  of akParts:
    let tmp = abiTemp(c, typ)
    c.emitStore(arg, tmp)
    for i, x in p.parts:
      let at = partPtr(c, tmp, i)
      res.add c.emitLoad(at, x)
  of akByRef:
    let tmp = abiTemp(c, typ)
    c.emitStore(arg, tmp)
    res.add llReg(tmp.regName, byRefType(p))

proc sigOf(c: var LLVMCode; params, ret: Cursor): AbiSig =
  result = AbiSig(ret: ret, known: true)
  if params.kind == TagLit:
    var p = params
    p.loopInto:
      let d = takeParamDecl(p)
      if d.typ.typeKind != VarargsT: result.params.add d.typ
