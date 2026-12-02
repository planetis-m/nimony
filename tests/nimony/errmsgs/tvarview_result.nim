# A `var` view result is a copy as well: a store into it would be lost
# (llms#297, the llms#298 variant).
type Holder {.view.} = object
  fld: openArray[int]

proc at0(a: var array[1, Holder]): var Holder = a[0]

proc store(arr: var array[1, Holder]; v: openArray[int]) =
  at0(arr).fld = v

proc poke(arr: var array[1, Holder]) =
  at0(arr).fld[0] = 5
