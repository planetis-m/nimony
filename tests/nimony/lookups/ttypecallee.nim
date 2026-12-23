# An enum field cannot be called, so a type of the same name is the callee.
import std/syncio
import deps / [mtypecallee, mtypecallee_enum]

type
  Kind {.pure.} = enum
    Local
  Local = object
    size: int

let s = Settings()
echo s.volume
let l = Local()
echo l.size

proc viaGeneric[T](x: T): int = Settings().volume + int(Meters(x))
echo viaGeneric(4)
template viaTemplate(): int = Settings().volume
echo viaTemplate()

# conversions
echo int(Meters(3))
echo int(5.Meters)
echo float(7)

# the enum fields keep their meaning
echo Page.Settings
