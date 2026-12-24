# See phase 17b of `src/hastur/incrementaltests.nim`, which edits `evalBody`.
import std/assertions
func evalBody*(): int = 10
func evalCheck*(): int =
  assert evalBody() > 15
  result = 1
