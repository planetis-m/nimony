# The parameters of an imported proc type and the locals named like them are
# different symbols. The first local of a name is the one that can clash, so
# every case has a name of its own.
import std/syncio
import deps/mproctypeparams

proc cb(a, b, c, d, e, f: int) {.nimcall.} = discard
proc checked(x: int): int {.nimcall, requires: x > 0.} = x

# plain routines
proc compared(f: nil Callback; after: float) =
  if f != nil: discard
  echo after
compared(cb, 1.5)

proc notCompared(before: float; f: nil Callback) = echo before
notCompared(2.5, cb)

proc looped(f: Callback) =
  for loopvar in ["x", "y"]:
    if f == f: echo loopvar
looped(cb)

# generic routines
proc generic[T](gen: T; f: nil Callback): T = gen
echo generic(3.5, cb)

proc fromField[T](h: Holder; inferred: T): T =
  let g = h.cb
  if g == nil: discard
  result = inferred
echo fromField(Holder(cb: cb), "z")

iterator once[T](iter: T; f: nil Callback): T =
  if f != nil: discard
  yield iter
for x in once(4.5, cb): echo x

# templates
template expanded(tmpl: float; f: nil Checked) =
  let g: nil Checked = f
  if g != nil: echo g(3)
  echo tmpl
expanded(5.5, checked)
