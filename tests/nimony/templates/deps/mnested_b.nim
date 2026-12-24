# The same names as in `mnested_a`: each module has variables of its own.
import std/syncio

template total(a: int): int =
  var acc = 10
  acc += a
  acc
template via(a: int): int = total(a)
echo "b ", via(3)

template show(e: untyped) {.untyped.} =
  var (first, second) = e
  first = first + second
  echo first, " ", second
show((3, 4))
