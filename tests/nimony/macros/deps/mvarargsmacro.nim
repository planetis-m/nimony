import std/macros

macro imported*(a: untyped): untyped {.varargs.} =
  result = newCall("echo", a, newIntLitNode(unpack().len))
  for x in unpack(): result.add x
