template later(xs: varargs[untyped]): untyped = [1, xs]
let wrong = later("a")

template undeclared(xs: varargs[untyped]): untyped = [1, nope, xs]
