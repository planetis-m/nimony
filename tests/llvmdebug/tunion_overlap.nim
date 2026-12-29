# The members of a union can overlap in part. A copy between two of them stores
# what the source held before the copy, in both directions.
import std/syncio

type
  Body3 = object
    v: array[3, int64]
  Tagged3 = object
    tag: int64
    body: Body3
  Msg3 {.union.} = object
    raw: Body3
    tagged: Tagged3
  Body17 = object
    v: array[17, int64]
  Tagged17 = object
    tag: int64
    body: Body17
  Msg17 {.union.} = object
    raw: Body17
    tagged: Tagged17

proc down(m: var Msg3) {.noinline.} = m.raw = m.tagged.body
proc up(m: var Msg3) {.noinline.} = m.tagged.body = m.raw
proc check3 =
  var m = default(Msg3)
  for i in 0 ..< 3: m.tagged.body.v[i] = i
  down m
  var wrong = 0
  for i in 0 ..< 3:
    if m.raw.v[i] != i: inc wrong
  up m
  for i in 0 ..< 3:
    if m.tagged.body.v[i] != i: inc wrong
  echo "3 words: ", wrong, " wrong"

proc down(m: var Msg17) {.noinline.} = m.raw = m.tagged.body
proc up(m: var Msg17) {.noinline.} = m.tagged.body = m.raw
proc check17 =
  var m = default(Msg17)
  for i in 0 ..< 17: m.tagged.body.v[i] = i
  down m
  var wrong = 0
  for i in 0 ..< 17:
    if m.raw.v[i] != i: inc wrong
  up m
  for i in 0 ..< 17:
    if m.tagged.body.v[i] != i: inc wrong
  echo "17 words: ", wrong, " wrong"

check3()
check17()
