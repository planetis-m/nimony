# llms#779: a `static` macro parameter receives its argument's value
import std/[macros, syncio]

const K = 10
macro plusOne(x: static int): untyped = newIntLitNode(x + 1)
macro bang(s: static string): untyped = newStrLitNode(s & "!")
macro half(f: static float): untyped = newFloatLitNode(f / 2.0)
macro mix(a: static int; b: untyped; c: static int = 5): untyped =
  newIntLitNode(a * 100 + c)
macro defaulted(x: static int = 7): untyped = newIntLitNode(x)

echo plusOne(41)
echo plusOne(1 + 2)
echo plusOne(K)
echo bang("hi")
echo half(3.0)
echo mix(1, undeclared, 3)
echo mix(c = 3, b = undeclared, a = 1)
echo mix(1, undeclared)
echo defaulted()
echo defaulted(2)
