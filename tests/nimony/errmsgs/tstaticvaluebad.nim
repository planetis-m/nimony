# The value of a `static` argument has to belong to the element type, whether
# it is a literal, a `const` or arrives through a generic body, and only
# built-in operations fold.
type
  Digit = range[0..9]
  Meters = distinct int
  Feet = distinct int
  Color = enum red, green
  Fruit = enum apple, pear
  D[N: static[Digit]] = object
  U[N: static[uint8]] = object
  M[N: static[Meters]] = object
  C[N: static[Color]] = object
  B[N: static int] = object
  Outer[N: static int] = object
    u: U[N]

const
  big = 42
  wide = 256'u32
  feet = Feet(4)
  fruit = pear

func sq(x: int): int = x * x

var a1 {.used.}: D[10]
var a2 {.used.}: D[big]
var b1 {.used.}: U[300]
var b2 {.used.}: U[wide]
var b3 {.used.}: Outer[300]
var c1 {.used.}: M[4]
var c2 {.used.}: M[feet]
var d1 {.used.}: C[pear]
var d2 {.used.}: C[fruit]
var e1 {.used.}: B[sq(3)]

type A[X: static[array[2, int]]] = object
proc one[N: static int](a: A[[N, 1]]) = discard
one(A[[5, 2]]())

type P[N: static[(int, int)]] = object
var
  mixed: P[(int, 1)]
  types: P[(int, int)]
  long: P[(1, 2, 3)]
  unknown: P[(1, nosuch)]

type Q[X: static[tuple[a, b: int]]] = object
proc swapped[N: static int](q: Q[(b: N, a: 1)]) = discard
swapped(Q[(a: 5, b: 1)]())

# an element type that mentions an earlier parameter
proc dependent[T; N: static[T]](): T = N
proc dependentPair[T; N: static[(T, T)]](): T = N[0]
const names = ("a", "b")
discard dependent[int, "s"]()
discard dependent[uint8, 300]()
discard dependentPair[int, names]()
proc inGeneric[U](): U = dependent[U, 7]()
discard inGeneric[string]()

# a value for a type parameter without `static` keeps its type
type Tag[N, T] = object
  x: T
const
  dim = 3
  dimI8: int8 = 3
proc three(t: Tag[3, int]) = discard
proc both[N, T](a, b: Tag[N, T]) = discard
proc onlyInt[N: static int; T](t: Tag[N, T]) = discard
three(Tag[dim + 1, int]())
both(Tag[dimI8, int](), Tag[dim, int]())
onlyInt(Tag[dimI8, int]())
