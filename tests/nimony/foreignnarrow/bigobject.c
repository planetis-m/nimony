#include <stdarg.h>
typedef struct { long long a, b, c; } S24;
typedef struct { unsigned char a[17]; } S17;
typedef long long (*Cb)(int, S24, int, S17, int);
long long bigArgs(int x, S24 s, int y, S17 t, int z) {
  return x * 10000000 + s.a * 1000000 + s.b * 100000 + s.c * 10000 + y * 1000 +
         t.a[0] * 100 + t.a[16] * 10 + z;
}
long long bigFirst(S24 s, int z) { return s.a * 1000 + s.b * 100 + s.c * 10 + z; }
Cb bigArgsPtr(void) { return bigArgs; }
long long callBig(Cb cb) {
  S24 s = {2, 3, 4};
  S17 t = {{6}};
  t.a[16] = 7;
  return cb(1, s, 5, t, 8);
}
long long bigVariadic(int n, ...) {
  va_list ap;
  va_start(ap, n);
  S24 s = va_arg(ap, S24);
  int k = va_arg(ap, int);
  va_end(ap);
  return n * 10000 + s.a * 1000 + s.b * 100 + s.c * 10 + k;
}
