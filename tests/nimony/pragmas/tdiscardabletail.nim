import std/syncio

# Regression: `{.discardable.}` was not honoured when the call is the TAIL
# expression of a void proc. `processBodyStatements` semchecks a body's last
# statement with `semExpr`, so `handleProcReturnType` fell through to
# `commonType` against `void` and reported
#   type mismatch: got: int but wanted: void
# without ever consulting the pragma. The same call followed by any other
# statement always compiled, because `semStmt` applies the discard rule — an
# asymmetry with no stated reason. A one-line registration proc
# (`proc registerFoo() = addHandler(foo)`) is exactly this shape.

proc f(x: int): int {.discardable.} =
  echo "f ", x
  result = x + 1

proc tailOnly() =
  f(1)                  # the tail of a void proc — the regression

proc tailAfterOther() =
  f(2)
  echo "after"          # never broke: not the tail

proc tailInIf(cond: bool) =
  if cond:
    f(3)                # still the proc's tail, nested in control flow

proc tailInWhile() =
  var i = 0
  while i < 1:
    f(4)
    i = i + 1

proc usesResult(): int =
  f(5)                  # a NON-void proc's tail must still become `result`

# A named result type (`string`, an object) is a symbol, which `classifyType`
# reports as `NoType`. Such a tail used to fall through to `commonType` and
# fail with "type mismatch: got: string but wanted: void".

type
  Obj = object
    a: int
    s: string

proc g(x: int): string {.discardable.} =
  echo "g ", x
  result = "g" & $x

proc h(x: int): Obj {.discardable.} =
  echo "h ", x
  result = Obj(a: x, s: "h")

proc strTail() =
  g(6)

proc strTailInIf(cond: bool) =
  if cond:
    g(7)

proc objTail() =
  h(8)

proc objTailInIf(cond: bool) =
  if cond:
    h(9)

# An `if` or a string `case` without an `else` has no value, so it is a
# statement at the tail of a proc with a result too.

proc ifNoElse(a, b: bool): int =
  result = 100
  if a: f(10)
  elif b: f(11)

proc nestedIfNoElse(a, b: bool): string =
  result = "kept"
  block:
    if a:
      if b: g(12)
    else: g(13)

proc caseNoElse(x: string): int =
  result = 200
  case x
  of "a": f(14)
  of "b": f(15)

proc typeofNoElse(a: bool): int =
  var x: typeof(if a: 3) = 4
  result = x

tailOnly()
tailAfterOther()
tailInIf(true)
tailInWhile()
echo usesResult()
strTail()
strTailInIf(true)
strTailInIf(false)
objTail()
objTailInIf(true)
objTailInIf(false)
echo ifNoElse(true, false)
echo ifNoElse(false, true)
echo ifNoElse(false, false)
echo nestedIfNoElse(true, true)
echo nestedIfNoElse(true, false)
echo nestedIfNoElse(false, false)
echo caseNoElse("b")
echo caseNoElse("zz")
echo typeofNoElse(true)
