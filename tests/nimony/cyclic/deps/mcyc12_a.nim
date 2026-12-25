import mcyc12/[mcyc12_b {.cyclic.}, mcyc12_p]
from mcyc12/mcyc12_c as c {.cyclic.} import nil

# a -> b -> c -> a
proc viaA*(n: int): int =
  if n == 0: result = c.viaC(0)
  else: result = viaB(n - 1) + plainP()
