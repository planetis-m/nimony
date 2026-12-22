# Imported by `escapeuser.nim` for the `escape-dep` phase of hastur's
# incremental-build regression (`hastur incremental`). The phase edits `keep`
# in place to keep the address of its `var` parameter, which declares the
# parameter `(aliased)`, and restores it afterwards. `keep` is not inline:
# the importer only calls it, so only the parameter's pragma in this
# module's interface tells the importer that its argument now escapes.
type
  Arr* = nil ptr UncheckedArray[int]
  Buf* = object
    data*: Arr
    len*: int
  Holder* = object
    p*: nil ptr Buf

proc keep*(h: var Holder; b: var Buf) {.noinline.} =
  h.p = nil

proc rebind*(h: Holder; c: Arr) {.noinline.} =
  let q = h.p
  if q != nil: q.data = c
