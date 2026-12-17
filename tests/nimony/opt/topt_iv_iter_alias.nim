# An inline iterator binds a by-value parameter to the caller's location
# through a pointer (`iterinliner.bindsByAddr`), so the loop indexes
# `(*lf).data` while its body may rebind the same field as `ws[0].b.data`. The
# induction-variable rewrite must then not hoist `addr (*lf).data[0]`: the
# iterator reads the new buffer after the rebind (#3425).
# Expected (see .output): 1, 2 from `a`, then 30, 40, 50, 60 from `c`, folded
# as `acc * 7 + x` (1, 2, 3, 4, 5, 6 would give 22875).

import std/syncio

type
  Arr = nil ptr UncheckedArray[int]
  Buf = object
    data: Arr
    len: int
  W = object
    b: Buf

iterator elems(b: Buf; n: int): int =
  var i = 0
  while i < n:
    yield b.data[i]
    inc i

proc viaIterator(n, z: int) {.noinline.} =
  var a = [1, 2, 3, 4, 5, 6, 7, 8]
  var c = [10, 20, 30, 40, 50, 60, 70, 80]
  # `ws[z].b`, indexed by a variable, is not a simple location: the iterator
  # reaches it through a pointer
  var ws = [W(b: Buf(data: cast[Arr](addr a), len: 8))]
  var acc = 0
  var k = 10
  for x in elems(ws[z].b, n):
    acc = acc * 7 + x
    k = k - 1
    if k == 8:
      ws[0].b.data = cast[Arr](addr c)   # the same slot: `ws` has one element
  echo acc

viaIterator(6, 0)
