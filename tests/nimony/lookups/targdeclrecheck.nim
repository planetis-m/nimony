# A declaration in a call argument is declared once and stays in scope after
# the call when the call emits it, also when the argument is checked a second
# time: from source (an `untyped` formal, a macro) or from the checked tree
# (a typed template formal).

import std / [syncio, macros]

proc f(x: int): int = x
template t(v: untyped): untyped = v
template tt(x: int): int = x
macro id(x: untyped): untyped = x
type E = enum A, B

# `static`'s untyped operand is checked again: no redeclaration of `a`
echo static(f((let a = 1; a)))
# a nested call's declaration is checked again with the template's argument
echo t(f((let b = 2; b)))
echo b
# a typed template argument that the expansion emits keeps its declaration
echo tt((let c = 3; c))
echo c
# so does a macro argument
echo id((let k = 6; k))
echo k
# guards: a typeof operand, a magic and a proc keep working
var d: typeof((let q = 1; q)) = 4
echo d
echo $(let e = B; e), " ", e
echo f((let g = 5; g)), " ", g
