# A generic parameter whose constraint failed to check: a call or an
# instantiation reports only the constraint's own error.
proc p[T: Undecl](a: T) = discard
p(1)

type G[T: Undecl2] = object
var g: G[int]
