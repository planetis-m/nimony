# A `lent` call temp borrowing `x` is read after the `if` temp that takes `x`:
# that is not `lastReadOf(x)`, so the `if` temp copies (fuzzers#114).
import std/syncio

type
  R = object
    id: int

proc `=destroy`(x: R) = discard
proc `=wasMoved`(x: var R) = x.id = 0
proc `=dup`(s: R): R {.nodestroy.} = R(id: s.id + 100)
proc `=copy`(d: var R; s: R) = d.id = s.id + 100

proc tl(x: var R): lent R = x
proc tv(x: var R): var R = x
proc comb(a, b: R): R =
  echo "a=", a.id, " b=", b.id
  R(id: 7)
proc pass(x: sink R): R = x

proc main(c: bool) =
  var q = R(id: 2)
  var x = R(id: 1)
  discard comb(tl(x), (if c: q else: x))

proc viaVar(c: bool) =
  var q = R(id: 2)
  var x = R(id: 1)
  discard comb(tv(x), (if c: q else: x))

proc nested(c: bool) =
  var q = R(id: 2)
  var x = R(id: 1)
  discard comb(tl(tv(x)), (if c: q else: x))

proc neighbour(c: bool) =
  # the borrow is over before the last read of `x`: it still moves
  var x = R(id: 1)
  discard comb(tl(x), (if c: R(id: 3) else: R(id: 4)))
  discard comb(R(id: 5), pass(x))

main(false)
viaVar(false)
nested(false)
neighbour(false)
