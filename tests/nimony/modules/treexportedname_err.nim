## A module this module imports itself hides an imported declaration of the same
## name, and two of them with one name are ambiguous.
import deps/reexpname/names
import deps/reexpname/[cnst, vari]
import deps/reexpname/sub/cnst

proc q(x: int): int = x
discard q(vari)
discard cnst.cv()
