# The induction-variable rewrite hoists `addr lb.data[0]` out of a loop. A
# pointer to `lb` that outlives the expression making it lets a call in the
# loop rebind `lb.data`: one stored in an object (`addr lb`), or one a callee
# keeps of the `var` parameter it is handed (`keep`, or `keepA` through a cycle
# of calls whose other routine keeps it). An escaped pointer to a
# bare pointer `q` rebinds `q` itself. Expected (see .output): the first two
# stores go to `a`, the rest to `c`.

import std/syncio

type
  Arr = nil ptr UncheckedArray[int]
  Buf = object
    data: Arr
    len: int
  Holder = object
    p: nil ptr Buf

proc rebind(h: Holder; c: Arr) {.noinline.} =
  let q = h.p
  if q != nil: q.data = c

proc keep(h: var Holder; b: var Buf) {.noinline.} = h.p = addr b

proc keepB(h: var Holder; b: var Buf; d: int) {.noinline.}

proc keepA(h: var Holder; b: var Buf; d: int) {.noinline.} =
  if d > 0: keepB(h, b, d - 1)

proc keepB(h: var Holder; b: var Buf; d: int) {.noinline.} =
  if d > 0: keepA(h, b, d - 1)
  else: h.p = addr b

proc keptInCycle(n: int) {.noinline.} =
  var a = default(array[8, int])
  var c = default(array[8, int])
  var lb = Buf(data: cast[Arr](addr a), len: 8)
  var h = Holder(p: nil)
  keepA(h, lb, 3)
  var k = 10
  for i in 0 ..< n:
    lb.data[i] = 7
    k = k - 1
    if k == 8: rebind(h, cast[Arr](addr c))
  echo a[0], a[1], a[2], a[3], a[4], a[5], " ", c[0], c[1], c[2], c[3], c[4], c[5]

proc storedPtr(n: int) {.noinline.} =
  var a = default(array[8, int])
  var c = default(array[8, int])
  var lb = Buf(data: cast[Arr](addr a), len: 8)
  let h = Holder(p: addr lb)
  var k = 10
  for i in 0 ..< n:
    lb.data[i] = 7
    k = k - 1
    if k == 8: rebind(h, cast[Arr](addr c))
  echo a[0], a[1], a[2], a[3], a[4], a[5], " ", c[0], c[1], c[2], c[3], c[4], c[5]

proc keptVarArg(n: int) {.noinline.} =
  var a = default(array[8, int])
  var c = default(array[8, int])
  var lb = Buf(data: cast[Arr](addr a), len: 8)
  var h = Holder(p: nil)
  keep(h, lb)
  var k = 10
  for i in 0 ..< n:
    lb.data[i] = 7
    k = k - 1
    if k == 8: rebind(h, cast[Arr](addr c))
  echo a[0], a[1], a[2], a[3], a[4], a[5], " ", c[0], c[1], c[2], c[3], c[4], c[5]

proc pointerBase(n: int) {.noinline.} =
  var a = default(array[8, int])
  var c = default(array[8, int])
  var q = cast[Arr](addr a)
  let pp = addr q
  var k = 10
  for i in 0 ..< n:
    q[i] = 7
    k = k - 1
    if k == 8: pp[] = cast[Arr](addr c)
  echo a[0], a[1], a[2], a[3], a[4], a[5], " ", c[0], c[1], c[2], c[3], c[4], c[5]

storedPtr(6)
keptVarArg(6)
keptInCycle(6)
pointerBase(6)
