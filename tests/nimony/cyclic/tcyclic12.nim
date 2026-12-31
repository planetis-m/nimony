# `{.cyclic.}` after a path, after an alias and on a module inside brackets.
import std/syncio
import deps/mcyc12_a
# these close no cycle:
import deps/mcyc12/mcyc12_p {.cyclic.}
import deps/mcyc12/mcyc12_p as p {.cyclic.}, deps/mcyc12/mcyc12_p {.cyclic.} as p2
import deps/mcyc12/[mcyc12_q {.cyclic.}, mcyc12_r], std/strutils {.cyclic.}
from deps/mcyc12/mcyc12_s as s {.cyclic.} import nil
import deps/mcyc12/mcyc12_t {.cyclic.} except hidden

proc hidden(): int = 6

echo viaA(4)
echo plainP(), p.plainP(), p2.plainP(), plainQ(), plainR(), s.plainS(), plainT(), hidden()
echo strip(" t ")
