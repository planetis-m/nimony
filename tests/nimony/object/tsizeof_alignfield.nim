# A const `sizeof` counts the `align` pragma of a field, as the run-time one does.
import std/syncio

const Eight = 8

type
  Aligned = object
    n: int32
    d {.align: 16.}: int32
  ConstExpr = object
    n: int32
    d {.align: 4 * Eight.}: byte
  Packed {.packed.} = object
    a: byte
    b {.align: 16.}: int32
    c: byte
  Union {.union.} = object
    a: byte
    b {.align: 16.}: int32
  Base {.inheritable.} = object
    n {.align: 32.}: int32
  Derived = object of Base
    z: byte
  Variant = object
    a: byte
    case k {.align: 4.}: bool
    of true:
      x {.align: 16.}: int32
    of false:
      y: byte
  Holder = object
    b: array[3, Aligned]
    c: byte
  Large = object # over 24 bytes only through `align`: passed by pointer
    n: int32
    d {.align: 32.}: int32

const atCompileTime = [sizeof(Aligned), sizeof(ConstExpr), sizeof(Packed), sizeof(Union),
  sizeof(Derived), sizeof(Variant), sizeof(Holder), sizeof((byte, Aligned))]
let atRunTime = [sizeof(Aligned), sizeof(ConstExpr), sizeof(Packed), sizeof(Union),
  sizeof(Derived), sizeof(Variant), sizeof(Holder), sizeof((byte, Aligned))]
for i in 0 ..< atRunTime.len:
  echo atCompileTime[i], " ", atRunTime[i]

proc sum(x: Large): int {.noinline.} = int(x.n) + int(x.d)
proc call(f: proc (x: Large): int {.nimcall.}; x: Large): int {.noinline.} = f(x)
let v = Large(n: 1, d: 2)
echo sum(v), " ", call(proc (x: Large): int {.nimcall.} = int(x.d), v), " ", sum(Large(n: 3, d: 4))
