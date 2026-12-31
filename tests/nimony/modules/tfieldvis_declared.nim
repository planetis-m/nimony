import std/syncio
import deps/[mfieldvisdecl, mfieldvisdecl2]

# A routine declared by an `{.untyped.}` template of another module may use the
# private fields of that module, as the template's body may.
mkInit(init)
mkGet(get)
mkSet(put)
mkFunc(getF)
mkIter(each)
mkMethod(getM)
mkConv(toView)
mkNested(nested)
mkDirty()
mkType(Mine, both)

var o = init(1)
echo get(o)
put(o, 2)
echo getF(o)
for x in each(o): echo x
echo getM(initBase(3))
let v: View = o
echo v.v
echo nested(o)
echo dirtyGet(o)
echo both(default(Mine), o)

# declared in another module, instantiated here
echo viaGen(5)

proc local(o: Obj) =
  mkGet(getL)
  echo getL(o)
local(o)

mkLen(fieldLen)
mkSetV(setField)
var z = initSized(3)
echo fieldLen(z)
setField(z, 7)
echo z.val
