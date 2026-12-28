## C functions another module calls, stores and compares.

type Fn* = proc (x: int): int {.cdecl.}

proc absOf*(x: int): int {.importc: "labs", cdecl.}
proc fmt*(b: cstring; n: csize_t; f: cstring): cint {.importc: "snprintf", varargs, cdecl.}

var inOther*: Fn = absOf
