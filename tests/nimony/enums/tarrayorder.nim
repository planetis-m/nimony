type
  E1 = enum value1=4, value2

# Out of order keys in constructor
let Lookuptable = [
  value2: "1",
  value1: "2"
]
let Lookuptable2 = [
  value1: "1",
  value2: "2"
]

let Lookuptable3 = [
  1: "1",
  5: "2"
]
# a `block` key of a declared range index type is order-checked too
let Lookuptable4: array[0..1, string] = [(block: 1): "1", 0: "2"]
# an undeclared key is reported, not dropped
let Lookuptable5 = [undefinedXyz: "a", 4: "b"]
# a key naming a generic parameter is order-checked in each instance
proc gapped[N: static int](): string =
  let a = [N: "a", (N+2): "b"]
  result = a[N+1]
discard gapped[3]()
