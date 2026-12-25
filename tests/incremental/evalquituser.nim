# See phase 17c of `src/hastur/incrementaltests.nim`.
import std/syncio, evalquitdep
const direct = evalQuit()
echo "evalquit ", direct
