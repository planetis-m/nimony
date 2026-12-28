# Memory-span intrinsics (`cmpMemIns` & co. with a byte count) whose operands have a
# computed base, while several locals are live: evaluating one operand can need every
# scratch register the native back end keeps, so it may not hold one for another.
# Not in `opt/`: the optimizer removes the locals.
import std/syncio

type Tri = object
  a, b, c: int

template withLocals(body: untyped): untyped {.untyped.} =
  let v0 = s * 3 + i
  let v1 = s * 4 + i
  let v2 = s * 5 + i
  let v3 = s * 6 + i
  let v4 = s * 7 + i
  let v5 = s * 8 + i
  body
  result += v0 + v1 * 2 + v2 * 5 + v3 * 10 + v4 * 17 + v5 * 26 + i + s

proc crowdedWord(d, b: ptr Tri; i, s: int): int {.noinline.} =
  withLocals:
    let c = cmpMemIns(cast[ptr int](d)[], cast[ptr int](b)[], sizeof(int))
    result = (if c < 0: 1 elif c > 0: 2 else: 3)

proc crowdedByte(d, b: ptr Tri; i, s: int): int {.noinline.} =
  withLocals:
    let c = cmpMemIns(cast[ptr int32](b)[], cast[ptr int32](d)[], 1)
    result = (if c < 0: 1 elif c > 0: 2 else: 3)

proc crowdedPair(d, b: ptr Tri; i, s: int): int {.noinline.} =
  withLocals:
    let c = cmpMemIns(cast[ptr int](d)[], cast[ptr int](b)[], 2 * sizeof(int))
    result = (if c < 0: 1 elif c > 0: 2 else: 3)

proc crowdedField(d, b: ptr Tri; i, s: int): int {.noinline.} =
  withLocals:
    let c = cmpMemIns(d.b, b.b, sizeof(int))
    result = (if c < 0: 1 elif c > 0: 2 else: 3)

proc crowdedCopy(d, b: ptr Tri; i, s: int): int {.noinline.} =
  withLocals:
    let v6 = s * 9 + i
    copyMemIns(cast[ptr int](d)[], cast[ptr int](b)[], sizeof(int))
    copyMemIns(cast[ptr UncheckedArray[int]](d)[i], cast[ptr UncheckedArray[int]](b)[i], 2 * sizeof(int))
    zeroMemIns(cast[ptr UncheckedArray[int]](b)[i], 2 * sizeof(int))
    result = v6

var t1 = Tri(a: 1, b: 2, c: 3)
var t2 = Tri(a: 4, b: 5, c: 6)
echo crowdedWord(addr t1, addr t2, 1, 5), " ", crowdedByte(addr t1, addr t2, 1, 5)
echo crowdedPair(addr t1, addr t2, 1, 5), " ", crowdedField(addr t1, addr t2, 1, 5)
echo crowdedCopy(addr t1, addr t2, 1, 5)
echo t1.a, t1.b, t1.c, " ", t2.a, t2.b, t2.c
