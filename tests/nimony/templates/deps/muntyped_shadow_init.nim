import std/syncio

proc step(a: int): int = a + 1

proc shadowGeneric*[T](q: T) {.untyped.} =
  block:
    let step = step(3)
    echo step
