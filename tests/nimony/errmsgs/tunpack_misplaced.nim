import std/syncio

template noSlot(a: int) =
  for x in unpack(): echo x
template twoVars(xs: varargs[int]) =
  for i, x in unpack(): echo i, x
template asValue() {.varargs.} =
  let x = unpack()
template discarded() {.varargs.} =
  discard unpack()
proc inProc() =
  for x in unpack(): echo x
proc inGeneric[T](a: T) =
  for x in unpack(): echo x
for x in unpack(): echo x
let y = unpack()

template twoVarsUntyped(xs: varargs[int]) {.untyped.} =
  for i, x in unpack(): echo i, x
twoVarsUntyped(1, 2)
