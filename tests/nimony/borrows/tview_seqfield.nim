# A `.view` object with a `seq` field gets lifted `=copy`/`=sink` hooks whose
# `dest` is a real pointer (`hderef`), not a by-value `var` view: copying and
# assigning it is not a write to a `var` view (llms#297).
import std/syncio
type Span {.view.} = object
  s: seq[int]
  v: openArray[int]
proc main =
  let d = [1, 2, 3]
  let sp = Span(s: @[4, 5], v: d.toOpenArray(0, 2))
  let sp2 = Span(s: @[6, 7], v: d.toOpenArray(1, 2))
  var b = sp
  echo b.s[0], b.v.len
  b = sp2
  echo b.s[0], b.v.len
main()
