import std/syncio
import deps/mvarargs_base

type
  B = ref object of A

method plain(a: B; xs: varargs[int]) = echo "B.plain ", xs.len
method middle(a: B; xs: varargs[string]; k: int) = echo "B.middle ", xs.len, " ", k

let a: A = B()
a.plain(1, 2)
a.plain()
a.middle("x", "y", 3)

# the conversion tells two methods apart (llms#1297, k2.nim)
type Node = object
  s: string

proc fromStr(x: string): Node = Node(s: "s" & x)
proc fromInt(x: int): Node = Node(s: "i" & $x)

type
  C = ref object of RootObj
  D = ref object of C

method m(c: C; xs: varargs[Node, fromStr]) {.base.} = echo "C str ", xs[0].s
method m(c: C; xs: varargs[Node, fromInt]) {.base.} = echo "C int ", xs[0].s
method m(c: D; xs: varargs[Node, fromStr]) = echo "D str ", xs[0].s
method m(c: D; xs: varargs[Node, fromInt]) = echo "D int ", xs[0].s

let c: C = D()
c.m("x")
c.m(1)

# a parameter whose type is a proc type with a `varargs`
proc count(xs: varargs[int]): int = xs.len
method callback(a: B; f: proc (xs: varargs[int]): int {.nimcall.}) = echo "B.callback ", f(1, 2)
a.callback(count)
