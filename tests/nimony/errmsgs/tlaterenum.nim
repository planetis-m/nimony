# A constant that needs the fields or the size of an enum before its type
# section is checked is an error at the use.

type
  ByField = object
    x: array[ord(E.b) + 1, int8]
  ByHigh = object
    x: array[ord(high(E)) + 1, int8]
  BySize = object
    x: array[sizeof(E), int8]
  BySelector = object
    case k: E
    of {}: x: int
  E = enum a, b

const
  isSize = sizeof(F)
  isLow = low(F)
  isStr = $F.d
  isType = F.d is enum
  isSeq = newSeq[F](2)
type F = enum c = (255, "c"), d

type
  SelfField = enum f0, f1 = ord(SelfField.f0) + 5
  SelfHigh = enum h0, h1, h2 = ord(high(SelfHigh)) + 1
  SelfGrows = enum g0, g1 = sizeof(SelfGrows), g2 = 300
