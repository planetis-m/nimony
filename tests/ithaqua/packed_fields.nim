# A field after an unaligned field of a `{.packed.}` object, read at run time
# and from a constant; the same for a field inside a `case` branch.
import std/syncio

type Rec {.packed.} = object
  c: char
  i: int64
  d: char

type Variant {.packed.} = object
  z: char
  case big: bool
  of true:
    t: char
    y: int64
  of false:
    x: char

const table = [Rec(c: 'a', i: 1, d: 'b'), Rec(c: 'c', i: 2, d: 'd')]

proc id(r: Rec): Rec {.noinline.} = result = r

proc main() =
  let r = id(Rec(c: 'a', i: 5, d: 'q'))
  echo r.c, r.i, r.d
  var k = 0
  echo table[k].c, table[k].i, table[k].d
  let v = [Variant(z: 'z', big: true, t: 't', y: 5000000000),
           Variant(z: 'Z', big: false, x: 'x')]
  echo v[k].z, v[k].t, v[k].y, v[k + 1].z, v[k + 1].x, " ", sizeof(Variant)

main()
