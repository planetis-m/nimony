# Objects passed by value to C, returned from it and handed to a callback use the
# registers or the memory that the C ABI prescribes. Each line has one digit per
# direction: parameter, result, callback parameter, callback result.
import std/syncio
{.build("C", "tcabi.c").}

type
  Ints {.bycopy.} = object
    a, b: int32
  Color {.bycopy.} = object
    r, g, b, a: uint8
  Floats {.bycopy.} = object
    x, y: float
  Longs {.bycopy.} = object
    a, b: int64
  Mixed {.bycopy.} = object
    f: float32
    i: int32
    d: float
  Big {.bycopy.} = object
    v: array[5, int64]
  Shape {.bycopy.} = object
    case k: int64
    of 1:
      tag: char
      x: float
    else:
      d: array[4, int32]


proc takeInts(v: Ints): cint {.importc, cdecl.}
proc retInts(): Ints {.importc, cdecl.}
proc callInts(f: proc (v: Ints): cint {.cdecl.}): cint {.importc, cdecl.}
proc getInts(f: proc (): Ints {.cdecl.}): cint {.importc, cdecl.}
proc okInts(v: Ints): cint {.cdecl.} =
  if v.a == 1 and v.b == 77: result = 1
  else: result = 0
proc makeInts(): Ints {.cdecl.} = Ints(a: 1, b: 77)

proc takeColor(v: Color): cint {.importc, cdecl.}
proc retColor(): Color {.importc, cdecl.}
proc callColor(f: proc (v: Color): cint {.cdecl.}): cint {.importc, cdecl.}
proc getColor(f: proc (): Color {.cdecl.}): cint {.importc, cdecl.}
proc okColor(v: Color): cint {.cdecl.} =
  if v.r == 10 and v.g == 20 and v.b == 30 and v.a == 255: result = 1
  else: result = 0
proc makeColor(): Color {.cdecl.} = Color(r: 10, g: 20, b: 30, a: 255)

proc takeFloats(v: Floats): cint {.importc, cdecl.}
proc retFloats(): Floats {.importc, cdecl.}
proc callFloats(f: proc (v: Floats): cint {.cdecl.}): cint {.importc, cdecl.}
proc getFloats(f: proc (): Floats {.cdecl.}): cint {.importc, cdecl.}
proc okFloats(v: Floats): cint {.cdecl.} =
  if v.x == 1.5 and v.y == 2.5: result = 1
  else: result = 0
proc makeFloats(): Floats {.cdecl.} = Floats(x: 1.5, y: 2.5)

proc takeLongs(v: Longs): cint {.importc, cdecl.}
proc retLongs(): Longs {.importc, cdecl.}
proc callLongs(f: proc (v: Longs): cint {.cdecl.}): cint {.importc, cdecl.}
proc getLongs(f: proc (): Longs {.cdecl.}): cint {.importc, cdecl.}
proc okLongs(v: Longs): cint {.cdecl.} =
  if v.a == 70001 and v.b == 70002: result = 1
  else: result = 0
proc makeLongs(): Longs {.cdecl.} = Longs(a: 70001, b: 70002)

proc takeMixed(v: Mixed): cint {.importc, cdecl.}
proc retMixed(): Mixed {.importc, cdecl.}
proc callMixed(f: proc (v: Mixed): cint {.cdecl.}): cint {.importc, cdecl.}
proc getMixed(f: proc (): Mixed {.cdecl.}): cint {.importc, cdecl.}
proc okMixed(v: Mixed): cint {.cdecl.} =
  if v.f == 1.5'f32 and v.i == 77 and v.d == 2.5: result = 1
  else: result = 0
proc makeMixed(): Mixed {.cdecl.} = Mixed(f: 1.5'f32, i: 77, d: 2.5)

proc takeBig(v: Big): cint {.importc, cdecl.}
proc retBig(): Big {.importc, cdecl.}
proc callBig(f: proc (v: Big): cint {.cdecl.}): cint {.importc, cdecl.}
proc getBig(f: proc (): Big {.cdecl.}): cint {.importc, cdecl.}
proc okBig(v: Big): cint {.cdecl.} =
  if v.v[0] == 1 and v.v[4] == 5: result = 1
  else: result = 0
proc makeBig(): Big {.cdecl.} = Big(v: [1, 2, 3, 4, 5])

proc takeShape(v: Shape): cint {.importc, cdecl.}
proc retShape(): Shape {.importc, cdecl.}
proc callShape(f: proc (v: Shape): cint {.cdecl.}): cint {.importc, cdecl.}
proc getShape(f: proc (): Shape {.cdecl.}): cint {.importc, cdecl.}
proc okShape(v: Shape): cint {.cdecl.} =
  if v.k == 1 and v.tag == 'q' and v.x == 2.5: result = 1
  else: result = 0
proc makeShape(): Shape {.cdecl.} = Shape(k: 1, tag: 'q', x: 2.5)

# An object goes to memory only when the registers of its own kind are used up.
proc sevenInts(a, b, c, d, e, f, g: int64; v: Floats): cint {.importc, cdecl.}
proc nineFloats(a, b, c, d, e, f, g, h, i: float; v: Longs): cint {.importc, cdecl.}
proc fiveInts(a, b, c, d, e: int64; v: Longs; w: int64): cint {.importc, cdecl.}
proc variadic(n: cint): cint {.importc, cdecl, varargs.}

echo "Ints ", takeInts(makeInts()), okInts(retInts()), callInts(okInts), getInts(makeInts)
echo "Color ", takeColor(makeColor()), okColor(retColor()), callColor(okColor), getColor(makeColor)
echo "Floats ", takeFloats(makeFloats()), okFloats(retFloats()), callFloats(okFloats), getFloats(makeFloats)
echo "Longs ", takeLongs(makeLongs()), okLongs(retLongs()), callLongs(okLongs), getLongs(makeLongs)
echo "Mixed ", takeMixed(makeMixed()), okMixed(retMixed()), callMixed(okMixed), getMixed(makeMixed)
echo "Big ", takeBig(makeBig()), okBig(retBig()), callBig(okBig), getBig(makeBig)
echo "Shape ", takeShape(makeShape()), okShape(retShape()), callShape(okShape), getShape(makeShape)
echo "registers ", sevenInts(1, 2, 3, 4, 5, 6, 7, makeFloats()),
  nineFloats(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, makeLongs()),
  fiveInts(1, 2, 3, 4, 5, makeLongs(), 6)
echo "variadic ", variadic(3, makeInts(), makeFloats(), makeBig())
