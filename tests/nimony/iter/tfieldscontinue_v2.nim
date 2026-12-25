{.feature: "v2".}

# Under "v2" an unlabeled `break` leaves the innermost loop or `block` that is
# written in the source; the body copies of a `fields` loop are not such blocks.

import std/syncio

var steps = 0
for f in fields((1, 2, 3, 4)):
  inc steps
  if steps > 4: quit "endless"
  block:
    if f == 1: break
    if f == 2: continue
    echo "block ", f
  if f == 3: break
  echo "after ", f
echo "end"
