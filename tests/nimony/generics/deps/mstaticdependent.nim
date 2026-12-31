type Tagged*[T; N: static[T]] = object
  x*: T
proc tag*[T; N: static[T]](t: Tagged[T, N]): T = N
proc sevens*(): Tagged[int, 7] = Tagged[int, 7](x: 1)
