# A template parameter after a `varargs` slot gets the argument after the
# slot (llms#824).
import std/syncio

template untypedTail(xs: varargs[untyped]; last: int) =
  for x in unpack():
    echo "untyped ", x
  echo "last ", last

template typedTail(xs: varargs[typed]; last: int) =
  for x in unpack():
    echo "typed ", x
  echo "last ", last

template intTail(xs: varargs[int]; last: float) =
  for x in unpack():
    echo "int ", x
  echo "last ", last

untypedTail(1, 2, 3)
untypedTail(1, 2, last = 3)
typedTail("a", 'b', 4)
intTail(1, 2, 3.5)
intTail(last = 0.5)

# A converter for another parameter leaves the slot alone (llms#1235).
template afterView(r: openArray[int]; xs: varargs[untyped]) =
  for x in unpack(): echo x
  echo r.len
afterView([5], "p", "q")
type Text = object
  len: int
converter toText(x: string): Text = Text(len: x.len)
template typedAfter(r: Text; xs: varargs[typed]) =
  for x in unpack(): echo x
  echo "text ", r.len
typedAfter("abc", 'p', 2)
template untypedBefore(xs: varargs[untyped]; r: Text) =
  for x in unpack(): echo x
  echo "text ", r.len
untypedBefore("p", 'q', "abcd")
untypedBefore("p", r = "ab")

# A `varargs[untyped]` parameter as a tuple element of a checked template (llms#400).
template pairWith(xs: varargs[untyped]): untyped = (xs, 1)
echo pairWith(5)[0]

# ... as a set and an array element (llms#904).
template setWith(xs: varargs[untyped]): untyped = {xs, 'c'}
echo 'a' in setWith('a')
template arrayWith(xs: varargs[untyped]): untyped = [xs, 1]
echo arrayWith(5)[0]
