# A constant of a `{.union.}` type is laid out with the type of the member it
# names, not with that of the first one, and fills the whole union.
import std / [syncio, assertions]

type
  Pair = object
    a: int8
    b: int32
  U {.union.} = object
    x: int32
    y: int64
    f: float32
    c: char
    s: cstring
    p: Pair
    t: array[3, uint8]
    w: array[20, uint8]
  Packed {.union, packed.} = object
    q: int64
    t: array[9, uint8]
  Holder = object
    a: char
    u: U
    b: int16
    p: Packed
    z: char

# The value has the named member's own bits.
const scalars = [U(x: 1), U(y: 5000000000), U(f: 1.5'f32), U(c: 'c'), U(s: cstring"str")]
const aggregates = [U(p: Pair(a: 3, b: -2)), U(t: [1'u8, 2, 3]),
                    U(w: [1'u8, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20])]
let global = U(y: 5000000001)

# A member smaller than the union: what lies behind it keeps its place.
const holders = [Holder(a: 'a', u: U(c: 'B'), b: -1, p: Packed(t: [1'u8, 2, 3, 4, 5, 6, 7, 8, 9]), z: 'z'),
                 Holder(a: 'b', u: U(t: [4'u8, 5, 6]), b: 7, p: Packed(q: 8), z: 'y')]

proc main(i: int) =
  const local = [U(y: 5000000002)]
  echo scalars[i].x, " ", scalars[i + 1].y, " ", scalars[i + 2].f, " ",
       scalars[i + 3].c, " ", scalars[i + 4].s
  echo aggregates[i].p.a, aggregates[i].p.b, " ", aggregates[i + 1].t[2], " ",
       aggregates[i + 2].w[19]
  echo global.y, " ", local[i].y
  for h in holders:
    echo h.a, h.b, h.z
  echo holders[i].u.c, holders[i].p.t[8], " ", holders[i + 1].u.t[2], holders[i + 1].p.q
  assert aggregates[i + 1].w[3] == 0'u8 and aggregates[i + 1].w[19] == 0'u8
main(0)
