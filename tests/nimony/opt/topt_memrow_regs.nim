# The operands of `zeroMemIns`/`copyMemIns`/`cmpMemIns` are locations. Without a byte
# count they may live in registers. With one, the operation works on the memory that starts
# there, so the operand is passed by address, whatever expression names it.
import std/syncio

type
  P = object
    a, b: int
  Q = object
    lo, hi: uint32
    c: int

func sgn(x: int32): int = (if x < 0: -1 elif x > 0: 1 else: 0)
proc id[T](x: T): T {.noinline.} = x

# an integer in a register, part of it copied to memory
proc partInt(): int {.noinline.} =
  var d = 0
  let p = addr d
  let v = id(0x2222)
  copyMemIns(d, v, 1)
  result = p[]

proc partTwo(a, b: int): int {.noinline.} =
  var d = [0, 0]
  copyMemIns(d[0], a, 1)
  copyMemIns(d[1], b, 2)
  result = d[0] * 100000 + d[1]

# floats and bools in registers
proc partFloat(x, y: float): bool {.noinline.} =
  var f = x
  copyMemIns(f, y, 8 - 1)
  zeroMemIns(f, 7)
  result = cast[uint64](f) == (cast[uint64](x) and 0xFF00000000000000'u64)

proc bools(x, y: bool): bool {.noinline.} =
  var a = x
  let c = cmpMemIns(a, y) > 0
  copyMemIns(a, y)
  result = c and not a

# objects held in two registers: compared whole, in part, copied in part
proc cmpWhole(p, q: P): int {.noinline.} = sgn(cmpMemIns(p, q))
proc cmpPart(p, q: P): int {.noinline.} = sgn(cmpMemIns(p, q, 8))

proc copyPart(p: P): int {.noinline.} =
  var d = P(a: 10, b: 20)
  copyMemIns(d, p, 8)
  result = d.a * 100 + d.b

proc zeroPart(p: P): int {.noinline.} =
  var d = p
  zeroMemIns(d, 8)
  result = d.a * 100 + d.b

# one field of such an object, and a span that starts at one
proc copyField(p: Q): uint32 {.noinline.} =
  var d = 0x11111111'u32
  copyMemIns(d, p.hi, 2)
  result = d

proc cmpSpan(p, q: P): int {.noinline.} = sgn(cmpMemIns(p.a, q.a, 16))

# only the branch for `sizeof(T)` runs, but all of them are compiled
proc store[T](d: ptr T; s: T) {.noinline.} =
  if sizeof(T) >= 16: copyMemIns(d[], s, 16)
  else: copyMemIns(d[], s, 4)

proc load[T](s: ptr T; init: T): T {.noinline.} =
  result = init
  if sizeof(T) >= 16: copyMemIns(result, s[], 16)
  else: copyMemIns(result, s[], 4)

echo partInt(), " ", partTwo(0x2222, 0x3333)
echo partFloat(1.5, 2.25), " ", bools(true, false)
echo cmpWhole(P(a: 1, b: 2), P(a: 1, b: 3)), " ", cmpPart(P(a: 1, b: 2), P(a: 1, b: 3))
echo copyPart(P(a: 1, b: 2)), " ", zeroPart(P(a: 1, b: 2))
echo copyField(Q(lo: 1'u32, hi: 0x22222222'u32, c: 3))
echo cmpSpan(P(a: 1, b: 2), P(a: 1, b: 3))
var x = 0
var p = P(a: 0, b: 0)
store(addr x, 7)
store(addr p, P(a: 1, b: 2))
echo x, " ", p.a, p.b, " ", load(addr x, 0), " ", load(addr p, P(a: 0, b: 0)).b

# with a count the optimizer must not replace the field that starts the span by a local
type V3 = object
  x, y, z: int

proc spanField(d: var V3; s: V3; n: int) {.noinline.} =
  copyMemIns(d.x, s.x, n)
  copyMemIns(d.x, s.x, sizeof(V3))

proc spanLoop(s: V3; k: int): int {.noinline.} =
  result = 0
  var t = s
  for i in 0 ..< k:
    var d = [0, 0, 0]
    t.y = i
    copyMemIns(d[0], t.x, sizeof(d))
    result += d[0] * 100 + d[1] * 10 + d[2]

var v = V3(x: 0, y: 0, z: 0)
spanField(v, V3(x: 1, y: 2, z: 3), sizeof(V3))
echo v.x, v.y, v.z, " ", spanLoop(V3(x: 1, y: 2, z: 3), 3)

# a pointer variable as the operand: the pointer itself is copied
proc ptrVar(p: ptr int): bool {.noinline.} =
  var q: nil ptr int = nil
  copyMemIns(q, p, sizeof(p))
  result = cmpMemIns(q, p, sizeof(p)) == 0
  zeroMemIns(q, sizeof(p))
  result = result and q == nil
echo ptrVar(addr x)

proc ptrPart(x: int): int {.noinline.} =
  var d = cast[ptr int32](x)
  zeroMemIns(d, 1)
  result = cast[int](d)
echo ptrPart(0x1234)

# a source that a template or a conversion names is still a location
type Buf = object
  data: ptr UncheckedArray[uint8]
template `[]`(b: Buf; i: int): uint8 = b.data[i]

proc viaTemplate(b: Buf; at: int) {.noinline.} =
  var d = [0'u8, 0, 0, 0]
  copyMemIns(d[0], b[at], 4)
  echo d[0], d[1], d[2], d[3], " ", cmpMemIns(d[0], b[at], 4) == 0
var raw = [1'u8, 2, 3, 4, 5, 6, 7, 8]
viaTemplate(Buf(data: cast[ptr UncheckedArray[uint8]](addr raw)), 2)

type D = distinct int
proc viaConv(p: ptr UncheckedArray[D]; q: ptr UncheckedArray[uint]) {.noinline.} =
  var d = [0, 0, 0]
  copyMemIns(d[0], int(p[0]), sizeof(d))
  echo d[0], d[1], d[2]
  copyMemIns(d[0], cast[int](q[1]), 2 * sizeof(int))
  echo d[0], d[1], d[2]
var dd = [D(1), D(2), D(3)]
var uu = [4'u, 5, 6]
viaConv(cast[ptr UncheckedArray[D]](addr dd), cast[ptr UncheckedArray[uint]](addr uu))

# any other source is a value, and a conversion that changes the bytes makes one
proc values(a: int; b: bool; u: uint8; f: float; w: int32) {.noinline.} =
  var d = 0
  copyMemIns(d, a + 1, sizeof(int))
  var c = false
  copyMemIns(c, not b, 1)
  echo d, " ", c, " ", cmpMemIns(d, 41, sizeof(int)) == 0
  copyMemIns(c, bool(u), 1)
  echo cast[uint8](c), " ", cmpMemIns(c, bool(u), 1) == 0
  copyMemIns(c, cast[bool](u), 1)
  echo cast[uint8](c)
  var bits = 0'u64
  copyMemIns(bits, cast[uint64](f), 8)
  copyMemIns(d, int(w), sizeof(int))
  echo bits == cast[uint64](f), " ", d
values(40, false, 2, 1.5, -3)

# two parts of one array, and the order of evaluation
proc note(s: string; x: int): int {.noinline.} =
  echo s
  result = x

proc sameArray() {.noinline.} =
  var a = [1, 2, 3, 4]
  copyMemIns(a[note("dest", 2)], a[note("src", 0)], note("size", 2 * sizeof(int)))
  echo a[0], a[1], a[2], a[3]
sameArray()

# reading a variable with a count leaves what is known about it alone
proc facts(q: nil ptr int; b: ptr int): int {.noinline.} =
  result = 0
  var r = q
  if r != nil:
    var k = r
    copyMemIns(k, r, sizeof(r))
    b[] = 4
    result = r[]
    if k != nil: result += k[]
var other = 0
echo facts(addr x, addr other)

# an object that lives in registers, zeroed
proc zeroSink(p: sink P): int {.noinline.} =
  zeroMemIns(p)
  result = p.a * 100 + p.b
echo zeroSink(P(a: 1, b: 2))
