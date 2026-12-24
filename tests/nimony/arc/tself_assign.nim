# `x = x` and `x.f = x.f` do nothing (doc/language.md, "Self assignments"):
# no hook runs and the value stays alive.
import std/syncio

type
  R = object
    id: int
  Base = object of RootObj
    r: R
  Obj = object of Base
  Node = ref object
    r: R
  Hooked = object
    id: int
  MoveOnly = object
    id: int

proc `=wasMoved`(x: var R) = x.id = 0
proc `=destroy`(x: R) =
  if x.id != 0: echo "destroy ", x.id

proc `=wasMoved`(x: var Hooked) = x.id = 0
proc `=destroy`(x: Hooked) =
  if x.id != 0: echo "destroy hooked ", x.id
proc `=dup`(x: Hooked): Hooked =
  echo "dup"
  result = Hooked(id: x.id)
proc `=copy`(dest: var Hooked; src: Hooked) =
  echo "copy"
  dest.id = src.id

proc `=wasMoved`(x: var MoveOnly) = x.id = 0
proc `=destroy`(x: MoveOnly) = discard
proc `=dup`(x: MoveOnly): MoveOnly {.error.}
proc `=copy`(dest: var MoveOnly; src: MoveOnly) {.error.}

proc bump(c: var int): int =
  inc c
  result = c

proc params(a: var R; b: sink R): R =
  a = a
  b = b
  result = R(id: 30 + b.id)
  result = result
  echo "params ", a.id, " ", b.id, " ", result.id

proc paths() =
  var o = Obj(r: R(id: 1))
  o = o
  o.r = o.r
  let n = Node(r: R(id: 2))
  n.r = n.r
  let p = addr o
  p[] = p[]
  var t = (r: R(id: 3), i: 0)
  t.r = t.r
  var a = [R(id: 4), R(id: 5)]
  a[0] = a[0]
  echo "paths ", o.r.id, " ", n.r.id, " ", t.r.id, " ", a[0].id

proc captured() =
  var a = R(id: 6)
  var o = Obj(r: R(id: 7))
  let f = proc () {.closure.} =
    a = a
    o.r = o.r
  f()
  echo "captured ", a.id, " ", o.r.id

proc hooks() =
  var h = Hooked(id: 8)
  h = h
  var m = MoveOnly(id: 9)
  m = m
  echo "hooks ", h.id, " ", m.id

proc others() =
  # not self-assignments: both sides are evaluated, the old value is destroyed
  var a = [Hooked(id: 10), Hooked(id: 11)]
  var calls = 0
  a[bump(calls) and 1] = a[bump(calls) and 1]
  echo "calls ", calls
  var x = Hooked(id: 12)
  var y = Hooked(id: 13)
  x = y
  echo "others ", x.id, " ", y.id

paths()
captured()
hooks()
others()
proc main() =
  var a = R(id: 20)
  let r = params(a, R(id: 21))
  echo "main ", a.id, " ", r.id
main()
