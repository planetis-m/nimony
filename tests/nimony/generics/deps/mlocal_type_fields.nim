# Generics whose bodies declare types with private fields; instantiated from
# tlocal_type_fields, so each instance names those types in that module.

proc objField*[T](v: T): int =
  type
    O = object
      k: int
    R = object
      x: T
      o: O
  var r = R(x: v, o: O(k: 3))
  inc r.o.k
  result = r.o.k

proc refField*[T](v: T): int =
  type R = ref object
    k: int
    x: T
  var r = R(k: 4, x: v)
  r.k = 5
  result = r.k

proc blockField*[T](v: T): int =
  block:
    type N = object
      k: int
      t: T
    var n = N(k: 6, t: v)
    result = n.k

proc localGenericField*[T](v: T): int =
  type H[U] = object
    u: U
    t: T
  var h = H[int](u: 7, t: v)
  result = h.u

proc inheritedField*[T](v: T): int =
  type
    P = object of RootObj
      k: int
    C = object of P
      t: T
  var c = C(k: 8, t: v)
  result = c.k

proc localProcField*[T](v: T): int =
  type L = object
    k: int
    t: T
  proc get(l: L): int = l.k
  result = get(L(k: 9, t: v))

iterator iterField*[T](v: T): int =
  type I = object
    k: int
    t: T
  var i = I(k: 10, t: v)
  yield i.k

template tmplField*(v: int): int =
  type TL = object
    k: int
  var tl = TL(k: v)
  tl.k
