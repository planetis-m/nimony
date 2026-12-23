# A self-assignment whose index can fail is not removed: the division by zero
# still terminates the program.
type R = object
  id: int

proc `=wasMoved`(x: var R) = x.id = 0
proc `=destroy`(x: R) = discard

proc main(d: int) =
  var a = [R(id: 1), R(id: 2)]
  a[(6 div d) and 1] = a[(6 div d) and 1]

main(0)
