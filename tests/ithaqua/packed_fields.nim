# A field after an unaligned field of a `{.packed.}` object, read at run time
# and from a constant.
import std/syncio

type Rec {.packed.} = object
  c: char
  i: int64
  d: char

const table = [Rec(c: 'a', i: 1, d: 'b'), Rec(c: 'c', i: 2, d: 'd')]

proc id(r: Rec): Rec {.noinline.} = result = r

proc main() =
  let r = id(Rec(c: 'a', i: 5, d: 'q'))
  echo r.c, r.i, r.d
  var k = 0
  echo table[k].c, table[k].i, table[k].d

main()
