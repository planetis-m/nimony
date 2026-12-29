# An object constructor can be converted to its base type.
import std/syncio

type
  Shape {.inheritable.} = object
    id: int
  Circle = object of Shape
    r: float
proc main(n: int) =
  let s = Shape(Circle(id: n, r: 3.0))
  echo s.id
main(1)
