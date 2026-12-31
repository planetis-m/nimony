import std/syncio
import deps/mconstquit

# A `const` does not compile when its evaluation ends the program, with any
# exit code, and also when a part of the result was written by then.

proc failing(): int =
  if true: quit 1
  result = 3

proc succeeding(): int =
  if true: quit 0
  result = 3

proc fine(): int = 3

echo compiles((const q = failing()))
echo compiles((const q = succeeding()))
echo compiles((const q = mkQuitting()))
echo compiles((const q = fine()))
