# The plain entries of an import list with a `{.cyclic.}` entry are checked.
import "deps/mcycmixed" {.cyclic.}, nosuchplain
import "deps/mcycmixed" {.cyclic.}, (2)
