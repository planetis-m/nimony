# An inline iterator takes the address of its by-value parameter and rebinds
# the parameter's field through it while it indexes the field. The argument is
# a constructed value, held in a temporary for the loop: the temporary is
# handed to a parameter the iterator keeps the address of, so it is
# `(aliased)`. Expected (see .output): 1 and 2 from `a`,
# then 30..60 from `c`, folded into one number.

import std/syncio

type
  Arr = nil ptr UncheckedArray[int]
  Buf = object
    data: Arr
    len: int

proc mk(a: Arr): Buf {.noinline.} = Buf(data: a, len: 8)

iterator elems(b: Buf; c: Arr; n: int): int {.sideEffect.} =
  let p = addr b
  var k = 10
  var i = 0
  while i < n:
    yield b.data[i]
    k = k - 1
    if k == 8: p.data = c
    inc i

proc main(n: int) {.noinline.} =
  var a = [1, 2, 3, 4, 5, 6, 7, 8]
  var c = [10, 20, 30, 40, 50, 60, 70, 80]
  var acc = 0
  for x in elems(mk(cast[Arr](addr a)), cast[Arr](addr c), n):
    acc = acc * 7 + x
  echo acc

main(6)
