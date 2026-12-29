# A signature inside a type declaration names a type that is declared after it,
# or the very type it is a part of. A type section has no order, so all of these
# are ordinary programs. The native back end needs each type before it is used
# by value, and a signature does not use its types by value.
import std/syncio
import deps/[mproctype_shared, mproctype_sum, mproctype_diff]

block laterObject:
  type
    F = proc (p: P): int {.nimcall.}
    P = object
      x, y: int
  proc f(p: P): int = p.x * 10 + p.y
  let v: F = f
  let q = P(x: 3, y: 4)
  echo v(q), " ", v(P(x: 5, y: 6)), " ", q.x

type
  Sum = proc (xs: openArray[int]): int {.nimcall.}
  Count = proc (xs: varargs[int]): int {.nimcall.}
  Holder = object
    a: int
    cb: proc (xs: seq[int32]; k: int): int {.nimcall.}

proc sumAll(xs: openArray[int]): int =
  result = 0
  for x in xs: result += x
proc count(xs: varargs[int]): int = xs.len
proc sumSeq(xs: seq[int32]; k: int): int =
  result = k
  for x in xs: result += int(x)

let vsum: Sum = sumAll
let vcount: Count = count
let holder = Holder(a: 1, cb: sumSeq)
echo vsum([1, 2, 3]), " ", vcount(1, 2), " ", holder.cb(@[1'i32, 2'i32], 10)

type
  Self = object
    cb: proc (t: Self): int {.nimcall.}
    n: int
proc selfCb(t: Self): int = t.n + 1
let self1 = Self(cb: selfCb, n: 6)
let self2 = self1
echo self1.cb(self2), " ", self2.cb(self1) + self2.n

type
  Ping = object
    cb: proc (b: Pong): int {.nimcall.}
    n: int32
  Pong = object
    cb: proc (a: Ping): Pong {.nimcall.}
    n: int32
proc ping(b: Pong): int = int(b.n) * 2
proc pong(a: Ping): Pong = Pong(cb: pong, n: a.n + 1)
let a = Ping(cb: ping, n: 5)
let b = Pong(cb: pong, n: 7)
echo a.cb(b), " ", b.cb(a).n, " ", a.cb(b.cb(a))

type
  ToEnum = proc (x: int): Answer {.nimcall.}
  Answer = enum no, maybe, yes
proc toEnum(x: int): Answer = (if x > 0: yes else: no)
let vEnum: ToEnum = toEnum
echo ord(vEnum(1)), " ", ord(vEnum(0))

# `Pair[int32]` is an instance of this module, but the signatures of the two
# imported modules name it first.
type
  Both = object
    s: Summer
    d: Differ
let both = Both(s: Summer(cb: sum), d: Differ(cb: diff))
let pair = Pair[int32](a: 9'i32, b: 4'i32)
echo both.s.cb(pair), " ", both.d.cb(pair)
