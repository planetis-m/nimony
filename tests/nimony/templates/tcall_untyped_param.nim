# A checked template calls its own `untyped` parameter: what it is, is known
# at the expansion.

import std / syncio

proc double(x: int): int = x * 2
proc triple(x: int): int = x * 3

template param(f: untyped) =
  echo f(4), " ", 4.f, " ", f(x = 5), " ", f(f(1))
param(double)

template local(f: untyped) =
  let g = f
  let h = g
  echo g(4), " ", 4.g(), " ", h(5)
local(double)

template unused(f: untyped) =
  echo f(4)

template typedParam(f: typed) = echo f(4)
typedParam(double)

template indexed(fs: untyped) =
  echo fs[1](4)
  for f in fs: echo f(1)
indexed([double, triple])

template nested(f: untyped) =
  proc inner(x: int): int = f(x) + 1
  echo inner(4)
  local(f)
nested(triple)

template conversion(T: untyped): untyped = T(4)
echo conversion(float)

# the parameter, not the routine of the same name
template sameName(double: untyped) = echo double(4)
sameName(triple)

# a local that cannot be called does not hide the routine
template sameNameLocal(x: untyped) =
  let double = x
  echo double(4), " ", 4.double, " ", double
sameNameLocal(3)

template callable(f: untyped): bool = compiles(f(4))
echo callable(double), " ", callable(5)
