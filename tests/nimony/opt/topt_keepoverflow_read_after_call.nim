import std/syncio

# `overflowFlag()` read where a call may have run since the last signed
# operation, on some path: the callee, once spliced in, leaves the flag at its
# own verdict, so the read is rejected.

func addChk(x, y: int): int {.inline.} =
  {.keepOverflowFlag.}:
    result = x + y
    if overflowFlag(): result = -1

proc viaUserInline(big, k: int): int =
  result = 0
  {.keepOverflowFlag.}:
    let a = big * k
    let b = addChk(1, k)
    if overflowFlag(): result = 1000
    result += a + b

proc viaOneArm(big, k: int; c: bool): int =
  result = 0
  {.keepOverflowFlag.}:
    var a = big * k
    if c:
      a = addChk(a, 1)
    if overflowFlag(): result = 1000
    result += a

proc viaBackEdge(big, k: int): int =
  result = 0
  {.keepOverflowFlag.}:
    var a = big * k
    var i = 0
    while i < k:
      if overflowFlag(): result = 1000
      a = a * k
      inc i
      result = addChk(a, i)

var r = 0
{.keepOverflowFlag.}:
  let a = 3 * r
  let b = addChk(1, r)
  if overflowFlag(): r = 1000
  r += a + b

echo viaUserInline(1, 2), viaOneArm(1, 2, true), viaBackEdge(1, 2), r
