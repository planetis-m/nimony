# A field of a `{.packed.}` object sits at the running byte sum, so a field
# after an unaligned one must not be read from its natural offset.
import std/syncio

type
  Rec {.packed.} = object
    c: char
    i: int64
    d: char
  Base {.packed, inheritable.} = object
    a: char
    n: int32
  Derived {.packed.} = object of Base
    b: char
    f: float64
    e: char
  Variant {.packed.} = object
    z: char
    case big: bool
    of true:
      t: char
      y: int64
    of false:
      x: char
  Natural = object
    c: char
    i: int64
    d: char

const table = [Rec(c: 'a', i: 1, d: 'b'), Rec(c: 'c', i: 2, d: 'd')]

proc id(r: Rec): Rec {.noinline.} = result = r
proc change(r: var Rec) {.noinline.} =
  r.i = -7
  r.d = 'w'

proc main() =
  var r = id(Rec(c: 'a', i: 5, d: 'q'))
  echo r.c, r.i, r.d
  change r
  echo r.c, r.i, r.d
  var k = 0
  echo table[k].c, table[k].i, table[k].d
  let d = Derived(a: 'a', n: 3, b: 'b', f: 2.5, e: 'e')
  echo d.a, d.n, d.b, d.f, d.e
  let v = [Variant(z: 'z', big: true, t: 't', y: 5000000000),
           Variant(z: 'Z', big: false, x: 'x')]
  echo v[0].z, v[0].t, v[0].y, v[1].z, v[1].x
  let n = Natural(c: 'a', i: 5, d: 'q')
  echo n.c, n.i, n.d, " ", sizeof(Rec), " ", sizeof(Natural)
  const size = sizeof(Variant)
  echo sizeof(Variant), " ", size, " ", cast[uint](addr v[0].y) - cast[uint](addr v[0])

main()
