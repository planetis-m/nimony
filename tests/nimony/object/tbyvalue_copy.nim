## An object above the by-reference size, passed by value: the parameter keeps the
## value of the call although the callee writes the caller's variable, and a write to
## a `sink` parameter does not reach that variable.
## (planetis-m/nimony-bugs-llms#1195)

import std/syncio

type
  Vec3 = object
    a, b, c: int
  Block {.bycopy.} = object
    a: array[12, int]

var g = Vec3(a: 1, b: 2, c: 3)
var gb: Block

proc writesGlobal(x: Vec3): int {.noinline.} =
  {.cast(assumeSync).}:
    g.a = 5
  result = x.a

proc writesPointee(x: Vec3; p: ptr Vec3): int {.noinline.} =
  p.a = 5
  result = x.a

proc onStack(a, b, c, d, e, f, h, i: int; x: Vec3; p: ptr Vec3): int {.noinline.} =
  p.a = 5
  result = x.a + a + i

proc writesBlock(x: Block; p: ptr Block; i: int): int {.noinline.} =
  p.a[i] = 5
  result = x.a[i]

proc writesParam(x: sink Vec3): int {.noinline.} =
  x.a = x.a + 10
  result = x.a

proc viaIndirect(f: proc (x: Vec3): int {.nimcall.}): int {.noinline.} =
  {.cast(assumeSync).}:
    g.a = 1
    result = f(g)

proc main() =
  {.cast(assumeSync).}:
    echo "global ", writesGlobal(g), " ", g.a
    echo "indirect ", viaIndirect(writesGlobal), " ", g.a

  var arr = [Vec3(a: 1, b: 2, c: 3), Vec3(a: 2, b: 2, c: 3)]
  let p = cast[ptr UncheckedArray[Vec3]](addr arr)
  echo "pointee ", writesPointee(p[1], addr p[1]), " ", arr[1].a

  var loc = Vec3(a: 1, b: 2, c: 3)
  echo "stack ", onStack(1, 2, 3, 4, 5, 6, 7, 8, loc, addr loc), " ", loc.a

  {.cast(assumeSync).}:
    gb.a[3] = 1
    echo "bycopy ", writesBlock(gb, addr gb, 3), " ", gb.a[3]

  let kept = Vec3(a: 1, b: 2, c: 3)
  echo "sink ", writesParam(kept), " ", kept.a

main()
