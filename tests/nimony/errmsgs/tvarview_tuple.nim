# A structural tuple holding a view is a view too: a `var` of it cannot be
# replaced (llms#297).
proc reset(v: var (int, openArray[int]); o: (int, openArray[int])) =
  v = o

proc poke(v: var (int, openArray[int])) =
  v[1][0] = 3
