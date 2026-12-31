import ../mcyc12_a as a {.cyclic.}, ./mcyc12_c {.cyclic.}

proc viaB*(n: int): int =
  if n == 0: result = a.viaA(0)
  else: result = viaC(n - 1) + 10
