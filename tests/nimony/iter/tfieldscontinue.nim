# `continue` in a `fields`/`fieldPairs` loop goes to the next field and `break`
# leaves the loop.

import std/syncio

type
  Obj = object
    a, b, c: int
  Kind = enum
    kNum, kText
  Variant = object
    pre: int
    case kind: Kind
    of kNum: x, y: int
    of kText: s: string
    post: int
  Guard = object
    id: int

proc `=destroy`(g: Guard) =
  if g.id != 0: echo "destroy ", g.id
proc `=wasMoved`(g: var Guard) = g.id = 0
proc `=copy`(dest: var Guard; src: Guard) {.error.}

var steps = 0
proc step() =
  # a loop that starts again fails instead of hanging the test
  {.cast(assumeSync).}:
    inc steps
    if steps > 200: quit "endless"

template skipIf(cond: bool) =
  if cond: continue

template each(o: Obj; body: untyped) =
  for f in fields(o):
    step()
    body
    echo "each ", f

proc nested(o: Obj) =
  for i in 0..1:
    for f in fields(o):
      step()
      for j in 1..3:
        if j == f: continue
        if j == 3: break
        echo "inner ", i, f, j
      for g in fields((1, 2)):
        step()
        if g == f: continue
        echo "fields ", f, g
      if f == 2: continue
      echo "outer ", i, f
    if i == 0: continue
    echo "last ", i

proc guards(o: Obj) =
  for f in fields(o):
    step()
    let g = Guard(id: f)
    if g.id == 2: continue
    if g.id == 3: break
    echo "guard ", f

proc work(n: int): int {.passive.} = n * 10

proc suspending(o: Obj) {.passive.} =
  for f in fields(o):
    step()
    let r = work(f)
    if f == 2: continue
    echo "passive ", r

for f in fields((3, 4, 5)):
  step()
  if f == 4: continue
  echo f

let o = Obj(a: 1, b: 2, c: 3)
for k, f in fieldPairs(o):
  step()
  if f == 2: continue
  echo k, " ", f

for k, f, g in fieldPairs(o, Obj(a: 1, b: 7, c: 3)):
  step()
  if f == g: continue
  echo k, " ", f, " ", g

for k, f in fieldPairs(Variant(kind: kNum, pre: 9, x: 1, y: 2, post: 7)):
  step()
  if k == "kind" or k == "x": continue
  echo k, " ", f

for f in fields(o):
  step()
  skipIf f == 1
  echo "template ", f

var count = 0
each(o):
  inc count
  if count == 2: continue

nested o
guards o
suspending o
