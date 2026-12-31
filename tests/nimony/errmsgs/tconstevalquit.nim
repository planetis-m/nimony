# A `const` whose evaluation ends the program has no result, whatever the exit
# code: an error at the expression, neither a crash nor a failure to read the
# evaluator's output.
import std/syncio

type Dist = distinct int

proc failing(): int =
  if true: quit 1
  result = 3

proc succeeding(): int =
  if true: quit 0
  result = 3

proc blankLine(): int =
  echo ""
  if true: quit 1
  result = 3

proc dist(): Dist =
  if true: quit 0
  result = Dist(3)

const
  a = failing()
  b = succeeding()
  c = blankLine()
  d = dist()
echo a, b, c, int(d)
