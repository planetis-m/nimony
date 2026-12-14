import mlocal_type_reader
proc run*[T](v: T) =
  type R = object
    k: int
    x: T
  touch(R(k: 1, x: v))
