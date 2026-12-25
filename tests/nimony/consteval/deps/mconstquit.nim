# Helper module of tcompilesquit.nim: a container whose `[]` ends the program
# after more of the const was serialized than a `File` buffers.
import std/syncio

type
  Quitting* = object
    n: int
    data: ptr UncheckedArray[int]

proc len*(q: Quitting): int = q.n
proc `[]`*(q: Quitting; i: int): int =
  if i == q.n - 1: quit 0
  result = i

proc mkQuitting*(): Quitting =
  Quitting(n: 3000, data: cast[ptr UncheckedArray[int]](alloc(sizeof(int))))
