# `{.packed.}` covers the fields of a `case` branch: size, field addresses and calls
# to C agree with a packed C struct.
import std/syncio
{.build("C", "tpacked_variant.c").}

type
  Point = object
    id: int32
    c: char
  Node {.packed, bycopy.} = object
    head: char
    case k: bool
    of true:
      c: char
      x: int64
    of false:
      y: int32
  Item {.packed, bycopy.} = object
    case k: int64
    of 1: p: Point
    else: y: int32

proc nodeSize(): cint {.importc, cdecl.}
proc nodeX(v: ptr Node): int64 {.importc, cdecl.}
proc takeNode(v: Node): int64 {.importc, cdecl.}
proc retNode(x: int64): Node {.importc, cdecl.}
proc takeItem(v: Item): cint {.importc, cdecl.}
proc retItem(y: cint): Item {.importc, cdecl.}

proc makeNode(x: int64): Node {.noinline.} = Node(head: 'h', k: true, c: 'c', x: x)

const fixed = Node(head: 'f', k: true, c: 'd', x: 9)
var node = makeNode(70001)
echo sizeof(Node), " ", nodeSize(), " ", sizeof(Item)
echo node.x, " ", nodeX(addr node), " ", takeNode(node), " ", retNode(70002).x
echo fixed.head, fixed.c, fixed.x
echo takeItem(Item(k: 2, y: 70003)), " ", retItem(70004).y
