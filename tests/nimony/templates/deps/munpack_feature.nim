{.feature: "v2".}
import std/syncio

template featured*() {.varargs.} =
  for x in unpack(): echo "featured ", x
