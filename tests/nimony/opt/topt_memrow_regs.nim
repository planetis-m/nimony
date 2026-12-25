# The operands of `zeroMemIns`/`copyMemIns`/`cmpMemIns` are locations. Where the row works
# on their bytes in memory, a local or parameter must not live in a register: the native
# back end took its value for the address, or stopped at an object held in two registers.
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
