# `val(r)` reads `r.n` through the `ref`, so the guard is no fact about it and
# the index keeps its run-time check (doc/language.md, "Aliasing").
import std/syncio
type R = ref object
  n: int
func val(r: R): int =
  result = 0
  result = r.n
proc wr(r: R) = r.n = 100000000
proc main(d: array[4, int]) =
  let r = R(n: 1)
  if val(r) >= 0 and val(r) < 4:
    wr(r)
    echo d[val(r)]
main([1, 2, 3, 4])
