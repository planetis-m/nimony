# Module names with a dot or a space in them (planetis-m/nimony-bugs-llms#200):
# the dot used to end the module part of every cache file name, the space a
# token in the NIF holding the file name.
import std/syncio
import "deps/m.d.nim"
import "deps/m s.nim"

echo dotted(), " ", spaced()
