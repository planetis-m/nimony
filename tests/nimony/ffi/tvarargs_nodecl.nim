import std/syncio

# The compiler writes no C declaration for these, so a bare `varargs` need not
# be the last parameter.

{.emit: """
#define SUM3(a, b, c) ((a) * 100 + (b) * 10 + (c))
""".}

proc sum3(xs: varargs; last: cint): cint {.importc: "SUM3", nodecl.}

echo sum3(1.cint, 2.cint, 3.cint)
