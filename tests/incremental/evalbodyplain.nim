# See phase 17b of `src/hastur/incrementaltests.nim`: evaluates no routine.
import std/syncio, evalbodydep
const one = 1
echo "evalbodyplain ", evalBody() + one
