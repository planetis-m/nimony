template noSlot(a: int) =
  for x in unpack(): discard x

template noSlotUntyped(a: int) {.untyped.} =
  for x in unpack(): discard x

template twoVars(xs: varargs[untyped]) =
  for i, x in unpack(): discard x

template noLoop(xs: varargs[untyped]) =
  let x = unpack()

proc p(xs: varargs[int]) =
  for x in unpack(): discard x

noSlotUntyped(1)

proc one(x: int) = discard
one(unpack())

template inOperand(xs: varargs[untyped]) {.untyped.} =
  let x = unpack()

inOperand(1, 2)
