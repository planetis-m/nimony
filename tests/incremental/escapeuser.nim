# Driver of the `escape-dep` phase (see `escapedep.nim`). Built with
# `-d:release`, so the induction-variable rewrite runs: it may hoist
# `addr lb.data[0]` out of the loop only while no pointer to `lb` outlives
# `keep(h, lb)`. Prints `777777 000000` while `keep` keeps nothing and
# `770000 007777` once it keeps `addr b`.
import std/syncio
import escapedep

proc main(n: int) {.noinline.} =
  var a = default(array[8, int])
  var c = default(array[8, int])
  var lb = Buf(data: cast[Arr](addr a), len: 8)
  var h = Holder(p: nil)
  keep(h, lb)
  var k = 10
  for i in 0 ..< n:
    lb.data[i] = 7
    k = k - 1
    if k == 8: rebind(h, cast[Arr](addr c))
  echo a[0], a[1], a[2], a[3], a[4], a[5], " ", c[0], c[1], c[2], c[3], c[4], c[5]

main(6)
