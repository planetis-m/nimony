# The induction-variable rewrite hoists `addr buf.data[0]` out of a loop only if
# nothing in the loop rebinds `buf.data`. `addr lb` marks `lb` aliased for the
# whole routine, so a rebind through the other spelling counts: the loop
# indexes `lb.data` and rebinds `p.data` (`p = addr lb`), or the reverse.
# Expected (see .output): the first two stores go to `a`, the rest to `c`.

import std/syncio

type
  Arr = nil ptr UncheckedArray[int]
  Buf = object
    data: Arr
    len: int

proc viaPtrRebind(n: int) {.noinline.} =
  var a = default(array[8, int])
  var c = default(array[8, int])
  var lb = Buf(data: cast[Arr](addr a), len: 8)
  let p = addr lb
  var k = 10
  for i in 0 ..< n:
    lb.data[i] = 7
    k = k - 1
    if k == 8:
      p.data = cast[Arr](addr c)
  echo a[0], a[1], a[2], a[3], a[4], a[5], " ", c[0], c[1], c[2], c[3], c[4], c[5]

proc viaSlotRebind(n: int) {.noinline.} =
  var a = default(array[8, int])
  var c = default(array[8, int])
  var lb = Buf(data: cast[Arr](addr a), len: 8)
  let p = addr lb
  var k = 10
  for i in 0 ..< n:
    p.data[i] = 7
    k = k - 1
    if k == 8:
      lb.data = cast[Arr](addr c)
  echo a[0], a[1], a[2], a[3], a[4], a[5], " ", c[0], c[1], c[2], c[3], c[4], c[5]

viaPtrRebind(6)
viaSlotRebind(6)
