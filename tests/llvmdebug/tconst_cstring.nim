# A `cstring` in a constant is a pointer to the characters.
import std/syncio

type
  Named = object
    s: cstring
  Maybe = object
    case k: bool
    of true: s: cstring
    of false: x: int

const
  named = Named(s: cstring"str")
  maybe = Maybe(k: true, s: cstring"var")
  list = [cstring"a1", cstring"b2"]
let global = Named(s: cstring"glob")
proc show(x: Named) {.noinline.} = echo x.s
show named
show global
echo maybe.s, " ", list[0], list[1]
