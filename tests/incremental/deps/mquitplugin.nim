# See phase 17c of `src/hastur/incrementaltests.nim`, which edits `quitAtStart`.
import plugins
import std/syncio
const quitAtStart = false
proc run() =
  if quitAtStart: quit 0
  var t = createTree()
  t.addIntLit 7
  saveTree ensureMove t
run()
