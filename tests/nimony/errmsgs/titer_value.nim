# An inline iterator has no run-time value; it can only be called in a `for`.
iterator it2(x: int): int = yield x
iterator it[T](x: T): T = yield x

let g = it2
let f = it[int]
type T = typeof(it2)
