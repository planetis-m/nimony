# `align` on an object field moves the field and widens the object, as in C.
import std/[assertions, syncio]
when defined(linux):
  import std/posix/io_uring

type
  W = object
    a: int8
    b {.align: 16.}: int8
  Below = object            # below the natural alignment: no effect
    a: int8
    b {.align: 2.}: int32
  Nest = object
    x: int8
    w: W
    y: int8
  Arr = object
    x: int8
    ws: array[3, W]
  Base {.inheritable.} = object
    p: int8
    q {.align: 32.}: int8
  Derived = object of Base
    r: int8
    s {.align: 64.}: int32
  U {.union.} = object
    a: int8
    b {.align: 32.}: int16
  HasU = object
    x: int8
    u: U
    y: int8
  Packed {.packed.} = object
    a: int8
    b: int64
    c {.align: 16.}: int32
    d: int8
  PackedU {.union, packed.} = object
    a: array[5, int8]
    b {.align: 4.}: int16
  PackedNest {.packed.} = object   # `packed` ignores the alignment of `W`
    a: int8
    w: W
  Kind = enum k0, k1
  Variant = object
    h: int8
    case k: Kind
    of k0:
      i {.align: 32.}: int8
    of k1:
      m: int8
      n {.align: 16.}: int8
    t: int8
  G[T] = object
    a: int8
    b {.align: 64.}: T
  F = object
    a: int8
    n {.align: 16.}: float32
    arr {.align: 32.}: array[5, int8]

const
  cw = W(a: 11, b: 12)
  cd = [W(a: 1, b: 2), W(a: 3, b: 4)]
let gn = Nest(x: 1, w: W(a: 2, b: 3), y: 4)

proc dist(a, b: pointer): uint = cast[uint](a) - cast[uint](b)
proc byval(w: W; z: int): int {.noinline.} = int(w.a) * 1000 + int(w.b) * 10 + z
proc make(a: int8): Nest {.noinline.} = Nest(x: a, w: W(a: a+1, b: a+2), y: a+3)

proc main() =
  var w = W(a: 1, b: 2)
  var s = Below(a: 1, b: 2)
  var n = make(5)
  var ar = Arr(x: 1, ws: [w, W(a: 3, b: 4), W(a: 5, b: 6)])
  var d = Derived(p: 1, q: 2, r: 3, s: 4)
  var hu = HasU(x: 1, u: U(b: 7), y: 3)
  var pk = Packed(a: 1, b: 2, c: 3, d: 4)
  var pn = PackedNest(a: 1, w: w)
  var v0 = Variant(h: 1, k: k0, i: 5, t: 6)
  var v1 = Variant(h: 1, k: k1, m: 7, n: 8, t: 9)
  var g = G[int32](a: 1, b: 2)
  var f = F(a: 1, n: 2.5'f32, arr: [1'i8, 2, 3, 4, 5])
  echo "W ", sizeof(W), " ", dist(addr w.b, addr w)
  echo "Below ", sizeof(Below), " ", dist(addr s.b, addr s)
  echo "Nest ", sizeof(Nest), " ", dist(addr n.w, addr n), " ", dist(addr n.y, addr n)
  echo "Arr ", sizeof(Arr), " ", dist(addr ar.ws, addr ar), " ", dist(addr ar.ws[1].b, addr ar)
  echo "Derived ", sizeof(Base), " ", sizeof(Derived), " ", dist(addr d.q, addr d), " ",
    dist(addr d.r, addr d), " ", dist(addr d.s, addr d)
  echo "HasU ", sizeof(U), " ", sizeof(HasU), " ", dist(addr hu.u, addr hu), " ",
    dist(addr hu.y, addr hu)
  echo "Packed ", sizeof(Packed), " ", dist(addr pk.b, addr pk), " ",
    dist(addr pk.c, addr pk), " ", dist(addr pk.d, addr pk)
  echo "PackedU ", sizeof(PackedU)
  echo "PackedNest ", sizeof(PackedNest), " ", dist(addr pn.w, addr pn)
  echo "Variant ", sizeof(Variant), " ", dist(addr v0.i, addr v0), " ",
    dist(addr v1.m, addr v1), " ", dist(addr v1.n, addr v1), " ", dist(addr v0.t, addr v0)
  echo "G ", sizeof(G[int32]), " ", dist(addr g.b, addr g), " ", sizeof(G[int8])
  echo "F ", sizeof(F), " ", dist(addr f.n, addr f), " ", dist(addr f.arr, addr f)
  # the values are where the readers look
  echo cw.b, " ", cd[1].b, " ", gn.w.b, gn.y, " ", n.w.b, n.y, " ", ar.ws[2].b, " ", d.q, d.s
  echo hu.u.b, hu.y, " ", pk.b, pk.c, pk.d, " ", v0.i, v0.t, v1.n, v1.t, " ", f.n, " ", f.arr[4]
  echo byval(w, 5), " ", byval(cd[1], 7)
  let sq = @[w, cw]
  echo sq[1].b, " ", dist(addr sq[1], addr sq[0])
main()

when defined(linux):
  # the kernel's struct: `__aligned_u64` is 8-aligned
  assert sizeof(RsrcRegister) == 32
