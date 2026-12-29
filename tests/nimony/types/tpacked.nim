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

# A packed object with a `case` part: constants, locals and globals agree on
# where a branch field is.
type
  Var1 {.packed.} = object
    h: char
    case k: uint8
    of 0'u8:
      c: char
      x: int
    of 1'u8:
      y: int                       # a wide first field, at an odd offset
    of 2'u8:
      z: array[27, char]           # the widest, not a multiple of the alignment
    else: discard
    t: char
  HoldsVar {.packed.} = object
    v: Var1
    t: char
const cv = [Var1(h: 'h', k: 0'u8, c: 'c', x: 5, t: 't'),
            Var1(h: 'i', k: 1'u8, y: 6, t: 'u')]
let lv = Var1(h: 'h', k: 0'u8, c: 'c', x: 7, t: 'v')
var gv = HoldsVar(v: cv[0], t: 'g')
var ga = [cv[1], cv[0], cv[1]]
assert cast[uint](addr gv.t) - cast[uint](addr gv) == uint(sizeof(Var1))
assert cast[uint](addr ga[j]) - cast[uint](addr ga) == uint(2 * sizeof(Var1))
echo "variant: ", cv[i - 1].c, cv[i - 1].x, cv[i - 1].t, " ",
     cv[i].y, cv[i].t, " ", lv.x, lv.t
proc variants(k: int) =
  const local = Var1(h: 'h', k: 0'u8, c: 'c', x: 8, t: 'w')
  var a = [cv[k], Var1(h: 'h', k: 1'u8, y: k, t: 'x')]
  a[k - 1].t = 'z'
  echo "locals:  ", local.x, local.t, " ", a[k].y, a[k].t, " ", a[k - 1].y, a[k - 1].t
variants(1)

# A pointer in such a branch. Apple's linker refuses a pointer at an unaligned
# address in static data, so `pad` and the unpacked `Aligned` put `s` at a
# multiple of 8, wherever the constant itself is.
type
  VarPtr {.packed.} = object
    h: char
    pad: array[5, char]
    case k: bool
    of true:
      c: char
      x: int
      s: cstring
    of false: discard
  Aligned = object
    n: int
    v: VarPtr
const cp = [Aligned(n: 1, v: VarPtr(h: 'h', k: true, c: 'c', x: 5, s: cstring"str")),
            Aligned(n: 2, v: VarPtr(h: 'i', k: true, c: 'd', x: 6, s: cstring"two"))]
let lp = Aligned(n: 3, v: VarPtr(h: 'h', k: true, c: 'e', x: 7, s: cstring"let"))
proc pointers(k: int) =
  const local = [Aligned(n: 4, v: VarPtr(h: 'h', k: true, c: 'f', x: 8, s: cstring"loc"))]
  echo "cstring: ", cp[k - 1].v.c, cp[k - 1].v.x, cp[k - 1].v.s, " ", cp[k].v.x, cp[k].v.s, " ",
       lp.v.c, lp.v.x, lp.v.s, " ", local[k - 1].v.x, local[k - 1].v.s
pointers(1)

# `{.packed.}` covers the fields inside a branch, at any depth. The fields have
# fixed sizes, so the layout is the same on every target, and the compile-time
# size is the run-time one.
type
  Inner = object                   # not packed: keeps its own layout
    a: char
    n: int32
  Var2 {.packed.} = object
    h: char
    case k: uint8
    of 0'u8:
      c: char
      x: int64
    of 1'u8:
      d: char
      n: Inner
    of 2'u8:
      e: char
      case k2: bool
      of true:
        q: char
        z: int64
      of false: r: char
    else: discard
    t: int16
const sizeVar2 = sizeof(Var2)
proc offsets() =
  let a = Var2(h: 'h', k: 0'u8, c: 'c', x: 1, t: 2)
  let b = Var2(h: 'h', k: 1'u8, d: 'd', n: Inner(a: 'a', n: 3), t: 4)
  let c = Var2(h: 'h', k: 2'u8, e: 'e', k2: true, q: 'q', z: 5, t: 6)
  let pa = cast[uint](addr a)
  let pb = cast[uint](addr b)
  let pc = cast[uint](addr c)
  echo "branch:  size=", sizeof(Var2), " ", sizeVar2,
       " c=", cast[uint](addr a.c) - pa, " x=", cast[uint](addr a.x) - pa,
       " t=", cast[uint](addr a.t) - pa,
       " n=", cast[uint](addr b.n) - pb, " n.n=", cast[uint](addr b.n.n) - pb
  echo "nested:  k2=", cast[uint](addr c.k2) - pc, " q=", cast[uint](addr c.q) - pc,
       " z=", cast[uint](addr c.z) - pc, " ", a.x, a.t, b.n.n, b.t, c.q, c.z, c.t
offsets()
