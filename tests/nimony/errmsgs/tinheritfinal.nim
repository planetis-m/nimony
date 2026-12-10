# issue #2728
type
  F {.final.} = object of RootObj
  G = object of F

# A non-inheritable parent named through an alias is reported at `object of`
# (llms#437).
type
  B = object
  A = B
  D = object of A
