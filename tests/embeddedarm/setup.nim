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

# The native back end needs no C compiler: build a program that uses the heap,
# and run it where QEMU is installed. CI sets NIFASM_REQUIRE_QEMU on the job
# that has to run it.
let native = bindir / "nifasm".addFileExt(ExeExt)
if fileExists(native):
  let qemu = findExe("qemu-system-arm")
  if qemu.len == 0 and getEnv("NIFASM_REQUIRE_QEMU") == "1":
    quit "FAILURE: qemu-system-arm not found, but NIFASM_REQUIRE_QEMU is set"
  let elf = cache / "heap.elf"
  let nativeLog = cache / "native.log"
  for mode in ["", " -d:release", " -d:danger"]:
    let build = nimony & " n --os:embedded --cpu:arm" & mode & " --layout:" &
                (root / "tests" / "embeddedarm" / "board.nif").quoteShell &
                " --nimcache:" & (cache / "native").quoteShell & " -o:" &
                elf.quoteShell & " " &
                (root / "tests" / "embeddedarm" / "heap.nim").quoteShell
    if execShellCmd(build & " > " & nativeLog.quoteShell & " 2>&1") != 0:
      quit "FAILURE: " & build & "; see " & nativeLog
    if qemu.len > 0:
      let run = qemu.quoteShell & " -M mps2-an386 -cpu cortex-m4 -display none" &
                " -serial none -monitor none -chardev stdio,id=semi" &
                " -semihosting-config enable=on,target=native,chardev=semi" &
                " -kernel " & elf.quoteShell
      let code = execShellCmd(run)
      if code != 0: quit "FAILURE: heap.nim" & mode & " exits with " & $code
  if qemu.len > 0: echo "embedded/arm heap: built and run"
  else: echo "embedded/arm heap: built, not run (qemu-system-arm not found)"
