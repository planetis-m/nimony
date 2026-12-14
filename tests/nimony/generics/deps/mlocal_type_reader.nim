import std/syncio
proc touch*[U](u: U) {.untyped.} = echo u.k
