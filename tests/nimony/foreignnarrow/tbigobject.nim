# An object above 16 bytes by value to and from C code. SysV puts its bytes on the
# stack, and the arguments after it take the registers it left alone. A `nimcall`
# proc value may hold a C function too, so it holds for calls through one as well.

import std/syncio

{.compile: "bigobject.c".}

type
  S24 {.bycopy.} = object
    a, b, c: int64
  S17 {.bycopy.} = object
    a: array[17, uint8]
  Cb = proc (x: int32; s: S24; y: int32; t: S17; z: int32): int64 {.cdecl.}
  NimCb = proc (s: S24; z: int32): int64 {.nimcall.}

proc bigFirst(s: S24; z: int32): int64 {.importc: "bigFirst".}
proc bigArgs(x: int32; s: S24; y: int32; t: S17; z: int32): int64 {.importc: "bigArgs", cdecl.}
proc bigArgsPtr(): pointer {.importc: "bigArgsPtr", cdecl.}
proc callBig(cb: pointer): int64 {.importc: "callBig", cdecl.}
proc bigVariadic(n: int32): int64 {.importc: "bigVariadic", cdecl, varargs.}

proc cb(x: int32; s: S24; y: int32; t: S17; z: int32): int64 {.cdecl.} =
  bigArgs(x, s, y, t, z) + 1

proc callNimCb(f: NimCb; s: S24): int64 {.noinline.} = f(s, 5)

proc main() {.noinline.} =
  let s = S24(a: 2, b: 3, c: 4)
  var t = default(S17)
  t.a[0] = 6
  t.a[16] = 7
  let p = cast[Cb](bigArgsPtr())
  echo bigArgs(1, s, 5, t, 8)
  echo p(1, s, 5, t, 8)
  echo cb(1, s, 5, t, 8)
  echo callBig(cast[pointer](cb))
  echo bigVariadic(1, s, 5'i32)
  let f: NimCb = bigFirst
  echo f(s, 5)
  echo callNimCb(bigFirst, s)

main()
