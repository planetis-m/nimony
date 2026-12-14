# A generic from another module reads and writes the private fields of the
# types its own body declares, in every instance made here (llms#608).
import std/syncio
import deps/mlocal_type_fields

echo objField(1), objField("s")
echo refField(1), refField("s")
echo blockField(1), blockField("s")
echo localGenericField(1), localGenericField("s")
echo inheritedField(1), inheritedField("s")
echo localProcField(1), localProcField("s")
for x in iterField(1): echo x
for x in iterField("s"): echo x
echo tmplField(11)
