import mcyc9_b {.cyclic.} except six

proc six(): int = 99
proc viaExcept*(): int = six() + two() + mcyc9_b.six()
