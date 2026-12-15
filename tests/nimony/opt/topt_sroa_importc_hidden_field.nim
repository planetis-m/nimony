# SROA must not rebuild a local of an `importc` struct from the fields the Nim
# declaration lists: the C struct has a field (`hidden`) Nim leaves out, and a
# by-value call would see it zeroed. Expected (see .output): 734, as unoptimized.

import std/syncio

type HS {.importc: "struct HS", header: "sroa_importc_hidden.h".} = object
  a, b: int

proc getArr(): ptr UncheckedArray[HS] {.importc: "getArr", header: "sroa_importc_hidden.h".}
proc sum3(s: HS): int {.importc: "sum3", header: "sroa_importc_hidden.h".}

proc main(n: int) =
  let p = getArr()
  var acc = 0
  var s = p[0]
  for i in 0 ..< n:
    acc = acc + s.a
    acc = acc + sum3(s)
    s = p[i]
  echo acc

main(4)
