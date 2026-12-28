import std/syncio

template plain(xs: varargs[untyped]) {.untyped.} =
  if true:
    for x in unpack():
      let y = x
      echo y
  for _ in unpack(): echo "again"

plain(1, 'b')
plain()

template outer(xs: varargs[untyped]) =
  template inner(ys: varargs[untyped]) =
    for y in unpack(): echo "inner ", y
  template noSlot() =
    for x in unpack(): echo "outer ", x
  inner(7, 8)
  noSlot()

outer(1, "two")

template outerUntyped(xs: varargs[untyped]) {.untyped.} =
  template inner() {.varargs.} =
    for y in unpack(): echo "inner ", y
  for x in unpack(): echo "outer ", x
  inner(7)

outerUntyped(1, 2)

template show(name: untyped; args: varargs[string]) = echo name, unpack()

show("n", "a", "b")
show("n")

template showUntyped(name: untyped; args: varargs[string]) {.untyped.} =
  echo name, unpack()

showUntyped("n", "a", "b")
showUntyped("n")
