import std/syncio

func addChk(x, y: int): int {.inline.} =
  {.keepOverflowFlag.}:
    result = x + y
    if overflowFlag(): result = -1

proc viaUserInline(big, k: int): int {.noinline.} =
  result = 0
  {.keepOverflowFlag.}:
    let a = big * k
    let b = addChk(1, k)
    if overflowFlag(): result = 1000
    result += a + b

echo viaUserInline(1, 2)
