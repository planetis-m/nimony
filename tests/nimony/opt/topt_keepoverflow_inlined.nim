import std/syncio

# A `{.keepOverflowFlag.}` block reads the enclosing PROC's overflow flag. The
# flag is not sticky -- each checked operation sets it to its own verdict -- so
# a body that reads it can be spliced into its caller: an earlier inlined
# overflow, or the previous loop iteration's, must not leak into the next
# `overflowFlag()` read. Both callees are tiny and `.inline`, so they are
# spliced.

func mulChecked(x, y: int): int {.inline.} =
  {.keepOverflowFlag.}:
    result = x * y
    if overflowFlag(): result = -1

func addChecked(x, y: int): int {.inline.} =
  {.keepOverflowFlag.}:
    result = x + y
    if overflowFlag(): result = -1

proc main =
  var big = 0x4000_0000_0000_0000
  var four = 4
  # 2^62 * 4 overflows: the flag is set inside `mulChecked`'s own frame.
  echo mulChecked(big, four)
  # Must not see the previous call's overflow.
  echo addChecked(1, 2)
  # An overflow in one iteration must not taint the following ones.
  var acc = 0
  for i in 0 ..< 4:
    var x = i
    if i == 1: x = big
    let r = mulChecked(x, four)
    if r == -1:
      acc = acc + 100
    else:
      acc = acc + r
  echo acc
  # `newSeq`'s size computation is a `keepOverflowFlag` block too; after the
  # overflows above it must still see a clean flag.
  var s = newSeq[int](2)
  s[1] = 7
  echo s.len, " ", s[1]

# A call before the operation is fine: the read sees the operation's verdict.
proc callThenOp(big, k: int): int =
  {.keepOverflowFlag.}:
    let b = addChecked(1, k)
    let a {.used.} = big * k
    result = b
    if overflowFlag(): result = 1000

echo callThenOp(0x4000_0000_0000_0000, 4)

# The arm that calls leaves, or both arms operate after their calls: every
# path to the read ends in an operation. After a loop that calls, an operation
# comes before the read.
proc pathsEndInOp(big, k: int; c: bool): int =
  {.keepOverflowFlag.}:
    var a = big * k
    if c:
      return addChecked(a, 1)
    if k > 2:
      a = addChecked(a, 1) * k
    else:
      a = addChecked(1, 1) + k
    result = 0
    if overflowFlag(): result += 1000
    var i = 0
    while i < 2:
      a = addChecked(i, 1) * k
      inc i
    let b {.used.} = a * k
    if overflowFlag(): result += 1

echo pathsEndInOp(0x4000_0000_0000_0000, 4, false)

# The operation is an `inc`, `+=` or `succ` (each a signed `+`): it comes
# after the call.
proc incAfterCall(big, k: int): int =
  result = 0
  {.keepOverflowFlag.}:
    var a = 1
    let b = addChecked(big, big)
    inc a
    if overflowFlag(): result += 1000
    let c = addChecked(big, big)
    a += k
    if overflowFlag(): result += 100
    let d = addChecked(big, big)
    a = succ(a)
    if overflowFlag(): result += 10
    result += a + b + c + d

echo incAfterCall(0x4000_0000_0000_0000, 4)

# The body calls, but an operation follows before the back-edge: the head and
# the loop's exit see that operation, not the call.
proc loopCallThenOp(big, k: int): int =
  result = 0
  {.keepOverflowFlag.}:
    var a = big * k
    var i = 0
    while i < 2:
      if overflowFlag(): result += 1000
      a = addChecked(a, 1) * k
      inc i
    if overflowFlag(): result += 1
    result += a

echo loopCallThenOp(0x4000_0000_0000_0000, 4)

# A copy the backend turns into a move runs no hook.
proc viaMove(big: int): int =
  result = 0
  var s = @[1, 2]
  {.keepOverflowFlag.}:
    let a = big * 2
    var t = s
    if overflowFlag(): result = 1000
    t[0] = a
    result += t[0]

proc viaSinkParam(big: int; s: sink seq[int]): int =
  result = 0
  {.keepOverflowFlag.}:
    let a = big * 2
    var t = s
    if overflowFlag(): result = 1000
    t[0] = a
    result += t[0]

echo viaMove(1), " ", viaSinkParam(1, @[3])

main()
