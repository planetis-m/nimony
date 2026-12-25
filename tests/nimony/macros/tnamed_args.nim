# a macro gets named arguments in the order of its parameters, without names
import std/[syncio, macros]

macro show(a, b, c: untyped): untyped =
  result = newCall(ident"echo", a, b, c)

show(a = 1, b = 2, c = 3)
show(c = 3, a = 1, b = 2)
show(1, c = 3, b = 2)

macro typedParams(a: int; b: string): untyped =
  result = newCall(ident"echo", a, b)

typedParams(b = "x", a = 1)

macro withBody(a, b, body: untyped): untyped =
  result = newStmtList(newCall(ident"echo", a, b), body)

withBody(b = 2, a = 1):
  echo "body"
