type
  Imported* {.inheritable, pure, bycopy.} = object
    a*, b*: int

proc importedProc*(x: Imported; y: ptr Imported): int {.noinline.} =
  y.a = 5
  result = x.a
