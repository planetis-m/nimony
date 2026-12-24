import mproctype_shared
type
  SumCb* = proc (p: Pair[int32]): int32 {.nimcall.}
  Summer* = object
    cb*: SumCb
proc sum*(p: Pair[int32]): int32 = p.a + p.b
