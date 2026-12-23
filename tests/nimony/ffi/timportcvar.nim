import std/assertions
import deps/mimportcvar

{.emit: "int cvar = 11;"}
{.emit: "int cvarInMainModule = 33;".}

var cvarInMainModule {.importc: "cvarInMainModule".}: int32

assert cvar == 11
assert cvarInModule == 22
assert cvarInMainModule == 33

{.emit: "int cvarNodecl = 44;".}
var cvarNodecl {.importc: "cvarNodecl", nodecl.}: int32
assert cvarNodecl == 44

{.build("C", "ctestvars.c").}
var cvarInDotC {.importc: "cvarInDotC", header: "ctestvars.h".}: int32
assert cvarInDotC == 55

assert cvarInDotCInModule == 66

{.emit:"""
const int TEST1 = 123;
#define TEST2 321
""".}

let
  TEST0 = 1
  TEST1 {.importc, nodecl.}: cint
  TEST2 {.importc: "TEST2", nodecl.}: cint

assert TEST0 == 1
assert TEST1 == 123
assert TEST2 == 321

# a proc type under `push nodecl` (nimony-bugs-llms#624)
{.push nodecl.}
type IntFn = proc (x: cint): cint {.cdecl.}
{.pop.}
proc dbl(x: cint): cint {.cdecl.} = x * 2
let f: IntFn = dbl
assert f(20) == 40

# An object under `push nodecl` has no name C code could declare, so the pragma
# does not suppress its declaration, nor that of its fields.
proc inc1(x: int): int = x + 1
type Callback = proc (x: int): int {.nimcall.}
{.push nodecl.}
type
  Hooks = object
    f: Callback
    g: proc (x: int): int {.nimcall.}
    a: array[3, int]
    n: int
{.pop.}
let hooks = Hooks(f: inc1, g: inc1, a: [1, 2, 3], n: 4)
assert hooks.f(2) == 3
assert hooks.g(3) == 4
assert hooks.a[2] == 3
assert hooks.n == 4
type Plain {.nodecl.} = object
  n: int
assert Plain(n: 5).n == 5
