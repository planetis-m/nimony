# A float of 2^63 or more fits an unsigned 64-bit integer: the native x86-64 back end
# converted all of them to 2^63.
import std/syncio

proc f64(x: float): uint64 {.noinline.} = uint64(x)
proc f32(x: float32): uint64 {.noinline.} = uint64(x)
proc isBig(x: float): bool {.noinline.} = uint(x) > 10000000000000000000'u
proc stillLive(x: float): float {.noinline.} =
  let u = uint64(x)
  result = x + float(u)
proc small(x: float) {.noinline.} =
  echo uint32(x), " ", int64(x), " ", int64(-x)

for x in [0.5, 5.0, 9223372036854774784.0, 9223372036854775808.0,
          9223372036854777856.0, 1.8e19, 18446744073709549568.0]:
  echo f64(x)
for x in [0.5'f32, 5.0'f32, 9223371487098961920.0'f32, 9223372036854775808.0'f32,
          9223373136366403584.0'f32, 1.5e19'f32, 18446742974197923840.0'f32]:
  echo f32(x)
echo isBig(1.8e19), " ", isBig(9.5e18)
echo stillLive(1.8e19)
small 4e9
