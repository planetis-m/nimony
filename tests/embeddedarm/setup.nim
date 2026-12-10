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
  proc genC(cpu, flags: string): (string, int) =
    let nc = cache / ("c-" & cpu)
    removeDir(nc)
    let hello = (root / "tests" / "embeddedarm" / "hello.nim").quoteShell
    let command = nimony & " c --os:embedded --cpu:" & cpu & " --cc:true " & flags &
                  " --nimcache:" & nc.quoteShell & " --out:" & (nc / "hello").quoteShell & " " & hello
    let ec = execShellCmd(command & " > " & log.quoteShell & " 2>&1")
    result = (readFile(log), ec)

  for cpu in ["arm", "riscv32"]:
    # a bare-metal heap the C backend can build: the `.bss` arena, by its size
    if genC(cpu, "-d:efiHeapSize=65536")[1] != 0:
      quit "FAILURE: --cpu:" & cpu & " -d:efiHeapSize: C generation failed; see " & log
    # without one, the error names the defines that give a heap
    let (msgs, ec) = genC(cpu, "")
    if ec == 0 or "-d:efiHeapSize" notin msgs:
      quit "FAILURE: --cpu:" & cpu & " without a heap define: expected an error naming -d:efiHeapSize; see " & log
  echo "embedded/arm, riscv32 hello: heap defines checked"
