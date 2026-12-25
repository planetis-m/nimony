var x {.noinit: "abc".} = 123
var y {.noinit, "abc".} = 456
type
  CStat {.importc: "struct stat", header: "<sys/stat.h>", incompleteStruct.} = object
    st_size: int
