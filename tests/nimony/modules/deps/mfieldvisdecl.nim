type
  Obj* = object
    priv: int
  Gen*[T] = object
    gpriv: T
  Base* = object of RootObj
    bpriv: int
  View* = object
    v*: int

proc initBase*(x: int): Base = Base(bpriv: x)
proc initGen*[T](x: T): Gen[T] = Gen[T](gpriv: x)

template mkInit*(name: untyped) {.untyped.} =
  proc name(x: int): Obj = Obj(priv: x)
template mkGet*(name: untyped) {.untyped.} =
  proc name(o: Obj): int = o.priv
template mkSet*(name: untyped) {.untyped.} =
  proc name(o: var Obj; x: int) = o.priv = x
template mkFunc*(name: untyped) {.untyped.} =
  func name(o: Obj): int = o.priv
template mkIter*(name: untyped) {.untyped.} =
  iterator name(o: Obj): int = yield o.priv
template mkMethod*(name: untyped) {.untyped.} =
  method name(o: Base): int = o.bpriv
template mkConv*(name: untyped) {.untyped.} =
  converter name(o: Obj): View = View(v: o.priv)
template mkNested*(name: untyped) {.untyped.} =
  proc name(o: Obj): int =
    proc inner(p: Obj): int = p.priv
    let f = proc (p: Obj): int = p.priv
    result = inner(o) + f(o)
template mkGeneric*(name: untyped) {.untyped.} =
  proc name[T](g: Gen[T]): T = g.gpriv
template mkDirty*() {.untyped, dirty.} =
  proc dirtyGet(o: Obj): int = o.priv

# The declared proc also belongs to the calling module, as the type does.
template mkType*(T, get: untyped) {.untyped.} =
  type T = object
    own: int
  proc get(x: T; o: Obj): int = x.own + o.priv

# An access of this module's template, through frames of another module.
template peek*(o: untyped): untyped {.untyped.} = o.secret
template mkWrap*(name: untyped) {.untyped.} =
  template name*(body: untyped): untyped {.untyped.} = body
template mkExpr*(name, e: untyped) {.untyped.} =
  proc name(o {.inject.}: Obj): int = e

# Accessors of the same names: a declared proc means the fields, as code of
# this module does, and does not fall back to the accessors.
type Sized* = object
  len, val: int
proc initSized*(x: int): Sized = Sized(len: x, val: x)
proc len*(o: Sized): int = o.len + 100
proc val*(o: Sized): int = o.val
proc `val=`*(o: var Sized; v: int) = o.val = v * 10
template mkLen*(name: untyped) {.untyped.} =
  proc name(o: Sized): int = o.len
template mkSetV*(name: untyped) {.untyped.} =
  proc name(o: var Sized; v: int) = o.val = v
