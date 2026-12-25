# A `static` parameter whose type mentions an earlier parameter
# (planetis-m/nimony-bugs-llms#1247).
import std/syncio
import deps/mstaticdependent

type
  Color = enum red, green
  Num = concept
    proc `+`(a, b: Self): Self

proc scalar[T; N: static[T]](): T = N
proc fromTuple[T; N: static[(T, T)]](): T = N[0]
proc fromArray[T; N: static[array[2, T]]](): T = N[0]
proc fromOpenArray[T; N: static[openArray[T]]](): T = N[1]
proc byColor[T; N: static[array[Color, T]]](): T = N[green]

const
  seven = 7
  small = 5'u8
  pair = (1, 2)
  two = [3, 4]
  colors: array[Color, int] = [8, 9]

echo scalar[int, seven](), " ", scalar[int, 3 + 4](), " ", scalar[uint8, small](), " ", scalar[uint8, 9]()
echo scalar[float, 2.5](), " ", scalar[string, "s"](), " ", scalar[char, 'c'](), " ", scalar[bool, true](), " ", scalar[Color, green]()
echo fromTuple[int, pair](), " ", fromTuple[string, ("a", "b")](), " ", fromArray[int, two](), " ", byColor[int, colors]()
echo fromOpenArray[int, [4, 5]](), " ", fromOpenArray[string, ["x", "y"]]()

# --- the element type is an instance, also inside a tuple or an array ---
type
  Box[T] = object
    v: T
  Shape[N: static int] = object
    d: array[N, int]
proc unbox[T; B: static[Box[T]]](): T = B.v
proc unboxFirst[T; B: static[(Box[T], T)]](): T = B[0].v
proc lastShape[N: static int; S: static[array[2, Shape[N]]]](): int = S[1].d[0]
const
  box = Box[int](v: 5)
  boxes = (Box[int](v: 6), 1)
  shapes = [Shape[2](d: [1, 2]), Shape[2](d: [3, 4])]
echo unbox[int, box](), " ", unboxFirst[int, boxes](), " ", lastShape[2, shapes]()

# --- two dependent parameters, generic calling generic, inferred arguments ---
proc both[T: Num; A: static[T]; B: static[(T, T)]](): T = A + B[1]
proc addTo[T: Num; N: static[T]](x: T): T = x + N
proc outer[U; K: static[(U, U)]](): U = fromTuple[U, K]()
proc literalInGeneric[U](): U = scalar[U, 7]()
proc countdown[T; N: static[T]](d: int): T =
  if d == 0: result = N
  else: result = countdown[T, N](d - 1)
echo both[int, 1, (2, 3)](), " ", addTo[int, 7](1), " ", outer[int, pair]()
echo literalInGeneric[int](), " ", literalInGeneric[int8](), " ", countdown[int, 7](3)

# --- types ---
var t: Tagged[int, 7] = sevens()
echo tag(t), " ", tag[int, 7](t), " ", tag(Tagged[int8, 7](x: 1)), " ", Tagged[int, 7] is Tagged[int, 8]

# --- the fields decide what `_` is, not the type of the value ---
var open = Tagged[_, 7](x: 1'i8)
echo open is Tagged[int8, 7], " ", open is Tagged[int, 7]
