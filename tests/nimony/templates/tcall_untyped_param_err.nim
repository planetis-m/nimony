import std / syncio

proc double(x: int): int = x * 2

template param(f: untyped) =
  echo f(4)
template local(f: untyped) =
  let g = f
  echo g(4)
template wrongArg(f: untyped) =
  echo f("s")
# the expansion would pass the first of `args` only
template passVarargs(f: untyped; args: varargs[untyped]) =
  echo f(args)
template passVarargsLocal(f: untyped; args: varargs[int]) =
  let g = f
  echo g(args)

param(3)
param(nosuch)
local(3)
wrongArg(double)
