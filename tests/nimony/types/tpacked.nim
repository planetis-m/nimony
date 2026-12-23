# `{.packed.}` is not decoration: it names the layout the OTHER side of an ABI
# already uses, so the numbers below are the kernel's and not ours to choose.
#
# `struct epoll_event` is 12 bytes on x86-64 — its 8-byte union sits at offset 4,
# deliberately unaligned, for compatibility with the original 32-bit layout — and
# `epoll_wait` fills an ARRAY of them. Laid out naturally it is 16, so entry 0
# reads its `data` from the wrong offset and entry 1 from the wrong address
# entirely. That failed as a HANG, not a crash: the fd read back matched nothing,
# so no completion was ever delivered.
#
# The native backend used to ignore the pragma outright (arkham never read it and
# nifasm had no tag for it), which no test noticed because the C backend gets the
# layout from C. Hence a test that states the offsets as constants.

import std / [syncio, assertions]

type
  Data {.pure, final, union.} = object
    p: pointer
    fd: int32
    u32: uint32
    u64: uint64

  Packed {.pure, final, packed.} = object
    a: uint32
    b: Data          # 8 bytes at offset 4 — the whole point
    c: uint8

  Natural2 {.pure, final.} = object   # the same fields WITHOUT the pragma
    a: uint32
    b: Data
    c: uint8

  PackedSmall {.pure, final, packed.} = object
    x: uint8
    y: uint64        # offset 1, not 8

var p = default(Packed)
var n = default(Natural2)
var s = default(PackedSmall)
let pb = cast[uint](addr p)
let nb = cast[uint](addr n)
let sb = cast[uint](addr s)

echo "packed:  size=", sizeof(Packed), " a=", cast[uint](addr p.a) - pb,
     " b=", cast[uint](addr p.b) - pb, " c=", cast[uint](addr p.c) - pb
echo "natural: size=", sizeof(Natural2), " a=", cast[uint](addr n.a) - nb,
     " b=", cast[uint](addr n.b) - nb, " c=", cast[uint](addr n.c) - nb
echo "small:   size=", sizeof(PackedSmall), " x=", cast[uint](addr s.x) - sb,
     " y=", cast[uint](addr s.y) - sb

# The stride of an ARRAY of a packed type is the packed size — this is the half
# that `sizeof` alone does not pin down, and the half epoll actually depends on.
var arr = default(array[3, Packed])
let ab = cast[uint](addr arr[0])
echo "array stride=", cast[uint](addr arr[1]) - ab,
     " third=", cast[uint](addr arr[2]) - ab

# And with a RUNTIME index, which is a different code path from the folded one.
var i = 1
var j = 2
echo "runtime stride=", cast[uint](addr arr[i]) - ab,
     " third=", cast[uint](addr arr[j]) - ab

assert sizeof(Packed) == 13, "a packed object is the sum of its fields"
assert sizeof(Natural2) == 24, "the same fields unpacked are not"
assert sizeof(PackedSmall) == 9
assert cast[uint](addr arr[1]) - ab == 13'u, "array stride must be the packed size"

# A `{.union, packed.}` type has no tail padding either.
type
  U9 {.union, packed.} = object
    y: array[9, char]
    x: int
  U5 {.union, packed.} = object
    b: array[5, uint8]
    a: int32
  Holder = object
    c: char
    u: U9
    d: char
echo "union:   size=", sizeof(U9), " ", sizeof(U5), " holder=", sizeof(Holder)

# A const array of them has the packed stride.
const cu = [U5(b: [1'u8, 2, 3, 4, 5]), U5(b: [6'u8, 7, 8, 9, 10])]
echo "const:   ", cu[i - 1].b[4], " ", cu[i].b[0], " ", cu[i].b[4]

# 5 bytes, but 8 without the pragma: an index scale x86-64 has.
type Packed5 {.packed.} = object
  a: int32
  b: uint8

proc strides() =
  var p5 = default(array[4, Packed5])
  var u5 = default(array[4, U5])
  var k = 2
  p5[k].b = 9
  u5[k].b[4] = 7
  echo "stride5: ", p5[2].b, " ", p5[k - 1].b, " ", u5[2].b[4], " ", u5[k - 1].b[4]
strides()

# A copy writes the packed size and leaves the neighbour alone.
type
  Guarded[T] {.packed.} = object
    v: T
    post: array[8, uint8]
proc put[T](d: var T; s: T) {.noinline.} = d = s
proc sum(a: openArray[uint8]): int =
  result = 0
  for x in a: result += int(x)
proc copies() =
  var g = default(Guarded[PackedSmall])
  for m in 0 ..< 8: g.post[m] = 7
  put g.v, PackedSmall(x: 1, y: 2)
  var h = default(Guarded[U9])
  for m in 0 ..< 8: h.post[m] = 7
  put h.v, U9(x: 3)
  echo "copy:    ", g.v.y, " ", sum(g.post), " ", h.v.x, " ", sum(h.post)
copies()

# 10 bytes, 24 without the pragma: passed and returned in registers.
type Packed10 {.packed.} = object
  c: char
  i: int
  d: char
proc same(p: Packed10): Packed10 {.noinline.} = p
proc params() =
  let q = same(Packed10(c: 'a', i: 5, d: 'q'))
  echo "param:   ", q.c, q.i, q.d
params()

# A constant whose base is packed.
type
  Base {.packed, inheritable.} = object
    c: char
    i: int
  Derived = object of Base
    j: int
const cd = Derived(c: 'a', i: 1, j: 2)
echo "base:    ", cd.c, cd.i, cd.j
