# Small objects with float fields, and `{.packed.}` ones with a misaligned field, to and
# from C code. SysV puts each 8-byte word that holds nothing but floats in an SSE
# register, and an object with a misaligned field in memory. For every shape: fixed
# parameter, variadic argument, result, parameter of a callback, result of a callback.

import std/syncio

{.compile: "floatobject.c".}

type
  F1 {.bycopy.} = object
    a: float32
  F2 {.bycopy.} = object
    a: float32
    b: float32
  F3 {.bycopy.} = object
    a: float32
    b: float32
    c: float32
  F4 {.bycopy.} = object
    a: float32
    b: float32
    c: float32
    d: float32
  D1 {.bycopy.} = object
    a: float64
  D2 {.bycopy.} = object
    a: float64
    b: float64
  DF {.bycopy.} = object
    a: float64
    b: float32
  DL {.bycopy.} = object
    a: float64
    b: int64
  LD {.bycopy.} = object
    a: int64
    b: float64
  FFL {.bycopy.} = object
    a: float32
    b: float32
    c: int64
  FI {.bycopy.} = object
    a: float32
    b: int32
  LL {.bycopy.} = object
    a: int64
    b: int64
  D3 {.bycopy.} = object
    a: float64
    b: float64
    c: float64
  F5 {.bycopy.} = object
    a: float32
    b: float32
    c: float32
    d: float32
    e: float32
  Arr {.bycopy.} = object
    a: array[4, float32]
  Nest {.bycopy.} = object
    a: F2
    b: float64
  UFloat {.union, bycopy.} = object
    d: float64
    f: array[2, float32]
  UMixed {.union, bycopy.} = object
    f: float32
    i: int32
  Variant {.bycopy.} = object
    case k: int64
    of 1'i64: d: float64
    else: f: float32
  PBI {.bycopy, packed.} = object
    a: int8
    b: int32
  PHIH {.bycopy, packed.} = object
    a: int16
    b: int32
    c: int16
  PIL {.bycopy, packed.} = object
    a: int32
    b: int64
  PFD {.bycopy, packed.} = object
    a: float32
    b: float64
  PBL {.bycopy, packed.} = object
    a: int8
    b: int64
  CaseL {.bycopy, packed.} = object
    h: char
    case k: uint8
    of 1'u8:
      c: char
      x: int64
    else: d: char
  CaseI {.bycopy, packed.} = object
    h: char
    case k: uint8
    of 1'u8:
      c: char
      x: int32
    else: d: char
  CaseD {.bycopy, packed.} = object
    h: char
    case k: uint8
    of 1'u8:
      c: char
      x: float64
    else: d: char
  CaseH {.bycopy, packed.} = object
    h: char
    case k: uint8
    of 1'u8:
      c: char
      x: int16
    else: d: char
  CaseF {.bycopy, packed.} = object
    a: int16
    b: int8
    case k: uint8
    of 1'u8:
      c: int8
      f: float32
    else: n: int32

proc fn(shape, role: int32): pointer {.importc: "fn", cdecl.}
proc variadic(shape, n: int32): int32 {.importc: "variadic", cdecl, varargs.}

proc good(v: F1): bool =
  v.a == 1.5'f32
proc good(v: F2): bool =
  v.a == 1.5'f32 and v.b == 2.5'f32
proc good(v: F3): bool =
  v.a == 1.5'f32 and v.b == 2.5'f32 and v.c == 3.5'f32
proc good(v: F4): bool =
  v.a == 1.5'f32 and v.b == 2.5'f32 and v.c == 3.5'f32 and v.d == 4.5'f32
proc good(v: D1): bool =
  v.a == 1.5'f64
proc good(v: D2): bool =
  v.a == 1.5'f64 and v.b == 2.5'f64
proc good(v: DF): bool =
  v.a == 1.5'f64 and v.b == 2.5'f32
proc good(v: DL): bool =
  v.a == 1.5'f64 and v.b == 12'i64
proc good(v: LD): bool =
  v.a == 11'i64 and v.b == 2.5'f64
proc good(v: FFL): bool =
  v.a == 1.5'f32 and v.b == 2.5'f32 and v.c == 13'i64
proc good(v: FI): bool =
  v.a == 1.5'f32 and v.b == 12'i32
proc good(v: LL): bool =
  v.a == 11'i64 and v.b == 12'i64
proc good(v: D3): bool =
  v.a == 1.5'f64 and v.b == 2.5'f64 and v.c == 3.5'f64
proc good(v: F5): bool =
  v.a == 1.5'f32 and v.b == 2.5'f32 and v.c == 3.5'f32 and v.d == 4.5'f32 and v.e == 5.5'f32
proc good(v: Arr): bool =
  v.a[0] == 1.5'f32 and v.a[1] == 2.5'f32 and v.a[2] == 3.5'f32 and v.a[3] == 4.5'f32
proc good(v: Nest): bool =
  v.a.a == 1.5'f32 and v.a.b == 2.5'f32 and v.b == 3.5
proc good(v: UFloat): bool =
  v.d == 1.5
proc good(v: UMixed): bool =
  v.f == 1.5'f32
proc good(v: Variant): bool =
  v.k == 1'i64 and v.d == 1.5
proc good(v: PBI): bool =
  v.a == 11'i8 and v.b == 12'i32
proc good(v: PHIH): bool =
  v.a == 11'i16 and v.b == 12'i32 and v.c == 13'i16
proc good(v: PIL): bool =
  v.a == 11'i32 and v.b == 12'i64
proc good(v: PFD): bool =
  v.a == 1.5'f32 and v.b == 2.5'f64
proc good(v: PBL): bool =
  v.a == 11'i8 and v.b == 12'i64
proc good(v: CaseL): bool =
  v.h == 'h' and v.k == 1'u8 and v.c == 'c' and v.x == 77'i64
proc good(v: CaseI): bool =
  v.h == 'h' and v.k == 1'u8 and v.c == 'c' and v.x == 77'i32
proc good(v: CaseD): bool =
  v.h == 'h' and v.k == 1'u8 and v.c == 'c' and v.x == 77.5
proc good(v: CaseH): bool =
  v.h == 'h' and v.k == 1'u8 and v.c == 'c' and v.x == 77'i16
proc good(v: CaseF): bool =
  v.a == 1'i16 and v.b == 2'i8 and v.k == 1'u8 and v.c == 3'i8 and v.f == 4.5'f32

template check(name: string; T, id, value: untyped) {.untyped.} =
  proc onTake(n: int32; v: T; after: int32; d: float64): int32 {.cdecl.} =
    result = if good(v) and n == 3 and after == 7 and d == 9.25: 1'i32 else: 0'i32
  proc onMake(n: int32): T {.cdecl.} =
    result = value
  proc run() {.noinline.} =
    let v = value
    let take = cast[proc (n: int32; v: T; after: int32; d: float64): int32 {.cdecl.}](fn(id, 0))
    let make = cast[proc (n: int32): T {.cdecl.}](fn(id, 1))
    let callTake = cast[proc (f: proc (n: int32; v: T; after: int32; d: float64): int32 {.cdecl.}): int32 {.cdecl.}](fn(id, 2))
    let callMake = cast[proc (f: proc (n: int32): T {.cdecl.}): int32 {.cdecl.}](fn(id, 3))
    echo name, " ", take(3, v, 7, 9.25), " ", variadic(id, 3'i32, v, 7'i32, 9.25), " ",
      good(make(3)), " ", callTake(onTake), " ", callMake(onMake)
  run()

check("F1", F1, 0, F1(a: 1.5'f32))
check("F2", F2, 1, F2(a: 1.5'f32, b: 2.5'f32))
check("F3", F3, 2, F3(a: 1.5'f32, b: 2.5'f32, c: 3.5'f32))
check("F4", F4, 3, F4(a: 1.5'f32, b: 2.5'f32, c: 3.5'f32, d: 4.5'f32))
check("D1", D1, 4, D1(a: 1.5'f64))
check("D2", D2, 5, D2(a: 1.5'f64, b: 2.5'f64))
check("DF", DF, 6, DF(a: 1.5'f64, b: 2.5'f32))
check("DL", DL, 7, DL(a: 1.5'f64, b: 12'i64))
check("LD", LD, 8, LD(a: 11'i64, b: 2.5'f64))
check("FFL", FFL, 9, FFL(a: 1.5'f32, b: 2.5'f32, c: 13'i64))
check("FI", FI, 10, FI(a: 1.5'f32, b: 12'i32))
check("LL", LL, 11, LL(a: 11'i64, b: 12'i64))
check("D3", D3, 12, D3(a: 1.5'f64, b: 2.5'f64, c: 3.5'f64))
check("F5", F5, 13, F5(a: 1.5'f32, b: 2.5'f32, c: 3.5'f32, d: 4.5'f32, e: 5.5'f32))
check("Arr", Arr, 14, Arr(a: [1.5'f32, 2.5'f32, 3.5'f32, 4.5'f32]))
check("Nest", Nest, 15, Nest(a: F2(a: 1.5'f32, b: 2.5'f32), b: 3.5))
check("UFloat", UFloat, 16, UFloat(d: 1.5))
check("UMixed", UMixed, 17, UMixed(f: 1.5'f32))
check("Variant", Variant, 18, Variant(k: 1'i64, d: 1.5))
check("PBI", PBI, 19, PBI(a: 11'i8, b: 12'i32))
check("PHIH", PHIH, 20, PHIH(a: 11'i16, b: 12'i32, c: 13'i16))
check("PIL", PIL, 21, PIL(a: 11'i32, b: 12'i64))
check("PFD", PFD, 22, PFD(a: 1.5'f32, b: 2.5'f64))
check("PBL", PBL, 23, PBL(a: 11'i8, b: 12'i64))
check("CaseL", CaseL, 24, CaseL(h: 'h', k: 1'u8, c: 'c', x: 77'i64))
check("CaseI", CaseI, 25, CaseI(h: 'h', k: 1'u8, c: 'c', x: 77'i32))
check("CaseD", CaseD, 26, CaseD(h: 'h', k: 1'u8, c: 'c', x: 77.5))
check("CaseH", CaseH, 27, CaseH(h: 'h', k: 1'u8, c: 'c', x: 77'i16))
check("CaseF", CaseF, 28, CaseF(a: 1'i16, b: 2'i8, k: 1'u8, c: 3'i8, f: 4.5'f32))

proc noFloatRegs(a, b, c, d, e, f, g: float64; v: F3; h: float64; w: F2; n: int32): int32 {.importc: "noFloatRegs", cdecl.}
proc noIntRegs(a, b, c, d, e, f: int32; v: DL; g: float64; w: F2): int32 {.importc: "noIntRegs", cdecl.}
proc sumF3(n: int32): int32 {.importc: "sumF3", cdecl, varargs.}
proc addF2(a, b: F2): F2 {.importc: "addF2", cdecl.}

proc swapped(v: F3; w: F2; x: DL; g: float64): int32 {.noinline.} =
  # The same registers in another order: a parallel move.
  noIntRegs(1, 2, 3, 4, 5, 6, x, g, w) + noFloatRegs(1, 2, 3, 4, 5, 6, 7, v, g, w, 9)

var total: F2

proc main() {.noinline.} =
  let v = F3(a: 1.5, b: 2.5, c: 3.5)
  let w = F2(a: 1.5, b: 2.5)
  echo swapped(v, w, DL(a: 1.5, b: 12), 8)
  {.cast(assumeSync).}:
    total = addF2(w, F2(a: 1, b: 2))
    let p = addr total
    p[] = addF2(total, p[])
    echo total.a == 5'f32, " ", total.b == 9'f32
  let s = @[F3(a: 1, b: 1, c: 1)]
  echo sumF3(5, s[0], s[0], v, s[0], s[0])
main()
