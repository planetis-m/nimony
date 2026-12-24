import std / [syncio, assertions]

proc echoSum(args: varargs[int]): int =
  result = 0
  for a in args: result += a

proc sumWith(base: int; args: varargs[int]): int =
  result = base
  for a in args: result += a

echo echoSum(1, 2, 3)
echo echoSum()
echo sumWith(100, 1, 2, 3)
echo sumWith(0)
assert echoSum(5, 5) == 10
assert sumWith(7, 1, 1, 1, 1, 1) == 12


type
  Obj = object

func v(o: Obj; keys: varargs[string, `$`]; value: float) =
  discard

var o = Obj()
v(o, "a", "b", 1.0)

# an empty slot before a named argument (llms#826)
proc countBefore(args: varargs[int]; tail: float): int = args.len
echo countBefore(tail = 2.0)

# The slot gets an argument before a parameter with a default does (llms#1238).
proc total(xs: varargs[int]; start = 100) = echo echoSum(xs), " ", start
proc forward(xs: varargs[int]) = total(xs)
total()
total(1)
total(1, 2)
total(1, 2, 3)
total(start = 5)
total(1, 2, start = 5)
forward(1, 2)
total(toOpenArray([1, 2]))
proc join(xs: varargs[int]; sep = ", ") = echo xs.len, sep
join(1)
# after the slot the last parameters are filled first
proc flags(xs: varargs[string]; s = "-"; nl = true) = echo xs.len, s, nl
flags("a", false)
flags("a", "+", false)
proc required(xs: varargs[string]; s = "-"; r: bool; t = 4) = echo xs.len, s, r, t
required(true)
required("a", true)
required("a", true, 5)
required("a", "+", true, 5)
# defaults on both sides
proc both(a = 1; xs: varargs[int]; b = 2) = echo a, " ", xs.len, " ", b
both()
both(7)
both(7, 8)
both(7, 8, 9)
both(b = 3)
# also when another argument needs a converter
converter toObj(x: string): Obj = Obj()
proc converted(o: Obj; xs: varargs[int]; s = "-"; view: openArray[int]) =
  echo xs.len, s, view.len
converted("o", 1, [1, 2, 3])
