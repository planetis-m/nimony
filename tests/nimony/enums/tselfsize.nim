import std/syncio

# `sizeof` of an enum in the value of its own field
type
  Kind = enum kA, kB = sizeof(Kind)
  First = enum fA = sizeof(First), fB
  Sized {.size: 4.} = enum sA, sB = sizeof(Sized)
echo ord(kB), " ", ord(fA), " ", ord(sB), " ", sizeof(Kind), sizeof(First), sizeof(Sized)

# a type that only names a later enum, or asks what kind of type it is
type
  Slot[T] = object
    when T is enum: small: int32
    else: big: int64
  Other[T] = object
    when T is Later: small: int32
    else: big: int64
  User = object
    slot: Slot[Later]
    field: typeof(Later.lb)
  Later = enum la, lb
echo sizeof(Slot[Later]), sizeof(Other[int]), " ", User(field: lb).field
