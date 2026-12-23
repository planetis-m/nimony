# A C function that takes an inheritable struct by value.
import std/syncio

{.emit: """
typedef struct { long long a, b; } tib_pair;
long long tib_sum(tib_pair x) { return x.a + x.b; }
""".}

type Pair {.importc: "tib_pair", nodecl, inheritable, pure.} = object
  a, b: int64

proc sum(x {.bycopy.}: Pair): int64 {.importc: "tib_sum", nodecl.}

echo sum(Pair(a: 1, b: 2))
