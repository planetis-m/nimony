# `{.varargs: untyped.}` passes the surplus arguments as written: the branches
# of `lex` are no expressions.
import std/syncio

template lex(s: string; pos: var int): untyped {.varargs: untyped, plugin: "std/deps/regex".}

var pos = 0
lex "12ab", pos:
of r"\d+": echo "int"
of r"[a-z]+": echo "word"
echo pos

template each(prefix: string) {.varargs: untyped.} =
  for a in unpack(): echo prefix, a
each("p", 1, "a")
each("none")
each(prefix = "q", 'c')
