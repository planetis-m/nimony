import std/macros

proc conv(x: int): string = $x

macro m(xs: varargs[string, conv]): untyped = newStmtList()
