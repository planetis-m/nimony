# In a call, overload resolution picks the candidate of an ambiguous name, also
# when the name is the receiver of a dot call or stands in parentheses.
import std/syncio
import deps/mimportshadow

type
  E = enum fa, fb
  F = enum fc, fb

proc take(k: E) = echo "take ", ord(k)
proc take(k: E; n: int) = echo "take ", ord(k), " ", n

fb.take
fb.take()
fb.take(3)
take((fb))
take(k = ((fb)))
(fb).take 4

let x = E.fb
echo x == (fb)

proc `[]`(k: E; n: int): int = ord(k) + n
echo (fb)[3]

proc inGeneric[T](n: T) =
  fb.take(5)
  take((fb), 5)
inGeneric("")

# an overloaded routine
proc g(x: int): int = x
proc g(x: string): int = x.len
proc h(f: proc (x: int): int {.nimcall.}) = echo "h ", f(4)
proc hc(f: proc (x: int): int {.closure.}) = echo "hc ", f(4)

g.h
h((g))
g.hc
hc((g))
echo (g)("abc")

# nothing in the call decides: the nearest declaration wins
type Local = enum blue, black, red
echo red.ord, " ", ord((red))
