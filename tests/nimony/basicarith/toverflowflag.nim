
import std / [syncio]

proc main(a, b: int) =
  {.keepOverflowFlag.}:
    let x {.used.} = a + b
    echo overflowFlag()

proc main32(a, b: int32) =
  {.keepOverflowFlag.}:
    let x {.used.} = a + b
    echo overflowFlag()

main(1, high(int))
main32(1'i32, high(int32))

# Float arithmetic in the block is ordinary arithmetic.
proc mainFloat(a, b: float) =
  {.keepOverflowFlag.}:
    echo a + b - a * b

mainFloat(3.0, 2.0)
