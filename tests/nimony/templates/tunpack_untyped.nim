# `for x in unpack()` in an `{.untyped.}` template.
import std/syncio
import deps/[munpack_mixin, munpack_feature]

template show(xs: varargs[untyped]) {.untyped.} =
  for x in unpack(): echo x
show(11, "22")
show()
template showPragma() {.varargs, untyped.} =
  for x in system.unpack(): echo x
showPragma('a', 2)
template pairs2(xs: varargs[int]) {.untyped.} =
  for x in unpack():
    let v = x * 10
    for y in unpack(): echo v + y
pairs2(1, 2)

# A nested template's `unpack()` means its own arguments, however its slot is
# written.
template outer(xs: varargs[int]) {.untyped.} =
  template inner(ys: varargs[int]) =
    for y in unpack(): echo "inner ", y
  template pragmaInner() {.varargs.} =
    for y in unpack(): echo "pragma ", y
  for x in unpack(): inner(x, 9)
  pragmaInner(5)
outer(1, 2)
template qualified(xs: varargs[int]) {.untyped.} =
  template inner(ys: system.varargs[int]) =
    for y in unpack(): echo "qualified ", y
  inner(4, 5)
qualified(1, 2)
template noArguments() {.untyped.} =
  template inner(ys: system.varargs[int]) =
    for y in unpack(): echo "none ", y
  inner(4, 5)
noArguments()
template slotType(V: untyped; xs: varargs[int]) {.untyped.} =
  template inner(ys: V) {.untyped.} =
    for y in unpack(): echo "param ", y
  inner(4, 5)
slotType(varargs[int], 1, 2)

# The loop variable stands for an argument, so it is never injected: not into the
# caller's code, nor into the code after the loop.
var c = 100
template injected(c0: int; body: untyped; xs: varargs[int]) {.untyped.} =
  for c {.inject.} in unpack():
    body
    for c {.inject.} in unpack(): echo "inner ", c
    echo "injected ", c
  for c0 in unpack(): echo "shadows ", c0
  echo c0, " ", c
injected(7, echo("caller ", c))
injected(7, echo("caller ", c), 1, 2)
template dirtyLoop(xs: varargs[int]) {.untyped, dirty.} =
  block:
    let x = 5
    for x in unpack():
      for x in unpack(): echo "inner ", x
      echo "dirty ", x
    for _ in unpack(): echo "again ", x
dirtyLoop()
dirtyLoop(1, 2)
featured(1, "a")

# The same `unpack` is called as in a checked template.
proc ownProc() =
  proc unpack(): seq[int] = @[77]
  template t(xs: varargs[int]) {.untyped.} =
    for x in unpack(): echo "proc ", x
  t(1, 2)
ownProc()
proc ownDefaults() =
  iterator unpack(first = 3; last = 4): int =
    yield first
    yield last
  template t(xs: varargs[int]) {.untyped.} =
    for x in unpack(): echo "defaults ", x
  t(1, 2)
ownDefaults()
proc ownOther() =
  iterator unpack(a, b: int): int =
    yield a
    yield b
  template t(xs: varargs[int]) {.untyped.} =
    for x in unpack(): echo "magic ", x
    let three = 3
    for x in unpack(three, 4): echo "own ", x
  t(1, 2)
ownOther()

# With `mixin` the call site decides.
template localMixin() {.untyped.} =
  mixin unpack
  for c in unpack(): echo c
proc mixed() =
  iterator unpack(): int = yield 88
  localMixin()
  viaMixin(1, 2)
  viaMagic(1, 2)
mixed()
