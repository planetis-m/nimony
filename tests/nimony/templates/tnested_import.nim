# planetis-m/nimony-bugs-llms#1269: the locals of a nested expression template
# are variables of the module whose top level expands it.
import std/syncio
import deps / [mnested_a, mnested_b]

echo "main ", via(8)
