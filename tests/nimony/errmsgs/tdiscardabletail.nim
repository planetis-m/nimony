proc f(x: int): int =
  result = x + 1

proc g() =
  f(1)

proc ifNoElse(a: bool): int =
  result = 0
  if a: 3

proc caseNoElse(x: string): int =
  case x
  of "a": 1
