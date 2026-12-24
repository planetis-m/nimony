import std/syncio
import mcyc11_p1, mcyc11_b {.cyclic.}, mcyc11_p2, std/strutils as su
echo "init a"

proc one*(): int = 1
proc viaA*(): string = su.strip(" a ") & $(viaB() + plain1() + plain2())
