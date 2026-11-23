## Closure proc captures the enclosing proc's PARAMETER (not just
## locals). Exercises the param-init prologue in lambdalifting's
## `treParams`: outer's `p` gets stored into the env at the start of
## outer's body so inner can read it back through its env-param.

import std / syncio

proc outer(p: int) =
  proc inner() {.closure.} =
    echo p
  inner()

outer(42)

# A view (`var`, `lent`, `out`, `openArray`, a loop variable of `items`)
# cannot be captured; a copy of it, a `sink` parameter, or the view passed
# as an argument can.
proc fromView(x: var int; s: sink string) =
  let bump = proc (y: var int) {.closure.} = inc y
  bump(x)
  let p = proc () {.closure.} = echo s
  p()
  for id in ["a", "b"]:
    let copy = id
    let q = proc () {.closure.} = echo copy
    q()

var v = 1
fromView(v, "sunk")
echo v
