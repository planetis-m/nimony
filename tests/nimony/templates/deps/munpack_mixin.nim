import std/syncio

template viaMixin*(xs: varargs[int]) {.untyped.} =
  mixin unpack
  for c in unpack(): echo "mixin ", c

template viaMagic*(xs: varargs[int]) {.untyped.} =
  for c in unpack(): echo "magic ", c
