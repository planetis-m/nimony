# included from llvmcodegen.nim
type
  AbiRule = enum
    arNone, arSysV, arAapcs64, arWin64

  AbiKind = enum
    akAsIs      ## the IR type already is what the ABI wants (scalars)
    akParts     ## `parts` stand for the value
    akByRef     ## a pointer to a copy
  AbiPass = object
    kind: AbiKind
    parts: seq[LLType]
    attrs: string           # `byval`/`sret` text of an `akByRef` pointer

  AbiState = object
    rule: AbiRule
    gprs, sses: int         # registers that are still free (SysV)

  AbiLeaf = object
    offset, size: int       # bits
    isFloat: bool

  AbiSig = object
    ret: Cursor             # `.` for none
    params: seq[Cursor]
    known: bool
