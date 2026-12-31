# See phase 17b of `src/hastur/incrementaltests.nim`.
import std/syncio, evalbodydep, evalbodymid
func viaLocal(): int = evalBody() + 1
const
  direct = evalBody()
  helper = viaLocal()
  third = viaMid()
  checked = compiles(static(evalCheck()))
var arr: array[evalBody(), int]
echo "evalbody ", direct, " ", helper, " ", third, " ", arr.len, " ", checked
