import std/syncio

template foo(x: varargs[string, `$`]) =
  for e in unpack():
    echo e

type A = enum a0, a1, a2
type B = enum b0, b1, b2

foo(a0, b2)

proc p(x: openArray[int]) = echo "openArray"
proc p(x: varargs[int]) = echo "varargs"
proc q(x: openArray[int]) = p(x) # exact match only for `openArray`
q([1, 2])
p(1, 2)

type MyInt = distinct int
converter toMy(x: int): MyInt = MyInt(x)
proc r(y: MyInt; x: openArray[int]) = echo "openArray"
proc r(y: MyInt; x: varargs[int]) = echo "varargs"
proc q2(x: openArray[int]) = r(3, x) # `3` takes the converter retry
q2([1, 2])

# `conv` is applied to every element of the slot, whatever their types (llms#1233).
proc cv(x: int): int = x + 100
proc cv(x: string): int = x.len + 1000
proc show(xs: varargs[int, cv]) =
  for x in xs: echo x
template showAll(xs: varargs[int, cv]) =
  for x in unpack(): echo x
proc generic[T](x: T) = show(sizeof(x), 2) # converted once, not per instance
show(3, 4)
show("a", 4)
proc first(xs: varargs[int, cv]): int = xs[0]
show(first(5))
showAll(3, 4)
generic('c')
# an element that `conv` does not take stays as it is
type Node = object
  name: string
proc toNode(x: int): Node = Node(name: $x)
proc names(xs: varargs[Node, toNode]) =
  for x in xs: echo x.name
names(Node(name: "n"), 7)
names(Node(name: "n"))
# it does not change which overload is called
proc over(x: cstring) = echo "cstring"
proc over(xs: varargs[string, `$`]) = echo "slot"
over("s")
# a forwarded slot is no element, also when another argument needs a converter
type W = object
converter toW(x: string): W = W()
proc lenOf(x: W; ys: varargs[string, `$`]) = echo ys.len
proc forward(xs: varargs[string, `$`]) = lenOf("a", xs)
forward("p", "q")
