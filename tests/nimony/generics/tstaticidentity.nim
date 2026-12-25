import std/[syncio, vectors, math]
import deps/mstaticidentity

# A `static` argument is identified by its value, not by how the value is
# written: a literal, a `const`, an operation on them.

# --- a named `const` is its value ---
const Size = 16
var b = default(Buf[Size])
fill(b, 7'u8)
echo b.data[15]
var c: Buf[LibSize] = mk()
fill(c, 9'u8)
echo c.data[15]
echo Buf[Size] is Buf[16], " ", Buf[Size] is Buf[17]

type Arr[A: static[array[2, int]]] = object
proc pair(a: Arr[[1, 2]]) = echo "pair"
const
  one = 1
  both = [1, 2]
pair Arr[both]()
pair Arr[[one, one + 1]]()

# --- arithmetic on a named `const` folds ---
const Four = 4
var d = default(Buf[Four + 1])
echo d.data.len
type Two[N: static int] = object
  x: Buf[N + Four]
  y: Buf[Four * 2 - 1]
proc size[N: static int](b: Buf[N]): int = N
var t: Two[2]
echo size(t.x), " ", size(t.y)

# --- literals for range and distinct element types ---
type Digit = range[0..9]
proc digit[N: static[Digit]](): int = int(N)
proc natural[N: static[Natural]](): int = int(N)
proc meters[N: static[Meters]](): int = int(N)
echo digit[4](), " ", digit[Digit(5)](), " ", natural[6](), " ", meters[Meters(7)]()
const m = Meters(4)
four Path[Meters(4)]()
four Path[m]()
four Path[Meters(Four)]()

type Name = distinct string
proc name[N: static[Name]](): string = string(N)
echo name[Name("ab")]()

# an instance whose body passes the value on to another generic type
type
  Inner[M: static[Meters]; D: static[Digit]] = object
  Outer[M: static[Meters]; D: static[Digit]] = object
    i: Inner[M, D]
proc total[M: static[Meters]; D: static[Digit]](i: Inner[M, D]): int = int(M) + int(D)
echo total(Outer[Meters(30), 4]().i)

# --- a `const` of another integer type is taken by its value ---
type Ring[Cap: static[uint32]] = object
proc cap[Cap: static[uint32]](r: Ring[Cap]): uint32 = Cap
echo cap(default(Ring[Size]))
const
  csize: csize_t = 16
  small = 16'u8
fill(b, 3)
var e: Buf[csize] = b
var f: Buf[small] = e
echo f.data[15]
proc scale[F: static[float]](): float = F
echo scale[one]()

# --- a value inferred from an array's index type ---
type Color = enum red, green, blue
proc count[N: static int; T](a: array[N, T]): int = N
var
  byColor: array[Color, int]
  byRange: array[3..7, int]
  byBool: array[bool, int]
echo count(byColor), " ", count(byRange), " ", count(byBool)

# --- `N: static int` feeds a slot of another integer type ---
type
  U8[M: static[uint8]] = object
    x: int
  I32[M: static[int32]] = object
    x: int
  I64[M: static[int64]] = object
    x: int
  Nat[M: static[Natural]] = object
    x: int
  Dig[M: static[range[0..9]]] = object
    x: int
  Holder[N: static int] = object
    u: U8[N]
    n: Nat[N]
proc mkU8[N: static int](): U8[N] = U8[N](x: N)
proc mkI32[N: static int](): I32[N] = I32[N](x: N)
proc mkI64[N: static int](): I64[N] = I64[N](x: N)
proc mkNat[N: static int](): Nat[N] = Nat[N](x: N)
proc mkDig[N: static int](): Dig[N] = Dig[N](x: N)
proc five(a: U8[5]) = echo "u8 ", a.x
proc five(a: I32[5]) = echo "i32 ", a.x
proc five(a: I64[5]) = echo "i64 ", a.x
proc five(a: Nat[5]) = echo "nat ", a.x
proc five(a: Dig[5]) = echo "dig ", a.x
five mkU8[5]()
five mkI32[5]()
five mkI64[5]()
five mkNat[5]()
five mkDig[5]()
var h: Holder[5]
five h.u
five h.n

# --- an aggregate that mentions a value parameter matches a concrete one ---
type
  Point = object
    a, b: int
  Ints[X: static[array[2, int]]] = object
  Chars[X: static[array[2, char]]] = object
  Bytes[X: static[array[2, uint8]]] = object
  At[X: static[Point]] = object
  Fields[X: static[array[1, tuple[a: int, b: char]]]] = object
  HasInts[N: static int] = object
    g: Ints[[N, 1]]
const
  ch = 'x'
  fiveOne = [5, 1]
proc head[N: static int](g: Ints[[N, 1]]): int = N
proc viaBody[N: static int](g: Ints[[N, 1]]): int = head[N](g)
proc head[N: static char](g: Chars[[N, ch]]): char = N
proc head[N: static[uint8]](g: Bytes[[N, 1'u8]]): int = int(N)
proc head[N: static int](g: At[Point(a: N, b: 1)]): int = N
proc head[N: static int](g: Fields[[(a: N, b: 'x')]]): int = N
proc second[N: static int](g: Ints[[N, one + 1]]): int = N
proc negative[N: static int](g: Ints[[N, -1]]): int = N
var ints: HasInts[5]
echo head(Ints[[5, 1]]()), " ", head[5](ints.g), " ", viaBody[5](Ints[[5, 1]]())
echo head(At[Point(a: 5, b: 1)]()), " ", head[5](At[Point(a: 5, b: 1)]()), " ", head(Fields[[(a: 5, b: 'x')]]())
echo head(Ints[fiveOne]()), " ", second(Ints[[5, 2]]()), " ", negative(Ints[[5, -1]]())
echo head(Chars[['a', ch]]()), " ", head(Chars[['b', 'x']]()), " ", head(Bytes[[5'u8, 1'u8]]())

# --- a tuple literal is a value argument, a tuple of types stays a type ---
type
  Pair[N: static[(int, int)]] = object
  Named[N: static[tuple[a, b: int]]] = object
const onetwo = (1, 2)
var
  lit: Pair[(1, 2)]
  viaConst: Pair[onetwo] = lit
  viaExpr: Pair[(one, one + 1)] = lit
proc fst[N: static[(int, int)]](): int = N[0]
proc snd[N: static int](p: Pair[(1, N)]): int = N
proc sumOf[N: static[tuple[a, b: int]]](p: Named[N]): int = N.a + N.b
proc firstOf[N: static int](p: Named[(a: N, b: 4)]): int = N
proc nested[N: static[((int, bool), char)]](): char =
  (if N[0][1]: N[1] else: '-')
proc typeAndValue[T; N: static[(int, int)]](x: T): (T, int) = (x, N[1])
echo fst[(1, 2)](), " ", snd(viaConst), " ", snd(viaExpr), " ", sumOf(Named[(a: 3, b: 4)]()), " ", firstOf(Named[(a: 3, b: 4)]())
echo nested[((1, true), 'c')](), " ", typeAndValue[(int, string), (1, 2)]((5, "x"))[0][1]
var named: seq[(a: int, b: seq[int])] = @[(a: 1, b: @[2])]
echo named[0].b[0]
# the fields are checked twice; symbols they declare must survive that
template viaBlock(x: int): int =
  block:
    let y = x + 1
    y
proc ignored[T](): int = 3
echo ignored[(viaBlock(1), 2)](), " ", ignored[(1, proc (x: int): int = x + 1)]()

# --- a value for a type parameter without `static` has one spelling, too ---
type
  Tag[N, T] = object
    x: T
  Shade = enum light, dark
  Sized[N: static[int8]] = object
const
  dim = 3
  dimI8: int8 = 3
  dimDigit: Digit = 3
var g1: Grid[dim, int] = grid()
let g2: Grid[2 + 1, int] = g1
echo last(g1), " ", last(g2), " ", Grid[Dim, int] is Grid[3, int], " ", Grid[4, int] is Grid[3, int]
proc localDim(): int =
  const here = 3
  last(Grid[here, int](d: [4, 5, 6]))
echo localDim()
const vdim = 3
var va = default(Vec[vdim, float32])
var vb = default(Vec[3, float32])
va[0] = 1.5'f32
vb[0] = 2.0'f32
let vc = va + vb
echo vc.len, " ", vc[0]

const
  shade = dark
  letter = 'x'
  yes = true
  half = 0.5
  word = "ab"
  point = (1, 2)
echo Tag[shade, int] is Tag[dark, int], " ", Tag[letter, int] is Tag['x', int], " ",
  Tag[yes, int] is Tag[true, int], " ", Tag[half + 1.0, int] is Tag[1.5, int], " ",
  Tag[word, int] is Tag["ab", int], " ", Tag[point, int] is Tag[(1, 2), int]
proc depth(t: Tag[3, Tag[3, int]]): string = "nested"
echo depth(Tag[dim, Tag[2 + 1, int]]())
proc pick(t: Tag[3, int]): string = "three"
proc pick(t: Tag[4, int]): string = "four"
echo pick(Tag[dim, int]()), " ", pick(Tag[dim + 1, int]())
proc size[N: static int; T](t: Tag[N, T]): int = N
proc viaSum[N: static int](): int = size(Tag[N + 1, int]())
echo size(Tag[dim, int]()), " ", viaSum[2]()
# a routine is no value to fold
proc answer(): int = 42
proc run[F, T](t: Tag[F, T]): int {.untyped.} = F()
echo run(Tag[answer, int]())

# the type of the value counts: `3'i8` and a range's `3` are not the int `3`
proc same[N, T](a, b: Tag[N, T]) = echo "same"
proc same[A, B](a: A; b: B) = echo "any"
same(Tag[dim, int](), Tag[3, int]())
same(Tag[dimI8, int](), Tag[3, int]())
same(Tag[3, int](), Tag[3'i8, int]())
same(Tag[dimI8, int](), Tag[3'i8, int]())
same(Tag[dimDigit, int](), Tag[3, int]())
proc onlyInt[N: static int; T](t: Tag[N, T]) = echo "int ", N
proc onlyInt[A](t: A) = echo "any"
onlyInt(Tag[dim, int]())
onlyInt(Tag[dimI8, int]())
proc afterArray[N, T](a: array[N, T]; t: Tag[N, T]) = echo "same"
proc afterArray[A, B](a: A; t: B) = echo "any"
afterArray([1, 2, 3], Tag[dimI8, int]())
proc beforeArray[N, T](t: Tag[N, T]; a: array[N, T]) = echo "same"
proc beforeArray[A, B](t: A; a: B) = echo "any"
beforeArray(Tag[dimI8, int](), [1, 2, 3])
beforeArray(Tag[3'u, int](), [1, 2, 3])
beforeArray(Tag[3, int](), [1, 2, 3])
# a `static` parameter of another integer type still takes the value
proc sized[N: static int](s: Sized[N]) = echo "sized ", N
sized(Sized[3]())
