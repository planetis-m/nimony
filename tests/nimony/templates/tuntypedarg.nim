import std/syncio

type Reader = object
  p, eof: int

template useCpuRegisters(body: untyped) {.untyped.} =
  var p {.inject.} = r.p
  let eof {.inject.} = r.eof
  body
  r.p = p # store back

proc doReader(r: var Reader) =
  useCpuRegisters:
    while p < eof:
      echo p + 1
      inc p
  echo "final p: ", r.p

block:
  var r = Reader(p: 0, eof: 5)
  doReader(r)

# bug #1305

proc bar(x: int) = echo 1234

template foo(rune: untyped): untyped {.untyped.} =
  rune(12)

proc bar(x: string) =
  foo(bar)

bar("123")

# `x.each` is `each(x)`: the `untyped` parameter gets `x` unchecked
iterator split(s: string): string = yield "iter"
proc split(s: string): seq[string] = @["proc"]
template each(x: untyped) =
  for y in x: echo y
each("a b".split)
"a b".split.each
template `each=`(x: untyped; v: int) =
  for y in x: echo y, v
"a b".split.each = 1

# llms#337: an argument bound to an `untyped` formal is checked only where the
# template expands it; checking a copy too left that copy's `seq` instances behind
template declare(body: untyped) = body
declare:
  type
    Node = ref object
      kids: seq[Node]
  proc many(n: Node): seq[Node] = @[n, n]
echo many(Node(kids: @[])).len

template declareAfter(x: int; body: untyped) = body
declareAfter 1:
  type Leaf = ref object
    leaves: seq[Leaf]
echo Leaf(leaves: @[]).leaves.len
