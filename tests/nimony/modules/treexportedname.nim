## The name of a re-exported module does not hide an imported declaration of
## the same name. Before a dot the name still means the module.
import std/syncio
import deps/reexpname/[outer, names]

proc q(x: int): int = x
proc q(x: E): int = ord(x)
proc size[T](x: typedesc[T]): int = sizeof(x)
proc bump(x: var int) = inc x

# argument, operand, type
echo q(cnst), " ", cnst + 1, " ", q(enumval), " ", size(typ), " ", typ(x: 7).x
var a: array[cnst, typ]
echo a.len

# no context
let c = cnst
let e = enumval
echo c, " ", e

# a variable
bump vari
vari = vari + 1
echo vari

# before a dot
vari.vv = 8
echo cnst.cv(), typ.cv(), vari.cv(), enumval.cv(), vari.vv
