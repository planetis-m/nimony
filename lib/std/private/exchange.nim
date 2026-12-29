## Swaps two elements of one container. `swap(s[i], s[j])` is refused: `i` and
## `j` may be the same.

func exchange*[T](s: var openArray[T]; i, j: int) {.inline,
    requires: 0 <= i and i < s.len and 0 <= j and j < s.len.} =
  let x = addr s[i]
  let y = addr s[j]
  {.cast(noSideEffect).}: swap x[], y[]
