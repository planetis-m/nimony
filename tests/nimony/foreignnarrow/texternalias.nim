# One C function under several declarations: each call uses the signature of the
# declaration it names.

import std/syncio
import deps/mexternvalue

const DevNull = when defined(windows): "NUL" else: "/dev/null"

proc open2(p: cstring; flags: cint): cint {.importc: "open", cdecl.}
proc open3(p: cstring; flags, mode: cint): cint {.importc: "open", cdecl.}

# `fmt` has the name of the other module's, but one fixed parameter more.
proc fmt(b: cstring; n: csize_t; f: cstring; x: cint): cint {.importc: "snprintf", varargs, cdecl.}
proc fmt0(b: cstring; n: csize_t; f: cstring): cint {.importc: "snprintf", varargs, cdecl.}

proc main() {.noinline.} =
  echo open2(DevNull, 0) >= 0, " ", open3(DevNull, 0, 0) >= 0
  var a = default(array[32, char])
  let b = cast[cstring](addr a[0])
  echo fmt0(b, 32.csize_t, "%d", 5.cint), " ", b
  echo texternalias.fmt(b, 32.csize_t, "%d %d", 6.cint, 7.cint), " ", b
  echo mexternvalue.fmt(b, 32.csize_t, "%d-%d", 8.cint, 9.cint), " ", b

main()
