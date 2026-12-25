import mfieldvisdecl

mkGeneric(getGen)
proc viaGen*[T](x: T): T = getGen(initGen(x))

type Own* = object
  secret: int
proc initOwn*(x: int): Own = Own(secret: x)
mkWrap(wrap)
