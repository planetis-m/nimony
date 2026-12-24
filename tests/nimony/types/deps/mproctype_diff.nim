import mproctype_shared
type
  DiffCb* = proc (p: Pair[int32]): int32 {.nimcall.}
  Differ* = object
    cb*: DiffCb
proc diff*(p: Pair[int32]): int32 = p.a - p.b
