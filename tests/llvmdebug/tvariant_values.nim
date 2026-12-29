# A copy of a variant or a union keeps every byte of the member in use, and the
# constants of a variant have the layout of its type.
import std/syncio

type
  Choice = object
    case active: bool
    of true:
      value: int64
    of false:
      tag: uint8
      extra: int64
  Padded = object
    first: uint8
    middle: int64
    last: uint8
  Tail = object
    case active: bool
    of true: padded: Padded
    of false: a, b: int64
    after: int64
  Nested = object
    case a: bool
    of true:
      case b: bool
      of true: x, y: int
      of false: z: char
    of false: w: float
  Overlay {.union.} = object
    padded: Padded
    bytes: array[24, char]

proc makeChoice(x: int64): Choice {.noinline.} = Choice(active: true, value: x)
proc makeNested(i: int): Nested {.noinline.} = Nested(a: true, b: true, x: i, y: i + 1)
proc makeOverlay(): Overlay {.noinline.} =
  result = default(Overlay)
  for i in 0 ..< 24: result.bytes[i] = char(ord('a') + i)

const
  one = Tail(active: false, a: 1, b: 2, after: 3)
  many = [Choice(active: true, value: 5), Choice(active: false, tag: 7, extra: 8)]
let inner = Nested(a: true, b: false, z: 'z')

let choice = makeChoice(258)
echo choice.value
echo sizeof(Padded), " ", sizeof(Tail)
let nested = makeNested(1)
echo nested.x, " ", nested.y, " ", inner.z
let overlay = makeOverlay()
for c in overlay.bytes: stdout.write c
echo ""
echo one.a, one.b, one.after, " ", many[0].value, many[1].tag, many[1].extra
