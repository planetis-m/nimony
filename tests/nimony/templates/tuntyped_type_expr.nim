# A type named by a backquoted identifier in an `{.untyped.}` template body
# stays unresolved until the template expands.
import std/syncio

template declare(n: untyped) {.untyped.} =
  type `n _ T` = object
    x: int
  proc `make n`(): `n _ T` = `n _ T`(x: 1)

declare(foo)
echo makefoo().x

# A `(ref E)(...)` constructor in an `{.untyped.}` template or generic (llms#264).
type E = object
  x: int

template mk(v: int): untyped {.untyped.} = (ref E)(x: v)
proc mkg[T](v: T): ref E {.untyped.} = (ref E)(x: v)
echo mk(3).x
echo mkg(4).x

# A tuple type in parentheses (llms#1106).
template tup(v: int) {.untyped.} =
  var t: (int, int) = (v, 5)
  echo t[1]
proc tupg[T](v: T) {.untyped.} =
  var t: (T, (int, T)) = (v, (1, v))
  echo t[1][1]
tup(3)
tupg("6")

# A type spelled as a call or an operator (llms#125).
template pick(t: untyped): untyped = t
template pickLit(s: string): untyped = int
template `{}`(t: typedesc; n: int): untyped = t
template typeofs(e: untyped) {.untyped.} =
  var a: typeof(e) = e
  const k: typeof(3) = 8
  proc foo(w: typeof(3)): pick(int) = w
  let b: pickLit"" = 10
  let c: int{0} = 11
  proc constrained[T: int or float; U: not string](x: T; y: U): (T, U) = (x, y)
  echo a, " ", k, " ", foo(9), " ", b, " ", c
  let d = constrained(12, 13)
  echo d[0], " ", d[1]
typeofs(7)
proc typeofg[T](x: T) {.untyped.} =
  var a: typeof(x.x) = x.x
  echo a
typeofg(E(x: 14))

# Both in the body of a macro, which is stored unchecked, too.
macro inMacro(x: untyped): untyped =
  result = x
  var t: (int, int) = (1, 2)
  var s: typeof(t) = t
  if s[0] != 1: result = result
proc useMacro() =
  echo inMacro(15)
useMacro()
