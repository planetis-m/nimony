from mcyc9_b {.cyclic.} import nil

proc one*(): int = 1
proc viaNil*(): int = mcyc9_b.two() + mcyc9_b.six()
