# A converter exported by a `{.cyclic.}` group member is applied implicitly in
# the other members, where the import lets its name in.
import std/syncio
import deps/[mcyc10_a, mcyc10_b, mcyc10_from, mcyc10_except]

echo viaImport(), " ", viaGeneric(), " ", viaFirst(), " ", viaPrivate()
echo fromListed(), " ", fromUnlisted()
echo exceptOther(), " ", exceptNamed()
