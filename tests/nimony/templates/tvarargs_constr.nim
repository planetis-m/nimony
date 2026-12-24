import std/syncio

# A `varargs[untyped]` or `varargs[typed]` parameter is all its arguments at any
# position of a constructor.

template chars(xs: varargs[untyped]): untyped = {'c', xs}
template chars2(xs: varargs[typed]): untyped = {'c', xs, 'x'..'z'}
template nums(xs: varargs[untyped]): untyped = [1, xs]
template nums2(xs: varargs[typed]): untyped = [1, 2, xs, 3]
template items3(xs: varargs[untyped]): untyped = @["a", xs]
template nested(xs: varargs[untyped]): untyped = [[1, 2], [3, xs]]

echo card(chars('a', 'b')), " ", card(chars()), " ", card(chars('c'))
echo card(chars2('a', 'b')), " ", 'a' in chars2('a')
echo nums(2, 3).len, " ", nums().len, " ", nums(5)[1]
echo nums2(7, 8).len, " ", nums2(7, 8)[3], " ", nums2()[2]
echo items3("b", "c").len, " ", items3("b")[1]
echo nested(4)[1][1]

template intended(xs: varargs[untyped]): int =
  # where one expression is needed, one argument is one
  let x: int = xs
  x
echo intended(4)
