# The debug info places the fields of a packed object without gaps.
import std/syncio

type
  Record {.packed.} = object
    head: char
    number: int64
proc read(r: Record): int64 {.noinline.} = r.number
echo read(Record(head: 'h', number: 5))
