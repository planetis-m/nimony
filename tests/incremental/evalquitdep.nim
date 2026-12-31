# See phase 17c of `src/hastur/incrementaltests.nim`, which edits `quitAtStart`.
import std/syncio
const quitAtStart = false
if quitAtStart: quit 0
func evalQuit*(): int = 10
