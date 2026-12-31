## A module's own toplevel declarations and imports are nearer than the names
## of the modules an import re-exports.
import std/syncio
import deps/reexpname/outer
import deps/reexpname/sub/cnst

let vari = 50
type typ = object
  x: int
type E = enum
  other, enumval
proc show(e: E): int = ord(e)

echo vari, " ", typ(x: 6).x, " ", enumval.show()
echo cnst.cv() # `sub/cnst`, not the one that `outer` re-exports
