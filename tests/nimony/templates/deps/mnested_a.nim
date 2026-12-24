# Expression templates with locals, expanded at top level through another template.
import std/syncio

template total*(a: int): int =
  var acc = 0
  acc += a
  acc

template via*(a: int): int = total(a)

echo "a ", via(3)
template three(a: int): int = via(a) + 1
echo three(3)

template count(a: int): int = (var n = 0; inc n, a; n)
template nested() = echo count(3)
nested()

template conditions() =
  if total(3) == 3: echo "if ", total(7)
  else: echo "else"
  case total(2)
  of 2: echo "of ", total(9)
  else: echo "else"
  for i in 0 ..< total(2):
    echo "for ", total(i)
conditions()

template declares(a: int): int =
  type O = object
    fa: int
  proc double(x: int): int = (let y = x; y * 2)
  let o = O(fa: a)
  double(o.fa)
template values() =
  let r = declares(3) + 1
  let t: tuple[a, b: int] = (a: total(4), b: total(5))
  echo r, " ", t.a, " ", t.b
values()

# nimony-bugs-llms#1386
template show(e: untyped) {.untyped.} =
  let (first, second) = e
  echo first, " ", second
show((1, 2))
