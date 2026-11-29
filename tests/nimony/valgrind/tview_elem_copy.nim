# `a[0]` of a `seq` of a `.view` object is a `var Span` that is the view
# itself: still a location, so taking it as an owner copies its `string`,
# also at its last read (`x` is `lent Span`).

import std/syncio

type Span {.view.} = object
  data: openArray[int]
  name: string

proc consume(s: sink Span) = echo s.name

proc pick(a: seq[Span]): Span =
  result = a[0]

proc main =
  var backing = @[1, 2, 3]
  var a = @[Span(data: toOpenArray(backing), name: "a heap allocated name " & $backing.len)]
  block:
    var y = a[0]
    y.name.add "!"
    echo y.name
  echo pick(a).name
  consume(a[0])
  for x in a:
    let y = x
    echo y.name
  echo a[0].name

main()
