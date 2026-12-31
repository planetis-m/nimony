# `from m {.cyclic.} import …` and `import m {.cyclic.} except …`: the names
# mean what they mean in a plain import, and all of `m` is visible qualified.
import std/syncio
import deps/[mcyc9_nil, mcyc9_from, mcyc9_except]

echo viaNil()
echo viaFrom()
echo viaExcept()
