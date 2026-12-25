proc f(xs: varargs[int]) =
  let a = [xs, 9]
  let b = if xs.len > 0: xs else: 9

f(3, 4)
