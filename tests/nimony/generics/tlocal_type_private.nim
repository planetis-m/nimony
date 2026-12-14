# The private field of a type a generic's body declares stays private to that
# module: an `{.untyped.}` generic of a third module cannot read it (llms#608).
import deps/mlocal_type_private
run(1)
