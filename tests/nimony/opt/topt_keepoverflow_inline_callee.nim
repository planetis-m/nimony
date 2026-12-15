import std/[syncio, cmdline]

# A spliced callee's `keepovf` must not replace the caller's `overflowFlag()`
# verdict, and a spliced flag-reading callee must not get another `keepovf`
# between its own `keepovf` and its read. Expected (see .output): 1000, 1005, -1.

func addChk(x, y: int): int {.inline.} =
  {.keepOverflowFlag.}:
    result = x + y
    if overflowFlag(): result = -1

# `newSeq`'s size computation (`memSizeInBytes`) is a `keepOverflowFlag` block.
proc viaNewSeq(big, k: int): int {.noinline.} =
  result = 0
  {.keepOverflowFlag.}:
    let a = big * k            # overflows
    var s = newSeq[int](k)
    if overflowFlag(): result = 1000
    s[0] = a
    result += s[0]

proc viaUserInline(big, k: int): int {.noinline.} =
  result = 0
  {.keepOverflowFlag.}:
    let a = big * k
    let b = addChk(1, k)
    if overflowFlag(): result = 1000
    result += a + b

func twice(x: int): int {.inline.} =
  {.keepOverflowFlag.}:
    result = x * 2
    if overflowFlag(): result = -7

func addNested(x, y: int): int {.inline.} =
  {.keepOverflowFlag.}:
    result = x + y
    result += twice(y)
    if overflowFlag(): result = -1

proc viaNested(big, k: int): int {.noinline.} = addNested(big, k)

let big = 0x4000_0000_0000_0000 + paramCount()
let k = 4 + paramCount()
echo viaNewSeq(big, k)
echo viaUserInline(big, k)
echo viaNested(0x7fff_ffff_ffff_fff0 + paramCount(), 100 + paramCount())
