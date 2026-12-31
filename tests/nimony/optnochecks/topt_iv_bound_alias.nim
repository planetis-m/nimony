# The count-to-zero rewrite reads a loop's bound once. A pointer to the bound
# `n` made before the loop lets the loop shorten it: through a call that
# writes through the pointer (`viaCall`), or through a store in the loop
# itself (`viaStore`). The loop then stops after the first iteration.
# Bounds checks are off (nimony.args): a checked `a[i]` keeps the loop as
# written. Expected (see .output): only the first element is written.

import std/syncio

var gp: nil ptr int = nil

proc shrink() {.noinline.} =
  {.cast(assumeSync).}:
    let p = gp
    if p != nil: p[] = 1

proc viaCall(m: int) {.noinline.} =
  var a = default(array[8, int])
  var n = m
  {.cast(assumeSync).}:
    gp = addr n
  for i in 0 ..< n:
    a[i] = 7
    shrink()
  echo a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7]

proc viaStore(m: int) {.noinline.} =
  var a = default(array[8, int])
  var n = m
  let p = addr n
  for i in 0 ..< n:
    a[i] = 7
    p[] = 1
  echo a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7]

viaCall(8)
viaStore(8)
