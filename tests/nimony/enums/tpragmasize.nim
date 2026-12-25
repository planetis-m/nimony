# the `size` pragma of a module-level type takes any constant expression that
# uses only what is declared before the type
import std/syncio
import deps/mpragmasize

const one = 1
type A {.size: one.} = enum a0, a1
echo sizeof(A)

func half(x: int): int = x div 2
type
  Pair = object
    x, y: int16
  B {.size: one * 2.} = enum b0, b1
  C {.size: sizeof(Pair).} = enum c0, c1
  D {.size: half(16).} = enum d0, d1
echo sizeof(B), " ", sizeof(C), " ", sizeof(D)

# an own constant shadows the imported one
const shadowedSize = 4
type E {.size: shadowedSize.} = enum e0, e1
echo sizeof(E)
