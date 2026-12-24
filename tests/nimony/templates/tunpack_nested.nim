# `unpack()` in a template declared inside another one means the arguments of
# the nested template, if that takes any.
{.feature: "typedVarargs".}
import std/syncio

template typedInner() =
  template inner(ys: varargs[int]) =
    for y in unpack(): echo y
  inner(7, 8)
  inner()
typedInner()

template pragmaInner() =
  template inner() {.varargs.} =
    for y in unpack(): echo y
  inner("a", 'b')
pragmaInner()

template both() {.varargs.} =
  template inner() {.varargs.} =
    for y in unpack(): echo "inner ", y
  inner(7, 8)
  for x in unpack(): inner(x, 1)
both(2, 3)

template threeLevels(xs: varargs[int]) =
  template middle() {.varargs.} =
    template inner(ys: varargs[int]) =
      for y in unpack(): echo "level ", y
    for x in unpack(): inner(x, x + 10)
  proc nested() =
    for x in unpack(): middle(x)
  nested()
threeLevels(1, 2)
