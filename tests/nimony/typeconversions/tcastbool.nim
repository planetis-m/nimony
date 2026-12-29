import std/syncio

# `cast[bool]` of an integer or a pointer gives `false` or `true`, never another
# byte.

type E = enum ea, eb, ec

proc direct(e: uint8; w: int; x: E; p: pointer) {.noinline.} =
  let b = cast[bool](e)
  echo ord(b), ord(cast[bool](e)), ord(cast[bool](w)), ord(cast[bool](x)),
    ord(cast[bool](p))
  echo cast[bool](e) == true, " ", e

var g = cast[bool](2'u8)

direct 2, 256, ec, cast[pointer](256)
direct 0, 0, ea, cast[pointer](0)
echo ord(g)
