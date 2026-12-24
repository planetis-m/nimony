import mcyc10_b {.cyclic.} except toYards

proc yards(y: Yards): int = y.v
proc unbox(b: Box[int]): int = b.v

proc exceptOther*(): int = unbox(Crate[int](v: 12))
proc exceptNamed*(): bool = compiles(yards(Meters(v: 1)))
