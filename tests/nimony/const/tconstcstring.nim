# A `const` string converts to `cstring` like a string literal does (#3216).
import std/syncio
import deps/mconstcstring

proc show(s: cstring) =
  var r = ""
  var i = 0
  while s[i] != '\0':
    r.add s[i]
    inc i
  echo r

const Greeting = "hello const"
const Combined = Greeting & " joined"
const Alias = Combined

show "literal"
show Greeting
show Combined
show Alias
show Imported
let x: cstring = Greeting
show x
func wrap(s: cstring): cstring = s
show wrap(Imported)

proc generic[T](x: T) =
  const Local = "generic local"
  show Greeting
  show Local
  show cstring(Alias)
generic(1)

proc withDefault(s: cstring = Combined) = show s
withDefault()
show cstring(Greeting)
# raw and triple-quoted literals are string literals too (llms#454)
show r"raw\n"
let triple: cstring = """triple"""
show triple

# A `cstring` that the evaluation program computes, alone or inside another
# const, `nil` included.
type
  Named = object
    name: cstring
    alt: nil cstring
  Dist = distinct cstring

func pick(first: bool): cstring =
  if first: cstring"one" else: cstring("q\"\\(\n)")
func maybe(some: bool): nil cstring =
  if some: result = "some" else: result = nil
func named(): Named = Named(name: "field", alt: nil)
func arr(): array[2, cstring] = [cstring"a0", cstring"a1"]
func tup(): (int, cstring) = (1, cstring"tup")
func dist(): Dist = Dist(cstring"dist")

const
  big = true
  FromCall = pick(true)
  Escaped = pick(false)
  FromIf: cstring = (if big: "a" else: "b")
  Some = maybe(true)
  None = maybe(false)
  Obj = named()
  Arr = arr()
  Tup = tup()
  Dst = dist()

show FromCall
show Escaped
show FromIf
if Some != nil: show Some
echo None == nil
show Obj.name
echo Obj.alt == nil
show Arr[1]
show Tup[1]
show cstring(Dst)
