# An iterator is `.noSideEffect` by default: the call of a side-effecting
# routine is reported as such, not as an unprovable range conversion of its
# result.
proc next(i: Natural): Natural = i
iterator spans(): int =
  var i: Natural = 0
  i = next(i)
  yield i
for x in spans(): discard x
