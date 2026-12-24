proc a(x: varargs[int]; y: varargs[string]) = discard
proc b(x: varargs[int]) {.varargs.} = discard
proc c[T](x: varargs[T]; y: varargs[T]) = discard
iterator d(x: varargs[int]; y: varargs[int]): int = yield 1
template e(x: varargs[untyped]; y: varargs[int]) = discard
type P = proc (x: varargs[int]; y: varargs[int])
proc outer() =
  proc inner(x: varargs[int]; y: varargs[int]) = discard
