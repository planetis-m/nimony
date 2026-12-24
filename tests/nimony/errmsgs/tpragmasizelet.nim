# a constant expression cannot read a module-level `let` or `var`
let inferred = 1
type A {.size: inferred.} = enum a0, a1

let withType: int = 1
type B {.size: withType.} = enum b0, b1

var changing = 1
const c = changing

type D {.size: later.} = enum d0, d1
const later = 1
