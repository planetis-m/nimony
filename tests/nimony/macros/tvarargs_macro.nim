# A `varargs[...]` parameter of a macro is a `NimNode` with the arguments as
# children (llms#879, nimony#3064).
import std/[syncio, macros]
import deps/mvarargsmacro

macro middle(a: untyped; xs: varargs[untyped]; z: untyped): untyped =
  result = newCall("echo", a, newIntLitNode(xs.len))
  for x in xs: result.add x
  result.add z
middle(1, 4)
middle(1, 2, 3, 4)

macro first(xs: varargs[int]): untyped = xs[0]
echo first(1, 2)

macro with(arg: typed; calls: varargs[untyped]): untyped =
  result = newStmtList()
  for c in calls:
    var call = newCall(c[0], arg)
    for i in 1 ..< c.len: call.add c[i]
    result.add call
var s: seq[int] = @[]
with s, add(1), add(2)
echo s.len

imported "i", 5, 6

# a bare `varargs` need not be the last parameter of a macro
macro bare(xs: varargs; last: int): untyped = newIntLitNode(xs.len * 10 + last.intVal.int)
echo bare(1, 2, 3)
