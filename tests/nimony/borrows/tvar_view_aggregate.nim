# A tuple, an array or a generic instance that holds a view is not declared
# `.view`: a `var` of it is a pointer, so writes reach the caller. Only a type
# declared `.view` (`openArray`) is passed as the view itself.

import std/syncio

type Box[T] = object
  n: int
  x: T

proc bump(t: var (int, openArray[int])) = t[0] = t[0] + 10
proc bumpArr(a: var array[1, (int, openArray[int])]) = a[0][0] = 42
proc bumpBox(b: var Box[openArray[int]]) = b.n = 7
proc get(b: var seq[Box[openArray[int]]]; i: int): var Box[openArray[int]] = b[i]

proc main =
  let data = [1, 2, 3]
  var t = (1, data.toOpenArray(0, 2))
  bump t
  var a = [(1, data.toOpenArray(0, 2))]
  bumpArr a
  var b = Box[openArray[int]](n: 1, x: data.toOpenArray(0, 2))
  bumpBox b
  var s = @[b]
  get(s, 0).n = 9
  echo t[0], " ", a[0][0], " ", b.n, " ", s[0].n

main()
