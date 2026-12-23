# Destroyed through a `ref` to its `bycopy` base, a derived object reaches its
# hook whole.
import std/syncio

type
  Res = object
    id: int
  Node {.inheritable, bycopy.} = object
    a: int
  Leaf = object of Node
    r: Res
  Hooked {.inheritable.} = object # `bycopy` on the parameter of its hook
    a: int
  HookedLeaf = object of Hooked
    r: Res

proc `=destroy`(x: Res) =
  if x.id != 0: echo "destroy ", x.id
proc `=wasMoved`(x: var Res) = x.id = 0

proc `=destroy`(x {.bycopy.}: Hooked) = echo "hooked ", x.a
proc `=wasMoved`(x: var Hooked) = x.a = 0

proc leaf(): ref Node {.noinline.} = (ref Leaf)(a: 1, r: Res(id: 7))
proc hookedLeaf(): ref Hooked {.noinline.} = (ref HookedLeaf)(a: 2, r: Res(id: 8))

proc throughRef =
  let n = leaf()
  let h = hookedLeaf()
  echo n.a, " ", h.a

throughRef()
