from mcyc9_nil {.cyclic.} import one
import mcyc9_from {.cyclic.}
import mcyc9_except {.cyclic.}

proc two*(): int = one() + 1
proc three*(): int = 3
proc six*(): int = 6
