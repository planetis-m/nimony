import mcyc10_a {.cyclic.}
import mcyc10_from {.cyclic.}
import mcyc10_except {.cyclic.}

type
  Meters* = object
    v*: int
  Yards* = object
    v*: int
  Crate*[T] = object
    v*: T
  Box*[T] = object
    v*: T

converter toYards*(m: Meters): Yards = Yards(v: m.v)
converter toBox*[T](c: Crate[T]): Box[T] = Box[T](v: c.v)
converter toMeters(y: Yards): Meters = Meters(v: y.v)

proc viaFirst*(): int =
  let f: Feet = Meters(v: 10)
  result = f.v
