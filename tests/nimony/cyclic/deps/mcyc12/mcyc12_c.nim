import ../mcyc12_a {.cyclic.} except unused

proc viaC*(n: int): int =
  if n == 0: result = 100
  else: result = viaA(n - 1) + 1
