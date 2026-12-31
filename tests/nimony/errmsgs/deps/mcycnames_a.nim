from mcycnames_b {.cyclic.} import bv
import mcycnames_c {.cyclic.} except cw
from mcycnames_b {.cyclic.} import bv, (3)
import mcycnames_c {.cyclic.} except 2

discard bv() + cv()
discard bw()
discard cw()
