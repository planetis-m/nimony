# See phase 17c of `src/hastur/incrementaltests.nim`.
import std/syncio
template seven(): int {.plugin: "deps/mquitplugin".}
echo "pluginquit ", seven()
