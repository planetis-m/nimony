{.feature: "ignoreStyle".}
{.feature: "anonBlockBreaks".}
import std/syncio

# A routine means the same in a `const` as at run time under the module's
# features (#1188 of nimony-bugs-llms).

proc twoStyles(): int =
  let foo_bar = 4
  result = fooBar

proc blockBreak(): int =
  result = 0
  for i in 0..<3:
    block:
      if i == 1: break # leaves the block, not the loop
      result = result + 10

const
  a = twoStyles()
  b = blockBreak()

echo a, " ", twoStyles()
echo b, " ", blockBreak()
