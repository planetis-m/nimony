## Bare-metal 32-bit ARM: sem-check a probe for `--os:embedded` without a
## cross C compiler.
import std/[os, strutils]

proc arg(name: string): string =
  let prefix = "--" & name & ":"
  for p in commandLineParams():
    if p.startsWith(prefix): return p[prefix.len .. ^1]
  result = ""

let root = currentSourcePath().parentDir.parentDir.parentDir
let bindir = if arg("bindir").len > 0: arg("bindir") else: "bin"
let nimony = (bindir / "nimony".addFileExt(ExeExt)).quoteShell
let probe = (root / "tests" / "embeddedarm" / "probe.nim").quoteShell
let cache = root / "nimcache_static" / "embeddedarm"
createDir(cache)
let log = cache / "check.log"
let command = nimony & " --os:embedded --cpu:arm --nimcache:" &
              cache.quoteShell & " check " & probe
if execShellCmd(command & " > " & log.quoteShell & " 2>&1") != 0:
  quit "FAILURE: " & command & "; see " & log
echo "embedded/arm std/oserrors: check passed"

when not defined(windows):
  # `nimony c` with `true` for the cross C compiler: the C generation is checked.
  for cpu in ["arm", "riscv32"]:
    let nc = cache / ("c-" & cpu)
    removeDir(nc)
    let hello = (root / "tests" / "embeddedarm" / "hello.nim").quoteShell
    let command = nimony & " c --os:embedded --cpu:" & cpu & " --cc:true --nimcache:" &
                  nc.quoteShell & " --out:" & (nc / "hello").quoteShell & " " & hello
    if execShellCmd(command & " > " & log.quoteShell & " 2>&1") != 0:
      quit "FAILURE: " & command & "; see " & log
    # the heap is the one the linker script reserved
    var heapRead = false
    for f in walkDirRec(nc):
      if f.endsWith(".c") and "NIM_HEAP_START()" in readFile(f): heapRead = true
    if not heapRead:
      quit "FAILURE: " & command & ": the heap is not read from the linker script"
  echo "embedded/arm, riscv32 hello: C generation passed"
