import std/[opt, syncio]

# A sum type of the evaluated module is synthesized anew in the evaluation
# program (#1191 of nimony-bugs-llms).

type
  Value = object
    case
    of Num: n: int
    of Text: s: string

  Tree = ref object
    size: int
    case
    of Leaf: v: int
    of Node: l, r: Tree

proc viaPattern(): int =
  let x = Num(n: 9)
  case x
  of Num(n): result = n
  of Text(s): result = s.len

proc viaAlias(): int =
  # a branch constructor makes the `ref`, not the object behind it
  let a = Leaf(size: 1, v: 3)
  let b = a
  b.size = 7
  result = a.size

proc viaOpt(): int =
  let o = some(5)
  case o
  of Some(v): result = v
  of None: result = 0

proc make(i: int): Value =
  if i == 0: result = Num(n: 4)
  else: result = Text(s: "abc")

const
  pattern = viaPattern()
  alias = viaAlias()
  values = [make(0), make(1)]

echo pattern, " ", viaPattern()
echo alias, " ", viaAlias()

for x in values:
  case x
  of Num(n): echo "Num ", n
  of Text(s): echo "Text ", s

proc checkedBody() =
  # `viaOpt` is already checked here
  const o = viaOpt()
  echo o, " ", viaOpt()

checkedBody()

# the split of a `ref object` takes no name from the program
const `Cell.Obj` = 4

proc ownName(): int =
  type Cell = ref object
    a, b, c: int
  result = sizeof(`Cell.Obj`) # an `int`, not the object

echo ownName()
