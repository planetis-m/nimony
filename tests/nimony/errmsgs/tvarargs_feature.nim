# A `varargs` parameter needs `{.feature: "typedVarargs".}` in its module.
import std/macros
from ../calls/mvarargs import echoSum

proc p(k: int; xs: varargs[int]) = discard
template t(xs: varargs[untyped]) = discard
macro m(xs: varargs[typed]): untyped = newEmptyNode()
type P = proc (xs: varargs[string, `$`])
type Matrix = object
proc `[]=`(a: Matrix; indexes: varargs; value: int) = discard

# the pragma needs no feature, nor does a call to another module's proc
proc printf(fmt: cstring) {.varargs, importc, header: "<stdio.h>".}
type Q = proc (fmt: cstring) {.varargs, cdecl.}
template u() {.varargs: untyped.} = discard
macro n(): untyped {.varargs.} = newEmptyNode()
discard echoSum(1, 2)
