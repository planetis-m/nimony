# A local of an untyped body is visible only after its own type and value, so
# its initializer reads the outer name (nimony-bugs-llms#1115).
import std/syncio
import deps/muntyped_shadow_init

template shadow(body: untyped) {.untyped.} =
  let x = 1
  block:
    let x = x + 4
    echo x
    block:
      var x = x + 4
      echo x
  block:
    let x {.inject.} = x + 7
    body
  const n = 2
  block:
    const n = n * 10
    echo n
  proc withDefault(x: int = x) = echo x
  withDefault()

proc main() =
  shadow:
    echo x
main()

# Not this module's `step`: the generic body names its own one.
proc step(a: int): int = 77
discard step(0)
shadowGeneric(1)

proc breakLabel() =
  # `break lab` leaves the block the template saw
  block lab:
    template t() {.untyped.} = break lab
    block lab:
      t()
    echo "between"
  echo "end"
breakLabel()
