import std/[syncio, macros]

macro each(xs: varargs[untyped]): untyped =
  result = newStmtList()
  for x in xs: result.add newCall(ident"echo", x)

each(1, "two", 'c')
each()

macro count(a: int; xs: varargs[int]; z: string): untyped =
  result = newIntLitNode(xs.len)

echo count(1, 2, 3, "s")
echo count(1, "s")

macro withBody(xs: varargs[untyped]; body: untyped): untyped = body

withBody 1, 2:
  echo "body"

# a template's `varargs` parameter stands for its arguments here too
macro len2(first: string; xs: varargs[untyped]): untyped =
  result = newIntLitNode(xs.len)

template wrap(xs: varargs[untyped]) =
  each(xs)
  echo len2("a", xs)
  echo len2("a", unpack())

wrap(4, "five", 6)
wrap()

template wrapInt(xs: varargs[int]): int = len2("a", xs)

echo wrapInt(1, 2)
