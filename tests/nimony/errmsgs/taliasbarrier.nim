# What is known about a shared variable holds until the next barrier that
# does not name it (doc/language.md, "Aliasing").
{.feature: "assumeSync".}

var gLen = 0
type Digit = range[0..9]

func use(d: Digit): int = int(d)

proc clobber() = gLen = 1000

proc viaGlobal(): int =
  result = 0
  if gLen >= 0 and gLen < 10:
    clobber()               # a barrier: `gLen` is a global
    result = use(gLen)

proc viaCopy(): int =
  result = 0
  let n = gLen
  if n >= 0 and n < 10:
    clobber()
    result = use(n)         # fine: `n` is owned

proc viaVar(v, w: var int): int =
  result = 0
  if v >= 0 and v < 10:
    w = 1000                # a store to a `var` parameter is a barrier
    result = use(v)

proc viaVarNamed(v: var int): int =
  result = 0
  if v >= 0 and v < 10:
    v = 5                   # fine: the barrier names `v`
    result = use(v)

proc viaAddr(): int =
  var x = 3
  let p = addr x
  result = 0
  if x >= 0 and x < 10:
    clobber()               # `x` has its address taken: shared
    result = use(x)
  discard p

proc ownedLocal(): int =
  var x = 3
  result = 0
  if x >= 0 and x < 10:
    clobber()
    result = use(x)         # fine: nothing but a write to `x` changes it

proc inLoop(v: var int): int =
  result = 0
  if v >= 0 and v < 10:
    for i in 0 ..< 3:
      result = result + use(v)
      clobber()             # a barrier in the body is one before each iteration

iterator viaYield(v: var int): int =
  if v >= 0 and v < 10:
    yield 0                 # the caller's loop body runs here: a barrier
    yield use(v)

iterator yieldInLoop(v: var int): int =
  if v >= 0 and v < 10:
    while true:
      yield use(v)          # a `yield` in the body is one before each iteration

iterator ownedAcrossYield(v: var int): int =
  let n = v
  if n >= 0 and n < 10:
    yield 0
    yield use(n)            # fine: the loop body cannot write `n`

discard viaGlobal() + viaCopy() + ownedLocal() + viaAddr()
var g = 3
for x in viaYield(g): discard x
for x in yieldInLoop(g): discard x
for x in ownedAcrossYield(g): discard x

# A `=destroy` that is a `proc` may write any shared variable, the assigned
# one included.
type
  Handle = object
    x: int
  Slot = object
    h: Handle
    n: int
var gSlot = Slot(n: 3)
proc `=wasMoved`(h: var Handle) = h.x = 0
proc `=destroy`(h: Handle) = gSlot.n = 1000
func consume(h: sink Handle) = discard
func reset(h: var Handle) = h = Handle(x: 2)

proc viaStore(): int =
  result = 0
  if gSlot.n >= 0 and gSlot.n < 10:
    gSlot.h = Handle(x: 1)  # a barrier: destroys the old value
    result = use(gSlot.n)

proc viaStoreInLoop(): int =
  result = 0
  if gSlot.n >= 0 and gSlot.n < 10:
    for i in 0 ..< 3:
      result = result + use(gSlot.n)
      gSlot.h = Handle(x: 1)

proc viaSink(): int =
  result = 0
  if gLen >= 0 and gLen < 10:
    consume(Handle(x: 1))   # a barrier: the `func` destroys its parameter
    result = use(gLen)

proc viaFuncVar(): int =
  var h = Handle(x: 1)
  result = 0
  if gLen >= 0 and gLen < 10:
    reset(h)                # a barrier: the `func` may destroy what `h` held
    result = use(gLen)

func resetAll(hs: var openArray[Handle]) = hs[0] = Handle(x: 2)

proc viaView(): int =
  var hs = [Handle(x: 1), Handle(x: 2)]
  result = 0
  if gLen >= 0 and gLen < 10:
    resetAll(hs)            # a barrier: ... or what is behind a view
    result = use(gLen)

proc viaClosure(): int =
  let h = Handle(x: 1)
  var f = proc (): int {.closure.} = h.x
  result = 0
  if gLen >= 0 and gLen < 10:
    f = proc (): int {.closure.} = 0  # a barrier: the environment holds `h`
    result = use(gLen)
  result = result + f()

type Boxed = object
  h: Handle
  s: string

proc viaExplicit(): int {.nodestroy.} =
  result = 0
  if gLen >= 0 and gLen < 10:
    block:
      let b = Boxed(h: Handle(x: 1), s: "a")
      `=destroy`(b)         # a barrier, although the compiler generates it
    result = use(gLen)

proc viaExplicitInLoop(): int {.nodestroy.} =
  result = 0
  if gLen >= 0 and gLen < 10:
    for i in 0 ..< 2:
      result = use(gLen)
      let b = Boxed(h: Handle(x: 1), s: "a")
      `=destroy`(b)

proc viaExplicitSink(): int =
  var b = Boxed(h: Handle(x: 1), s: "a")
  result = 0
  if gLen >= 0 and gLen < 10:
    `=sink`(b, Boxed(h: Handle(x: 2), s: "b"))
    result = use(gLen)

proc viaExplicitSeq(): int {.nodestroy.} =
  let hs = @[Handle(x: 1)]
  result = 0
  if gLen >= 0 and gLen < 10:
    `=destroy`(hs)          # `seq` has a `func`, its elements do not
    result = use(gLen)

discard viaStore() + viaStoreInLoop() + viaSink() + viaFuncVar() + viaView() +
  viaClosure() + viaExplicit() + viaExplicitInLoop() + viaExplicitSink() +
  viaExplicitSeq()

# So may a `=copy` or `=dup` that is a `proc`.
type
  Shared = object
    x: int
  Keeper = object
    s: Shared
proc `=wasMoved`(s: var Shared) = s.x = 0
func `=destroy`(s: Shared) = discard
proc `=copy`(dest: var Shared; src: Shared) =
  dest.x = src.x
  gLen = 1000
proc `=dup`(src: Shared): Shared =
  result = Shared(x: src.x)
  gLen = 1000

proc viaCopyHook(): int =
  let a = Shared(x: 1)
  var b = Shared(x: 2)
  result = 0
  if gLen >= 0 and gLen < 10:
    b = a                   # a barrier: `a` is copied
    result = use(gLen)
  result = result + a.x + b.x

proc viaDupInLoop(): int =
  let a = Shared(x: 1)
  result = 0
  if gLen >= 0 and gLen < 10:
    for i in 0 ..< 3:
      result = result + use(gLen)
      let b = a
      result = result + b.x
  result = result + a.x

proc viaConstructor(): int =
  let a = Shared(x: 1)
  result = 0
  if gLen >= 0 and gLen < 10:
    let k = Keeper(s: a)    # a barrier: so is a constructor's element
    result = use(gLen) + k.s.x
  result = result + a.x

func take(s: sink Shared; d: Digit): int = s.x + int(d)

proc viaSinkCopy(): int =
  let a = Shared(x: 1)
  result = 0
  if gLen >= 0 and gLen < 10:
    result = take(a, gLen)  # `a` is copied before `gLen` is read
  result = result + a.x

func takeLast(d: Digit; s: sink Shared): int = s.x + int(d)

proc viaLaterSinkCopy(): int =
  let a = Shared(x: 1)
  result = 0
  if gLen >= 0 and gLen < 10:
    result = takeLast(gLen, a) # so is an `a` that comes after it
  result = result + a.x

proc viaExplicitDup(): int =
  let k = Keeper(s: Shared(x: 1))
  result = 0
  if gLen >= 0 and gLen < 10:
    let l = `=dup`(k)
    result = use(gLen) + l.s.x

proc viaExplicitCopy(): int =
  let k = Keeper(s: Shared(x: 1))
  var l = Keeper(s: Shared(x: 2))
  result = 0
  if gLen >= 0 and gLen < 10:
    `=copy`(l, k)
    result = use(gLen) + l.s.x

type
  Moved = object
    x: int
proc `=wasMoved`(m: var Moved) =
  m.x = 0
  gLen = 1000
func `=destroy`(m: Moved) = discard

proc viaMove(): int =
  var a = Moved(x: 1)
  result = 0
  if gLen >= 0 and gLen < 10:
    let b = a               # a barrier: `a` is moved
    result = use(gLen) + b.x

discard viaCopyHook() + viaDupInLoop() + viaConstructor() + viaSinkCopy() +
  viaMove() + viaLaterSinkCopy() + viaExplicitDup() + viaExplicitCopy()
