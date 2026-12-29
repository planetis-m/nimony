# A large object in a call is copied as a block of memory, not field by field:
# `clang` needs gigabytes for the fields of a large array.
import std/syncio

type
  Buffer {.bycopy.} = object
    len: int
    data: array[4096, char]

proc withEnds(a, b: Buffer): Buffer {.noinline.} =
  result = a
  result.data[0] = b.data[4095]

var x = Buffer(len: 4096)
for i in 0 ..< x.len: x.data[i] = 'x'
var y = x
y.data[4095] = 'y'
y = withEnds(x, y)
echo y.data[0], y.data[1], y.data[4095], x.data[0], y.len
