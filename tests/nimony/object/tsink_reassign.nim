# Assigning a constructor or a call result to a `sink` parameter. The native back end
# keeps a two-word object in two registers and a larger one behind a pointer.
import std/[assertions, syncio]

# two words, in two registers
type
  B2 {.inheritable, pure.} = object
    a, b: int
  R = ref object
    v: int
  H = object
    r: R
    n: int

proc mk2(i: int): B2 {.noinline.} = B2(a: i, b: i + 1)
proc fromCtor(x: sink B2; i: int): int {.noinline.} =
  x = B2(a: i, b: i + 1)
  result = x.a * 10 + x.b
proc fromCall(x: sink B2; i: int): int {.noinline.} =
  x = mk2(i)
  result = x.a * 10 + x.b
proc swapped(p: int; x: sink B2; q: int): int {.noinline.} =
  x = B2(a: x.b, b: x.a)
  result = (x.a * 10 + x.b) * 10 + p - q
proc looped(x: sink B2; n: int): int {.noinline.} =
  for i in 0 ..< n:
    if i mod 2 == 0: x = B2(a: x.b + i, b: x.a)
    else: x = mk2(x.b)
  result = x.a * 10 + x.b
proc hooked(x: sink H; i: int): int {.noinline.} =
  x = H(r: R(v: i), n: x.r.v)
  result = x.r.v * 10 + x.n

echo fromCtor(B2(a: 1, b: 2), 5)
echo fromCall(B2(a: 1, b: 2), 5)
let keep = B2(a: 3, b: 4)
assert swapped(7, keep, 2) == 435
assert looped(keep, 3) == 63
assert keep.a == 3 and keep.b == 4
assert hooked(H(r: R(v: 3), n: 1), 7) == 73

# larger, behind a pointer
type
  V = object
    a, b, c: int
proc mkV(n: int): V {.noinline.} = V(a: n, b: n + 1, c: n + 2)
proc rot(x: V): V {.noinline.} = V(a: x.b, b: x.c, c: x.a)
proc bigCall(x: sink V): int {.noinline.} =
  x = mkV(8)
  result = x.a
proc bigSelf(x: sink V; i: int): int {.noinline.} =
  if i > 0: x = mkV(x.c)
  x = rot(x)
  result = (x.a * 10 + x.b) * 10 + x.c

echo bigCall(V(a: 1, b: 2, c: 3))
assert bigSelf(V(a: 1, b: 2, c: 3), 1) == 453
