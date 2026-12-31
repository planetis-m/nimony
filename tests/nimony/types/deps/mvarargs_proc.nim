type
  Callback* = proc (xs: varargs[int]): int {.nimcall.}
  Box*[T] = object
    f*: T
  CallbackBox* = Box[proc (nums: varargs[int]): int {.nimcall.}]

proc count*(xs: varargs[int]): int = xs.len
proc use*(f: Callback): int = f(1, 2, 3)
proc useTuple*(t: (int, proc (xs: varargs[int]): int {.nimcall.})): int = t[0] + t[1](1, 2)
proc run*(b: CallbackBox): int = b.f(1, 2)
