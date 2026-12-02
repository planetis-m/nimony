# A `.view` object is passed by value (#3187): a returned view may borrow
# through its view fields, not from its inline ones (llms#534).
type Span {.view.} = object
  a: array[1, int]
  v: openArray[int]

proc firstOf(s: Span): openArray[int] =
  s.a.toOpenArray(0, 0)

proc head(s: Span): openArray[int] = s.v.toOpenArray(0, 0)
