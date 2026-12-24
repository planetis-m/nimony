# `{.varargs.}` on a macro (llms#807): `unpack()` is a `NimNode` with the
# surplus arguments as children.
{.feature: "typedVarargs".}
import std/[syncio, macros]
import deps/mvarargsmacro

macro unused(x: int): untyped {.varargs.} = result = newEmptyNode()

macro count(): untyped {.varargs.} = newIntLitNode(unpack().len)
echo count(), " ", count(1), " ", count(1, 2)

macro show(x: untyped): untyped {.varargs: untyped.} =
  result = newStmtList()
  for a in unpack(): result.add newCall("echo", x, a)
show("x", 1, "a")
show("nothing")

macro with(arg: typed): untyped {.varargs.} =
  result = newStmtList()
  for c in unpack():
    var call = newCall(c[0], arg)
    for i in 1 ..< c.len: call.add c[i]
    result.add call
var s: seq[int] = @[]
with s, add(1), add(2)
echo s.len

macro last(): untyped {.varargs.} = unpack()[^1]
last 1:
  echo "body"

# an `unpack` that is not the macro's own keeps its meaning
macro nestedSlot(): untyped {.varargs.} =
  template each(): int {.varargs.} =
    var s = 0
    for a in unpack(): s += a
    s
  newIntLitNode(each(10, 20) + unpack().len)
echo nestedSlot(1, 2, 3)

macro nestedNoSlot(): untyped {.varargs.} =
  template total(): int = unpack().len
  newIntLitNode(total())
echo nestedNoSlot(1, 2, 3)

macro ownUnpack(): untyped {.varargs.} =
  proc unpack(): NimNode = newIntLitNode(7)
  newCall("echo", unpack())
ownUnpack(1)

macro nestedClosure(): untyped {.varargs.} =
  proc len2(): int {.closure.} = unpack().len
  newIntLitNode(len2())
echo nestedClosure(1, 2)

# a declared `varargs` parameter is a `NimNode` too (nimony#3064)
macro middle(a: untyped; xs: varargs[untyped]; z: untyped): untyped =
  newCall("echo", a, newIntLitNode(xs.len), z)
middle(1, 2, 3, 4)
middle(1, 4)

macro nestedProc(): untyped =
  proc howMany(xs: varargs[int]): int = xs.len
  newIntLitNode(howMany(1, 2))
echo nestedProc()

imported "i", 5, 6
