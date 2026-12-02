# `tuple[]` is the type of `()`, not the `tuple` type class
# (nimony-bugs-llms#543, #544)
import std/syncio

var e: tuple[]
var a: array[2, tuple[]]
type Box[T] = object
  v: T
var b = Box[tuple[]](v: ())
proc p[T](x: T): int = 1
echo typeof(e) is tuple[], " ", a.len, " ", b.v == (), " ", p(())
echo default(tuple[]) == ()
