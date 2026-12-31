from mcyc9_b {.cyclic.} import two
from mcyc9_b {.cyclic.} import three

proc viaFrom*(): int = two() + three() + mcyc9_b.six() + 1
