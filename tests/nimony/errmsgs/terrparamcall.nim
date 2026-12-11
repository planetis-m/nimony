# A call to a routine whose parameter type failed to check reports only the
# parameter's own error, unless another candidate failed for another reason.
proc p(x: Undecl): int = 1
discard p(1)

proc g[T](a: T; b: Undecl2) = discard
g(1, 2)

template t(a: Undecl3) = discard
t(1)

proc q(x: Undecl4) = discard
proc q(x: string) = discard
q(1)
