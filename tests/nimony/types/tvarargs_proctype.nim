import std/syncio
import deps/mvarargs_proc

# A proc type with a `varargs[int]` is the same type in every module.

let box = Box[proc (nums: varargs[int]): int {.nimcall.}](f: count)
echo run(box)
let again: CallbackBox = box
echo again.f(1, 2, 3)

let f: proc (xs: varargs[int]): int {.nimcall.} = count
echo f(3, 4)

proc mine(xs: varargs[int]): int = 100 + xs.len
echo use(mine), " ", useTuple((5, mine))

type Holder[T] = object
  f: proc (xs: varargs[T]): int {.nimcall.}
let h = Holder[int](f: count)
echo h.f(3, 4)

var fs: seq[proc (xs: varargs[int]): int {.nimcall.}] = @[]
fs.add mine
fs.add count
echo fs.len, " ", fs[1](1)
