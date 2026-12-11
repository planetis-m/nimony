# A value checked against a declared type that failed to check reports only
# that type's error. In the last case the cast's own error does not survive
# the check of the routine body; its copy is reported in its place.
const c: Undecl = 1

type O = object
  f: Undecl2
var o: O
o.f = 1

proc f(): int = cast[Undecl3](1)
