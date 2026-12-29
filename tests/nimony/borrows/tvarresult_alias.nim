# Two elements of one container and two fields of one element are separate
# locations.

import std/[assertions, tables]

type
  P = object
    a, b: string
    kids: seq[string]
  Tree = ref object
    items: seq[P]

proc two(x, y: var string) =
  x.add y
  y.add "!"

proc elements(s: var seq[P]; v: var openArray[P]; t: Tree; i: int) =
  two(s[i].a, s[i].b)
  two(v[i].a, v[i].b)
  two(s[0].a, s[1].a)
  two(v[0].a, v[1].a)
  two(t.items[0].a, t.items[1].a)
  for k in s[i].kids: s[i].a.add k

var s = @[P(a: "a", b: "b", kids: @["k"]), P(a: "c")]
var v = @[P(a: "a", b: "b"), P(a: "c")]
let t = Tree(items: @[P(a: "a"), P(a: "c")])
elements(s, v, t, 0)
assert s[0].a == "abck" and s[0].b == "b!" and s[1].a == "c!"
assert v[0].a == "abc" and v[0].b == "b!" and v[1].a == "c!"
assert t.items[0].a == "ac" and t.items[1].a == "c!"

# What a `Table` returns may be any part of it: hand the element itself over.
proc both(p: var P) = two(p.a, p.b)

proc inTable {.raises.} =
  var tab = initTable[string, P]()
  tab["k"] = P(a: "a", b: "b")
  both(tab["k"])
  assert tab["k"].a == "ab"

try: inTable()
except: assert false
