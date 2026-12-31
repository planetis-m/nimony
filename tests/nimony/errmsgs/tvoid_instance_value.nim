# With `T = void` a generic routine has no value and no `result`.
proc value[T](): T = 4
proc use[T](x: T) = discard
proc read[T](): T =
  use(result)

value[void]()
read[void]()
