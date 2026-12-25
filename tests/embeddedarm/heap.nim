# Run by setup.nim: blocks keep their contents while others are freed and
# their memory is reused.
proc exit(c: int32) {.importc: "exit".}

type Block = nil ptr UncheckedArray[uint8]
var blocks: array[64, Block]

proc size(i: int): int = (i * 37) mod 900 + 1

proc fill(i, round: int) =
  {.cast(assumeSync).}:
    blocks[i] = cast[Block](alloc(size(i)))
    for j in 0 ..< size(i): blocks[i][j] = uint8((i + j + round) and 255)

proc check(i, round: int) =
  {.cast(assumeSync).}:
    for j in 0 ..< size(i):
      if blocks[i][j] != uint8((i + j + round) and 255): exit(1)
    dealloc(cast[pointer](blocks[i]))

for i in 0 ..< 64: fill(i, 0)
for round in 1 .. 20:
  for i in 0 ..< 64:
    if (i + round) mod 2 == 0:
      check(i, max(round - 2, 0))
      fill(i, round)
let big = cast[Block](alloc(50000))
if big == nil: exit(2)
exit(0)
