# No candidate of the receiver fits a call: the receiver is what is ambiguous.
type
  E = enum fa, fb
  F = enum fc, fb

discard fb.ord
discard fb.nothere
