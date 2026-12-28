import std/macros

macro m(): untyped {.varargs.} = newStmtList()
