# An object of two words in the variadic part of a C call, in registers and on
# the stack.

import std/syncio

{.compile: "variadicobject.c".}

type
  Obj12 {.bycopy.} = object
    a, b, c: int32
  Obj16 {.bycopy.} = object
    a, b: int64

proc variadicObjects(dest: ptr int64; ints: cint) {.importc: "variadicObjects", cdecl, varargs.}

proc show(label: string; a: array[7, int64]) =
  echo label, ": ", a[0], " ", a[1], " ", a[2], " ", a[3], " ", a[4], " ", a[5], " ", a[6]

proc main() =
  let x = Obj12(a: 31, b: 32, c: 33)
  let y = Obj16(a: 21, b: 22)
  # x86-64 has six integer argument registers; `dest` and `ints` take two.
  var a = default(array[7, int64])
  variadicObjects(addr a[0], 0.cint, y, x, 7.cint)
  show "registers", a
  a = default(array[7, int64])
  variadicObjects(addr a[0], 4.cint, 1.cint, 2.cint, 3.cint, 4.cint, y, 7.cint)
  show "stack", a

main()
