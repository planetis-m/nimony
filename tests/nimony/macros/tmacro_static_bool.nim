# llms#779: a `static` macro parameter without a literal value is one error
import std/macros

macro flag(b: static bool): untyped = newIntLitNode(1)
macro text(s: static cstring): untyped = newIntLitNode(1)
discard flag(true)
discard text("a")
