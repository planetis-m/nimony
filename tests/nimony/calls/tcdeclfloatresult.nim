# A C-convention proc returns a small object with float fields where the platform's C
# does: SysV in xmm0 and xmm1, Win64 in rax. Caller and callee must agree on it.

import std/syncio

type
  F1 {.bycopy.} = object
    x: float32
  F2 {.bycopy.} = object
    x, y: float32
  D1 {.bycopy.} = object
    d: float64
  DL {.bycopy.} = object
    d: float64
    n: int64

proc f1(n: int32): F1 {.cdecl.} = F1(x: float32(n) + 0.5'f32)
proc f2(v: F2; d: D1): F2 {.cdecl.} = F2(x: v.y + float32(d.d), y: v.x)
proc d1(v: F1): D1 {.cdecl.} = D1(d: float64(v.x) + 0.25)
proc dl(v: D1; n: int64): DL {.cdecl.} = DL(d: v.d, n: n)

proc viaValue(f: proc (v: F2; d: D1): F2 {.cdecl.}; v: F2): F2 {.noinline.} =
  f(v, D1(d: 4))

echo f1(3).x == 3.5'f32
let a = f2(F2(x: 1, y: 2), D1(d: 4))
echo a.x == 6'f32, " ", a.y == 1'f32
let b = viaValue(f2, F2(x: 1, y: 2))
echo b.x == 6'f32, " ", b.y == 1'f32
echo d1(F1(x: 1)).d == 1.25
let c = dl(D1(d: 1.5), 9)
echo c.d == 1.5, " ", c.n
