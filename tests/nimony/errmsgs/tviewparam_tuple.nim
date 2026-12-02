# A tuple holding a view is a view, passed by value (#3187): a returned view
# may borrow what it views, not its own inline storage (llms#534).
proc firstOf(t: (array[1, int], openArray[int])): openArray[int] =
  t[0].toOpenArray(0, 0)

proc second(t: (array[1, int], openArray[int])): openArray[int] = t[1]
