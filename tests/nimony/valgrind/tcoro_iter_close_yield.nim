# A `yield` reached while an iterator is being closed (in a `finally` that the
# closing return runs) does not suspend and hands nothing out: no loop takes
# the value, which is destroyed, and the result slot of an abandoned iterator
# value may point at the loop variable of a loop that is gone. The value's
# expression is still evaluated, the code after the `yield` runs on.
import std/syncio

proc made(tag: string): string =
  echo "  evaluated ", tag
  result = tag & " a long heap string, not inline"

iterator gen(): string {.closure, sideEffect.} =
  try:
    yield made("first")
    yield made("second")
  finally:
    echo "  finally"
    yield made("from finally")
    echo "  finally done"

iterator genP(): string {.passive, sideEffect.} =
  try:
    yield made("first")
    yield made("second")
  finally:
    echo "  finally"
    yield made("from finally")
    echo "  finally done"

proc loopOnce(v: iterator(): string {.closure.}) =
  for x in v():
    echo x.len
    break

proc main =
  echo "direct"
  for x in gen():
    echo x.len
    break
  echo "passive"
  for x in genP():
    echo x.len
    break
  echo "value closed after its loop is gone"
  block:
    let v = gen
    loopOnce(v)
    echo "  dropping"
  echo "run to the end"
  for x in gen():
    echo x.len
  echo "end"
main()
