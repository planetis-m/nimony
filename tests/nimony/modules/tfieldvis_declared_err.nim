import deps/[mfieldvisdecl, mfieldvisdecl2]

# The caller's own expression stays the caller's code in the declared proc.
mkExpr(foo, o.priv)

# `peek` is not code of `Own`'s module, also within that module's template.
discard wrap(peek(initOwn(1)))
