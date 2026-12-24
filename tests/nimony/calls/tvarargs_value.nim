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
