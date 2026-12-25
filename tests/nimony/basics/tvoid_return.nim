# An explicit `: void` is the same signature as no return type, also where a
# routine or proc type is checked only once (llms#1103).
import std/syncio

template inTemplate() {.untyped.} =
  proc inner(): void = echo "template"
  inner()
inTemplate()

proc inGeneric[T](x: T) {.untyped.} =
  proc inner(y: T): system.void = discard
  inner(x)
  echo x
inGeneric("generic")

type Callback = proc (): void

proc main() =
  proc nested(): void = echo "nested"
  let cb: Callback = nested
  cb()
  var plain: seq[proc ()] = @[]
  plain.add proc (): void = echo "literal"
  let explicit: seq[proc (): void] = plain
  explicit[0]()
main()
