# `bycopy` passes a `pure` inheritable object by value: the callee does not see
# the write to the caller's variable.
import std/syncio
import deps/mbycopy_inheritable

type
  Plain {.inheritable, pure.} = object
    a, b: int
  Copied {.inheritable, pure, bycopy.} = object
    a, b: int
  Referred {.byref.} = object
    a, b: int
  Event {.inheritable, pure, bycopy.} = object
    pos: array[2, int]
    mods: set[char]
  KeyEvent = object of Event
    key: int
  Fn = proc (x: Copied; y: ptr Copied): int {.nimcall.}

proc onType(x: Copied; y: ptr Copied): int {.nimcall, noinline.} =
  y.a = 5
  result = x.a

proc onParam(x {.bycopy.}: Plain; y: ptr Plain): int {.noinline.} =
  y.a = 5
  result = x.a

proc paramOverByref(x {.bycopy.}: Referred; y: ptr Referred): int {.noinline.} =
  y.a = 5
  result = x.a

proc byrefOverType(x {.byref.}: Copied; y: ptr Copied): int {.noinline.} =
  y.a = 5
  result = x.a

proc total(e: Event): int {.noinline.} =
  e.pos[0] + e.pos[1] * 10 + ord('a' in e.mods) * 100

proc viaProcType(f: Fn; x: Copied; y: ptr Copied): int {.noinline.} = f(x, y)

proc suspended(x: Copied; y: ptr Copied): int {.passive.} =
  y.a = 5
  result = x.a

proc runSuspended(y: ptr Copied) {.passive.} =
  echo "passive ", suspended(y[], y), " ", suspended(Copied(a: 1, b: 2), y)

proc main =
  var c = Copied(a: 1, b: 2)
  echo "type ", onType(c, addr c)
  c.a = 1
  echo "proc type ", viaProcType(onType, c, addr c)
  c.a = 1
  echo "byref param ", byrefOverType(c, addr c)
  c.a = 3
  runSuspended(addr c)
  var p = Plain(a: 1, b: 2)
  echo "param ", onParam(p, addr p)
  var r = Referred(a: 1, b: 2)
  echo "bycopy param, byref type ", paramOverByref(r, addr r)
  var i = Imported(a: 1, b: 2)
  echo "imported ", importedProc(i, addr i)
  let k = KeyEvent(pos: [3, 4], mods: {'a'}, key: 7)
  echo "derived ", total(k)

main()
