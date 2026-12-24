import std/syncio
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
