import std/macros

macro imported*(a: untyped; xs: varargs[typed]): untyped =
  result = newCall("echo", a, newIntLitNode(xs.len))
  for x in xs: result.add x
