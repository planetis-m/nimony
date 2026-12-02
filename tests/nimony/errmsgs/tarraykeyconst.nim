# an array constructor key must be a compile-time constant
var r = 7
r = 1
let k = 3
let a = [r: "a", 8: "b"]
let b = [k: "a", 4: "b"]
let c = [(block: r): "a", 8: "b"]
let d = [(block: k): "a", 4: "b"]
