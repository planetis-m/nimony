# A conversion gives an empty literal its type, as a declared type does.
import std/syncio

type
  D = distinct seq[int]
  E[T] = distinct seq[T]
  Box[T] = object
    f: seq[T] = seq[T](@[])

proc size(s: seq[int]): int = s.len

# the destination is concrete
let s = seq[int](@[])
echo s.len, size(seq[int](@[])), seq[int](D(@[])).len
let nested = @[seq[int](@[]), @[1]]
echo nested.len, nested[0].len, seq[seq[int]](@[]).len
var v = seq[int](@[])
v.add 3
echo v[0]

# the destination is known only in the instance
proc conv[T](): T = T(@[])
proc convArray[T](): T = T([])
proc convSet[T](): T = T({})

proc generic[T](x: T): int =
  let a = seq[T](@[])
  let b = array[0, T]([])
  let c = @[seq[T](@[]), @[x]]
  let d = E[T](@[])
  result = a.len + b.len + c.len + seq[T](d).len
proc genericSet[T: Ordinal](x: T): int =
  let s = set[T]({})
  result = card(s)

echo generic(1), generic("a"), genericSet('a')
echo conv[seq[int]]().len, convArray[array[0, int]]().len, card(convSet[set[char]]())
echo Box[string]().f.len

# a call of `@` that names its parameter
let named: seq[int] = `@`(a = [])
echo named.len, size(`@`(a = [])), seq[int](`@`(a = [])).len
proc genericNamed[T](x: T): int =
  let s: seq[T] = `@`(a = [])
  result = s.len
echo genericNamed(1)
