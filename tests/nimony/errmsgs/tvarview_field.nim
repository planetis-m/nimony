# A `var` view is passed by value (#3187): a write to its own field would be
# lost, so only the elements it views can change (llms#297).
type Span {.view.} = object
  n: int
  v: openArray[int]

proc bump(s: var Span) =
  s.n = 7

proc poke(s: var Span) =
  s.v[0] = 9
