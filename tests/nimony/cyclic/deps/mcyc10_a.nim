import mcyc10_b {.cyclic.}

type Feet* = object
  v*: int
converter toFeet*(m: Meters): Feet = Feet(v: m.v)

proc yards(y: Yards): int = y.v
proc meters(m: Meters): int = m.v
proc unbox(b: Box[int]): int = b.v

proc viaImport*(): int = yards(Meters(v: 8))
proc viaGeneric*(): int = unbox(Crate[int](v: 9))
proc viaPrivate*(): bool = compiles(meters(Yards(v: 1)))
