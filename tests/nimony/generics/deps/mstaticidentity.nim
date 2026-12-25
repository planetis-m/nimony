import std/syncio

type
  Buf*[N: static int] = object
    data*: array[N, byte]
  Meters* = distinct int
  Path*[M: static[Meters]] = object

const LibSize* = 8 * 2

proc fill*(b: var Buf[16]; x: byte) = b.data[15] = x
proc four*(p: Path[Meters(4)]) = echo "four"
proc mk*(): Buf[LibSize] = default(Buf[LibSize])

# a value for a type parameter without `static`
type Grid*[N, T] = object
  d*: array[N, T]
const Dim* = 3
proc grid*(): Grid[Dim, int] = Grid[Dim, int](d: [1, 2, 3])
proc last*(g: Grid[3, int]): int = g.d[2]
