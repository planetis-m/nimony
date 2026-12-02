import std/syncio
type
  E1 = enum
    value1,
    value2
  E2 = enum
    value1,
    value2 = 4
  E3 = enum
    value1 = 4,
    value2

const
  Lookuptable = [
    E1.value1: "1",
    # no need to qualify value2, known to be E1.value2
    value2: "2"
  ]

echo Lookuptable[E1.value1]
echo Lookuptable[E1.value2]

var
  Lookuptable2 = [
    E1.value1: "1",
    value2: "2"
  ]
echo Lookuptable2[E1.value1]
echo Lookuptable2[E1.value2]

var
  Lookuptable3 = [
    E3.value1: "1",
    value2: "2"
  ]
echo Lookuptable3[E3.value1]
echo Lookuptable3[E3.value2]

# a key that is a `block` expression gives the start index like a literal one
const FromBlock = [(block: 1): "a", 2: "b"]
echo FromBlock[1], FromBlock[2]

template keyed(k: untyped): untyped = [k: "c", k+1: "d"]
echo keyed(0)[1]
template keyedI(k: int): untyped = [k: "e", k+1: "f"]
echo keyedI(0)[1]
template keyedS(k: static int): untyped = [k: "g", k+1: "h"]
echo keyedS(4)[5]

# a key naming a generic parameter gives the start index in each instance
proc fromParam[T](x: T): string =
  let a = [sizeof(T): "i", 5: "j"]
  result = a[5]
echo fromParam(1'i32)
proc fromStatic[N: static int](): string =
  let a = [N: "k", (N+1): "l"]
  result = a[N+1]
echo fromStatic[3]()
