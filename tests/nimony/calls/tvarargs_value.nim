import std/syncio

# The value of a `varargs[int]` parameter is an `openArray[int]`.

proc f(xs: varargs[int]) =
  let a = [xs, xs]
  echo a.len, " ", a[1].len
  let b = [xs, [7, 8, 9].toOpenArray(0, 1)]
  echo b.len, " ", b[1].len
  let c = case xs.len
    of 0: xs
    of 1: [5, 6].toOpenArray(0, 1)
    else: xs
  echo c.len

f()
f(1)
f(1, 2, 3)

# an array literal converts to it
proc g(xs: varargs[int]) =
  let a = [xs, [9, 8, 7]]
  echo a[0].len, " ", a[1].len

g()
g(4, 5)

# a parameter with a default value is still a slot
let three = [4, 5, 6]
proc defaultArray(xs: varargs[int] = toOpenArray(three)) = echo xs.len
defaultArray(1, 2)
defaultArray(7)
proc defaultElem(xs: varargs[int] = 5) = echo xs.len
defaultElem(1, 2)
proc defaultConv(sep: string; xs: varargs[string, `$`] = toOpenArray(["a"])) =
  echo xs.len, sep, xs[1]
defaultConv(",", 1, 2)
proc defaultGeneric[T](x: T; xs: varargs[int] = 5) = echo xs.len
defaultGeneric("g", 1, 2)
template defaultTempl(xs: varargs[int] = 5) =
  for x in unpack(): echo x
defaultTempl(8, 9)
