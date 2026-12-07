# A declaration in a call argument stays in scope after the call only if the
# call emits it. Where the callee drops the argument, a later use is
# undeclared, not an internal "could not find symbol" error.

import std/syncio

proc f(x: int): int = x
template drop(x: untyped) = discard
template dropT(x: int) = discard

drop(f((let a = 1; a)))
echo a
discard compiles((let b = 1; b))
echo b
discard astToStr((let c = 1; c))
echo c
type T = typeof((let d = 1; d))
echo d
echo static(f((let e = 1; e)))
echo e
echo sizeof((let g = 1; g))
echo g
dropT((let h = 1; h))
echo h
