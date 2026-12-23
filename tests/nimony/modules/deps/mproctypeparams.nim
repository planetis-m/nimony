# The importing test names one local after each of these parameters.
type
  Callback* = proc (after, before, loopvar, gen, inferred, iter: int) {.nimcall.}
  Checked* = proc (tmpl: int): int {.nimcall, requires: tmpl > 0.}
  Holder* = object
    cb*: nil Callback
