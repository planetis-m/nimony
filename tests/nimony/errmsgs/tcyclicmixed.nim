# The plain entries of an import list with a `{.cyclic.}` entry are checked.
import "deps/mcycmixed" {.cyclic.}, nosuchplain
import "deps/mcycmixed" {.cyclic.}, (2)
# only a module can be cyclic, not a directory or an include file; a missing
# module after a path is reported at its entry
import deps {.cyclic.}/mcycmixed
include deps/mcycmixed {.cyclic.}
import deps/nosuchcyclic {.cyclic.}, deps/mcycmixed as m {.cyclic.}
