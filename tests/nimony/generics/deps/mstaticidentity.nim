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
