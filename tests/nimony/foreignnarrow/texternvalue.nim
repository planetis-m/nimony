# The address of a C function: loaded by code, stored in static data, and equal to
# the one C sees.

import std/syncio
import deps/mexternvalue

{.compile: "externvalue.c".}
{.feature: "assumeSync".}

type
  Obj = object
    x: int
    f: Fn

proc labs(x: int): int {.importc: "labs", cdecl.}
proc addOne(x: int): int {.importc: "addOne", cdecl.}
proc isLabs(f: Fn): int32 {.importc: "isLabs", cdecl.}
proc isMemcpy(f: pointer): int32 {.importc: "isMemcpy", cdecl.}
proc applyFn(f: Fn; x: int): int {.importc: "applyFn", cdecl.}
proc memcpy(d, s: pointer; n: csize_t): pointer {.importc: "memcpy", cdecl.}

var global: Fn = labs
var table = [labs, addOne]
var fromOther: Fn = absOf
var inObject = Obj(x: 1, f: addOne)

proc main() {.noinline.} =
  var local: Fn = labs
  echo local(-4), " ", global(-5), " ", table[0](-6), " ", table[1](6), " ", inObject.f(7)
  local = addOne
  echo local(8), " ", applyFn(labs, -9), " ", applyFn(global, -10)
  echo global == nil, " ", isLabs(labs), " ", isLabs(global), " ", isLabs(addOne)
  echo isMemcpy(cast[pointer](memcpy))
  # Another module's C function: one address, whichever module takes it.
  local = absOf
  echo local(-11), " ", fromOther(-12), " ", inOther(-13), " ", isLabs(local), " ",
    local == global, " ", fromOther == inOther

main()
