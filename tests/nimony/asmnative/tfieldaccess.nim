# issue #2686: `p.f` loads and stores through a pointer register. Native-only,
# run by `hastur nativetests`.
import std/syncio
type
  Obj = object
    a, b: uint64
  PObj = ptr Obj

proc getB(o {.register: "rdi".}: PObj): uint64 {.assembler.} =
  var y {.register: "rax".}: uint64
  y = o.b
  result = y

proc setA(o {.register: "rdi".}: PObj; v {.register: "rsi".}: uint64) {.assembler.} =
  o.a = v

var o = Obj(a: 100'u64, b: 7'u64)
setA(addr o, 42'u64)
echo getB(addr o), " ", o.a

# An object of two words takes two registers, so the parameter behind it is in the
# third one.
type Pair = object
  a, b: uint64

proc behindPair(p {.register: "rdi".}: Pair; v {.register: "rdx".}: uint64): uint64 {.assembler.} =
  var y {.register: "rax".}: uint64
  y = v
  result = y

echo behindPair(Pair(a: 1'u64, b: 2'u64), 42'u64)
