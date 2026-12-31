# The cases where a name shared by a type and an enum field stays refused.
import deps / [mtypecallee, mtypecallee_enum, mambtype1, mambtype2]

type Kind {.pure.} = enum
  Foo

proc shadowed(Settings: int) =
  discard Settings() # the parameter shadows the type

discard Settings(1, 2) # neither a constructor nor a conversion
discard Foo() # two types
