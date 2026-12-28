import std/syncio

# A template's `typed` or `varargs` parameter at every position of a constructor.

template setFirst(xs: varargs[untyped]): untyped = {xs, 'c'}
template setLater(xs: varargs[untyped]): untyped = {'c', xs}
template arrFirst(xs: varargs[untyped]): untyped = [xs, 1]
template arrLater(xs: varargs[untyped]): untyped = [1, xs]
template arrMid(xs: varargs[typed]): untyped = [1, 2, xs, 3]
template seqLater(xs: varargs[untyped]): untyped = @["a", xs]
template nested(xs: varargs[untyped]): untyped = [[1, 2], [3, xs]]
template one(x: typed): untyped = [1, x]
template oneSet(x: typed): untyped = {'c', x}

echo card(setFirst()), card(setFirst('a')), card(setFirst('a', 'b'))
echo card(setLater()), card(setLater('a')), card(setLater('a', 'b'))
echo arrFirst().len, arrFirst(5).len, arrFirst(5, 6).len
echo arrLater().len, arrLater(5).len, arrLater(5, 6).len
echo arrLater(5, 6)[2], arrMid(7, 8)[3], arrMid()[2]
echo seqLater("b", "c").len, seqLater("b")[1], nested(4)[1][1]
echo one(9)[1], card(oneSet('d'))

type
  A = enum a, b
  B = enum b, c
template enums(x: typed): untyped = [a, b, x] # `b` is `A.b`
echo enums(a)[1] == A.b

# keys and ranges
template keyLater(x: typed): untyped = [5: 1, x]
template keyLaterArgs(xs: varargs[untyped]): untyped = [5: 1, xs]
template keyEnum(x: typed): untyped = [A.a: 1, x]
template keyBoth(x: typed): untyped = [0: 1, 1: x]
template keyParam(x: typed): untyped = [0: 1, x: 2]
template rangeLater(x: typed): untyped = {'z', x..'e'}
template rangeEnd(x: typed): untyped = {'a'..x}

let k1 = keyLater(2)
let k2 = keyLaterArgs(2, 3)
let k3 = keyEnum(12)
echo k1.low, k1.high, k2.low, k2.high, k2[6], k3[A.b]
echo keyBoth(4)[1], keyParam(1)[1]
echo card(rangeLater('a')), card(rangeEnd('c'))
