from mcyc10_b {.cyclic.} import Meters, Yards, Crate, Box, toYards

proc yards(y: Yards): int = y.v
proc unbox(b: Box[int]): int = b.v

proc fromListed*(): int = yards(Meters(v: 11))
proc fromUnlisted*(): bool = compiles(unbox(Crate[int](v: 1)))
