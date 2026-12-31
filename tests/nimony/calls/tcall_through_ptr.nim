# A call through a `ptr`/`ref` to a proc type that a `var` or `lent` location holds.
import std/syncio

type
  Fn = proc (x: int): int {.nimcall.}
  VarFn = proc (x: var int): var int {.nimcall.}
  FnRef = ref proc (x: int): int {.nimcall.}
  Closure = proc (x: int): int {.closure.}
  Holder = object
    p: ptr Fn
  Node = ref object of RootObj
  Sub = ref object of Node

proc dbl(x: int): int {.nimcall.} = x * 2
proc same(x: var int): var int {.nimcall.} = x
proc times(k: int): Closure =
  result = proc (x: int): int {.closure.} = x * k

proc viaVar(p: var ptr Fn): int = p[](4)
proc viaVarPtrPtr(p: var ptr ptr Fn): int = p[][](5)
proc held(h: Holder): lent (ptr Fn) = h.p
proc forwarded(x: var int; p: var ptr VarFn): var int = p[](x)
proc viaRef(s: seq[FnRef]): int = s[0][](4)
proc isSub(p: var ptr Node): bool = p[] of Sub

proc main =
  var fn: Fn = dbl
  var p = addr fn
  let s = @[p]
  echo s[0][](4)
  echo viaVar(p)
  echo held(Holder(p: p))[](6)
  var pp = addr p
  echo viaVarPtrPtr(pp)
  for q in s: echo q[](7)

  var varFn: VarFn = same
  var pv = addr varFn
  var a = 1
  forwarded(a, pv) = 9
  echo a

  var c = times(3)
  let cs = @[addr c]
  echo cs[0][](5)

  # compiling this checks the lifted hooks of a `ref` to a not nil proc
  var refs: seq[FnRef] = @[]
  if refs.len > 0: echo viaRef(refs)

  var n = Node(Sub())
  var pn = addr n
  echo isSub(pn)

main()
