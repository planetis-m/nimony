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

# the conversion tells two methods apart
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

# also when the name is the same: `n` for `F` sees one `to`, the second `n` for
# `E` sees two
type
  E = ref object of RootObj
  F = ref object of E

proc to(x: string): Node = Node(s: "s" & x)
method n(e: E; xs: varargs[Node, to]) {.base.} = echo "E str ", xs[0].s
method n(e: F; xs: varargs[Node, to]) = echo "F str ", xs[0].s
proc to(x: int): Node = Node(s: "i" & $x)
method n(e: E; xs: varargs[Node, to]) {.base.} = echo "E both ", xs[0].s

let e: E = F()
e.n(1)
