# A generic routine whose result type is a type parameter works with `void`.
import std/syncio

proc nop() = echo "nop"

proc viaCall[T](): T = nop()
proc viaDiscard[T](): T = discard
proc nested[T](): T = viaCall[T]()

proc early[T](stop: bool): T =
  if stop: return
  echo "not stopped"

proc deferred[T](): T =
  defer: echo "deferred"
  viaCall[T]()

proc inGeneric[T](): T =
  proc inner(): T = viaCall[T]()
  echo "in generic"
  inner()

template inTemplate[T]() =
  proc inner(): T = discard
  echo "in template"

proc value[T](x: T): T =
  defer: echo "value"
  x

viaCall[void]()
viaDiscard[void]()
nested[void]()
early[void](true)
early[void](false)
deferred[void]()
inGeneric[void]()
inTemplate[void]()
echo value(3)
