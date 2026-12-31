# A hook written as a `func` is `.noSideEffect`, so the `=destroy` of `r` is
# no barrier: what is known about the `var` parameter `x` survives it and
# proves `needsPos`'s contract. With a `proc` hook this does not compile.

{.feature: "staticContracts".}

type
  Res = object
    p: nil ptr int

func `=destroy`(r: Res) =
  if r.p != nil: dealloc(r.p)
func `=wasMoved`(r: var Res) = r.p = nil

func needsPos(x: int) {.requires: x > 0.} = discard

func use(x: var int) =
  if x > 0:
    block:
      var r = Res(p: nil)
      discard r
    needsPos(x)

var a = 1
use(a)

# The hook the compiler makes for `Pair` is a `proc`, but only runs `func`s.
type
  Pair = object
    r: Res
    s: string

func give(p: sink Pair) = discard

proc useLifted(x: var int) =
  var p = Pair(s: "a")
  if x > 0:
    p = Pair(s: "b")
    give(Pair(s: "c"))
    block:
      var q = Pair(s: "d")
      q.s.add "e"
    needsPos(x)

useLifted(a)

# No hook destroys what a plain `ptr` leads to.
type
  Loud = object
    x: int
  Peek = object
    p: nil ptr Loud
    s: string
proc `=destroy`(d: Loud) = discard
proc `=wasMoved`(d: var Loud) = d.x = 0

proc usePtrField(x: var int) =
  var p = Peek(s: "a")
  if x > 0:
    p = Peek(s: "b")
    needsPos(x)

usePtrField(a)

# The scan of a loop or `try` body ahead of its analysis does not look into a
# template or a generic: only what they expand to runs.
proc scanned(s: string): int {.raises.} =
  result = 0
  var x = ""
  while result < 3:
    template put(q: untyped) =
      let t = q
      x = t
    proc wrap[T](v: T): (T, int) = result = (v, 1)
    put(s & "a")
    result = result + wrap(x)[1]
  try:
    template put(q: untyped) = x = q
    put(s)
  except:
    result = 0

try: discard scanned("x")
except: discard

# No hook runs for the assignments of a `.nodestroy` routine.
type Stack = object
  data: array[4, Loud]
  len: int
func replaceTop(s: var Stack; x: sink Loud) {.nodestroy.} =
  if s.len > 0 and s.len <= 4:
    s.data[0] = x
    s.data[s.len-1] = Loud(x: 1)
var st = Stack(len: 1)
replaceTop st, Loud(x: 2)

# An object of an inheritable type that is a value is of that very type.
type Base = object of RootObj
  n: int
func grow(s: var seq[Base]) = s.add Base(n: 1)
proc useBase(x: var int; b: Base) =
  var cur = b
  var s: seq[Base] = @[]
  if x > 0:
    cur = Base(n: 4)
    grow s
    needsPos(x)
useBase(a, Base(n: 1))

type Derived = object of Base
func setDerived(d: var Derived) = d.n = 2
proc setFirst(s: var seq[Derived]) =
  if s.len > 0:
    setDerived(s[0])
    needsPos(s.len)
var ds = @[Derived(n: 1)]
setFirst(ds)

type Copied = object
  x: int
proc `=wasMoved`(c: var Copied) = c.x = 0
func `=destroy`(c: Copied) = discard
proc `=copy`(dest: var Copied; src: Copied) = dest.x = src.x

var cs = @[Copied(x: 1), Copied(x: 2)]
if cs.len > 0:
  discard cs.pop() # keeps its `ensures: s.len == old(s.len) - 1`

proc keep(x: Copied; n: var int) {.nodestroy.} =
  var xs: seq[Copied] = @[]
  if n > 0:
    xs.add x # a bitwise copy
    needsPos(n)
  `=destroy`(xs)
keep(Copied(x: 1), a)
