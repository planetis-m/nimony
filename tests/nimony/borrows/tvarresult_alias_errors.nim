# The result of a call may lie anywhere in the call's first argument, so it is
# compared with the other arguments like that argument.

import std/tables

type
  O = object
    s: seq[int]
    names: seq[string]
  Node = object
    name: string
    kids: seq[Node]
  Tree = object
    root: Node
  Shared = ref object
    name: string
    kids: seq[string]
  Grid = object
    d: seq[string]

proc theSeq(o: O): var seq[int] = o.s
proc elem(o: O): var int = o.s[0]
proc nth(t: Tree; i: int): var Node = t.root.kids[i]
func fromEnd(s: seq[string]; i: int): var string {.linear.} = s[s.len - 1 - i]
func part(t: Tree; i: int): var Node {.linear.} = t.root.kids[i]
func at(g: Grid; i: int; hint = 0): var string {.linear.} = g.d[i]

proc grow(x: var seq[int]; y: var int) = x.add y
proc refill(a: var Node; b: string) = a = Node(name: b)
proc replace(x: var string; y: string) = x = y
proc two(x, y: var string) = x.add y
proc show(x: string; n: int) = discard
proc wipe(x: var Node): int =
  x = Node()
  result = 1
proc clear(x: var seq[string]): int =
  x.shrink 0
  result = 1
proc clear(x: var string): int =
  x = ""
  result = 1

proc results(o: var O; t: var Tree) =
  grow(theSeq(o), elem(o))
  refill t.root, nth(t, 0).name

proc elements(s: var seq[string]; v: var openArray[string]; i, j: int) =
  replace s[0], s[0]
  swap(s[i], s[j])
  swap(v[i], v[j])
  s[i].add s[j]

proc accessors(s: var seq[string]; t: var Tree; g: var Grid) =
  two(s[0], fromEnd(s, 1))
  two(t.root.name, part(t, 0).name)
  show(g.at(0, 1), clear(g.at(0, 2))) # the key is the first argument only

proc held(t: var Tree) =
  for k in nth(t, 0).kids: t.root = Node()

# distinct elements can hold the same pointer
proc behindRef(s: var seq[Shared]) =
  two(s[0].name, s[1].name)
  show(s[0].kids[0], clear(s[1].kids))
# ... and one container can lie in an element of another one
proc nestedContainers(p: var seq[ptr Node]) =
  show(p[1].kids[1].name, wipe(p[0].kids[0]))

proc inTable(t: var Table[string, Node]) {.raises.} =
  replace t["a"].name, t["b"].kids[0].name
