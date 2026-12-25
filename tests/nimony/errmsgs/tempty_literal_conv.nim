# An empty literal needs a type it fits, also when a template or a generic
# body is checked a second time.
template emptyArray(): untyped = []
template emptySet(): untyped = {}
template emptySeq(): untyped = @[]

let a = int(@[])
let b = array[2, int](@[])
let c = seq[int]([])

proc g[T](x: T) =
  let d {.used.} = seq[T]([])
g(1)

let e = emptyArray()
let f = emptySet()
let h = emptySeq()
