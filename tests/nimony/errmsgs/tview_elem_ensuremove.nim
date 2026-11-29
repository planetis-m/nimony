# A `seq` element of a `.view` object is borrowed through `var Span`, the
# view itself: no move out of it can be proved.

type Span {.view.} = object
  data: openArray[int]
  name: string

proc main =
  var backing = @[1, 2, 3]
  var a = @[Span(data: toOpenArray(backing), name: "n")]
  let x = ensureMove(a[0])
  discard x

main()
