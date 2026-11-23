# A closure must not capture a view: it could outlive the borrowed location.
import std/syncio

var cbs: seq[proc () {.closure.}] = @[]
for id in ["a", "b", "c"]: # `items` yields `var string`
  cbs.add proc () {.closure.} = echo id

type Node = ref object
  data: int
proc useVar(n: var Node): int =
  let p = proc (): int {.closure.} = n.data
  result = p()

proc escape(x: var int): proc () {.closure.} =
  result = proc () {.closure.} = echo x

proc views(a: lent string; b: out int; c: openArray[int]; d: varargs[int]) =
  b = 0
  let p = proc () {.closure.} = echo a, b, c.len, d.len
  p()
