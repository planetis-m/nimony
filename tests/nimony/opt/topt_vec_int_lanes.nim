# Integer loops under the vectorizer: an integer add or fill must not use a
# float row, and every access must be as wide as the loop's lanes. The values
# are negative or wrap: small positive ones add up the same as floats.

import std / syncio

template show(r: untyped) =
  for i in 0 ..< r.len: write stdout, $r[i] & " "
  echo ""

proc addAll[T](r: var openArray[T]; a, b: openArray[T]) {.untyped, noinline.} =
  if a.len < r.len or b.len < r.len: return
  for i in 0 ..< r.len: r[i] = a[i] + b[i]

proc addScalar[T](r: var openArray[T]; a: openArray[T]; k: T) {.untyped, noinline.} =
  if a.len < r.len: return
  for i in 0 ..< r.len: r[i] = a[i] + k

proc fill[T](r: var openArray[T]; k: T) {.untyped, noinline.} =
  for i in 0 ..< r.len: r[i] = k

proc elementwise[T](x, y, k: T) {.untyped.} =
  var r = default(array[19, T])
  var a = default(array[19, T])
  var b = default(array[19, T])
  for i in 0 ..< 19:
    a[i] = x
    b[i] = y
  addAll(r, a, b)
  show r
  addScalar(r, a, k)
  show r
  fill(r, k)
  show r

proc sum(a: openArray[int32]): int32 {.noinline.} =
  result = 0'i32
  for i in 0 ..< a.len: result = result + a[i]

# Every start and length: no element is missed, none past the end is written.

proc inRange[T](old, x, k: T) {.untyped.} =
  var bad = 0
  for start in 0 .. 3:
    for n in 0 .. 35:
      var r = default(array[41, T])
      var s = default(array[41, T])
      var a = default(array[41, T])
      for i in 0 ..< 41:
        r[i] = old
        s[i] = old
        a[i] = x
      fill(toMutOpenArray(r, start, start + n - 1), k)
      for i in 0 ..< 41:
        let want = if i >= start and i < start + n: k else: old
        if r[i] != want: inc bad
      for i in 0 ..< 41: r[i] = old
      addScalar(toMutOpenArray(r, start, start + n - 1), a, k)
      addAll(toMutOpenArray(s, start, start + n - 1), a, toOpenArray(r, start, start + n - 1))
      for i in 0 ..< 41:
        let within = i >= start and i < start + n
        if r[i] != (if within: x + k else: old): inc bad
        if s[i] != (if within: x + x + k else: old): inc bad
  echo "wrong: ", bad

# Literals, and an element updated in place, through raw pointers only.

proc literals(r, a: ptr UncheckedArray[int8]; n: int) {.noinline.} =
  for i in 0 ..< n: r[i] = -3'i8
  for i in 0 ..< n - 1: r[i] = a[i] + 100'i8

proc literals(r, a: ptr UncheckedArray[int64]; n: int) {.noinline.} =
  for i in 0 ..< n: r[i] = -3
  for i in 0 ..< n - 1: r[i] = a[i] + 0x7000_0000_0000_0000

proc increment[T](r, a: ptr UncheckedArray[T]; n: int; k: T) {.untyped, noinline.} =
  for i in 0 ..< n: r[i] += a[i]
  for i in 0 ..< n: r[i] += k

proc rawPointers[T](x, k: T) {.untyped.} =
  var r = default(array[19, T])
  var a = default(array[19, T])
  for i in 0 ..< 19: a[i] = x
  let pr = cast[ptr UncheckedArray[T]](addr r[0])
  let pa = cast[ptr UncheckedArray[T]](addr a[0])
  increment(pr, pa, 18, k)
  # overlapping ranges: each element adds the one just written
  increment(cast[ptr UncheckedArray[T]](addr a[1]), pa, 18, T(0))
  echo r[0], " ", r[16], " ", r[17], " ", r[18], " ", a[1], " ", a[18]

# A store next to a sum of another type.

proc addAndSum(r, a: ptr UncheckedArray[int32]; f: ptr UncheckedArray[float32];
               n: int): float32 {.noinline.} =
  result = 0'f32
  for i in 0 ..< n:
    r[i] = a[i] + a[i]
    result = result + f[i]

proc fillAndSum[T](r: ptr UncheckedArray[T]; f: ptr UncheckedArray[float64];
                   n: int; k: T): float64 {.noinline.} =
  result = 0.0
  for i in 0 ..< n:
    r[i] = k
    result = result + f[i]

proc copyAndSum(r, a: ptr UncheckedArray[int16]; f: ptr UncheckedArray[float32];
                n: int): float32 {.noinline.} =
  result = 0'f32
  for i in 0 ..< n:
    r[i] = a[i]
    result = result + f[i]

proc main =
  elementwise(-1'i8, 1'i8, -3'i8)
  elementwise(1_000_000_000'i32, 7'i32, -5'i32)
  elementwise(4_000_000_000'u32, 1'u32, 300_000_000'u32)
  elementwise(-1'i64, 1'i64, -5'i64)
  inRange(1'i8, 100'i8, 100'i8)
  inRange(1'u16, 65_000'u16, 40_000'u16)
  inRange(1'i32, -7'i32, low(int32))
  inRange(1'i64, high(int64), -2'i64)

  rawPointers(100'i8, 1'i8)
  rawPointers(65_000'u16, 40_000'u16)
  rawPointers(high(int32), -5'i32)
  rawPointers(-101'i64, high(int64))
  var r8 = default(array[19, int8])
  var a8 = default(array[19, int8])
  var r64 = default(array[19, int64])
  var a64 = default(array[19, int64])
  for i in 0 ..< 19:
    a8[i] = 100'i8
    a64[i] = high(int64)
  literals(cast[ptr UncheckedArray[int8]](addr r8[0]), cast[ptr UncheckedArray[int8]](addr a8[0]), 18)
  literals(cast[ptr UncheckedArray[int64]](addr r64[0]), cast[ptr UncheckedArray[int64]](addr a64[0]), 18)
  echo r8[0], " ", r8[16], " ", r8[17], " ", r8[18]
  echo r64[0], " ", r64[16], " ", r64[17], " ", r64[18]

  var a32 = default(array[16, int32])
  var a16 = default(array[16, int16])
  var f32 = default(array[16, float32])
  var f64 = default(array[16, float64])
  for i in 0 ..< 16:
    a32[i] = -1'i32
    a16[i] = -2'i16
    f32[i] = 1'f32
    f64[i] = 1.0
  echo sum(a32)
  # the first nine elements are written, the others stay as they are
  var r32 = default(array[16, int32])
  var r16 = default(array[16, int16])
  var rb = default(array[16, bool])
  let pr32 = cast[ptr UncheckedArray[int32]](addr r32[0])
  let pr16 = cast[ptr UncheckedArray[int16]](addr r16[0])
  let prb = cast[ptr UncheckedArray[bool]](addr rb[0])
  let pa32 = cast[ptr UncheckedArray[int32]](addr a32[0])
  let pa16 = cast[ptr UncheckedArray[int16]](addr a16[0])
  let pf32 = cast[ptr UncheckedArray[float32]](addr f32[0])
  let pf64 = cast[ptr UncheckedArray[float64]](addr f64[0])
  echo addAndSum(pr32, pa32, pf32, 9)
  show r32
  echo fillAndSum(pr32, pf64, 9, -5'i32)
  show r32
  echo fillAndSum(prb, pf64, 9, true)
  show rb
  echo copyAndSum(pr16, pa16, pf32, 9)
  show r16

main()
