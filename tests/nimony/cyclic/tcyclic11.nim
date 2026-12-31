# An import list may mix `{.cyclic.}` with plain entries, in any order; the
# modules are initialized in list order.
import std/syncio
import deps/mcyc11_a
# these close no cycle:
import "deps/mcyc11_p3" {.cyclic.}, std/strutils, deps/[mcyc11_p1, mcyc11_p2]
import std/math as m, "deps/mcyc11_b" {.cyclic.}

echo viaA()
echo strip(" t "), plain1() + plain2() + plain3(), " ", viaB(), " ", int(m.sqrt(9.0))
