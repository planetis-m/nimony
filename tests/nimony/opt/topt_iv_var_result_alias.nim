# A `var T` or `lent T` result borrows from the routine's first parameter, which
# is then passed by reference even when it is a by-value parameter
# (doc/language.md, "Var return type"): `addr slot(lb)` points into `lb`
# itself, so a store through it rebinds `lb.data` while the loop indexes it.
# Expected (see .output): the first two stores go to `a`, the rest to `c`.

import std/syncio

type
  Arr = nil ptr UncheckedArray[int]
  Buf = object
    data: Arr
    len: int

proc slot(b: Buf): var Arr {.noinline.} = b.data
proc view(b: Buf): lent Arr {.noinline.} = b.data

proc viaVar(n: int) {.noinline.} =
  var a = default(array[8, int])
  var c = default(array[8, int])
  var lb = Buf(data: cast[Arr](addr a), len: 8)
  let p = addr slot(lb)
  var k = 10
  for i in 0 ..< n:
    lb.data[i] = 7
    k = k - 1
    if k == 8: p[] = cast[Arr](addr c)
  echo a[0], a[1], a[2], a[3], a[4], a[5], " ", c[0], c[1], c[2], c[3], c[4], c[5]

proc viaLent(n: int) {.noinline.} =
  var a = default(array[8, int])
  var c = default(array[8, int])
  var lb = Buf(data: cast[Arr](addr a), len: 8)
  let p = cast[ptr Arr](addr view(lb))
  var k = 10
  for i in 0 ..< n:
    lb.data[i] = 7
    k = k - 1
    if k == 8: p[] = cast[Arr](addr c)
  echo a[0], a[1], a[2], a[3], a[4], a[5], " ", c[0], c[1], c[2], c[3], c[4], c[5]

viaVar(6)
viaLent(6)
