# `takesAddr` keeps no pointer past the call, but it takes the address of its
# parameter, so the parameter is published `(aliased)`.
proc takesAddr*(x: int): int {.noinline.} =
  let p = addr x
  result = p[] + 1
