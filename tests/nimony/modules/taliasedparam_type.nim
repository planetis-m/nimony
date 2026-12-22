# The type of an imported routine whose parameter is `(aliased)`: the pragma
# is about the routine's body and is no part of the type.
import std/syncio
import deps/maliasedparam

type
  Holder = object
    f: typeof(takesAddr)

let h = Holder(f: takesAddr)
echo h.f(1)
var g = takesAddr
echo g(2)
proc apply(f: typeof(takesAddr); v: int): int = f(v)
echo apply(takesAddr, 3)
echo takesAddr is proc (x: int): int {.nimcall.}
