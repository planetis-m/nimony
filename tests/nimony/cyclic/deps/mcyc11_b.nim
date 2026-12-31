import mcyc11_a {.cyclic.}, std/[strutils, math]

proc viaB*(): int = one() + strip(" b ").len + int(sqrt(4.0))
