#include <stdarg.h>
typedef struct { int a, b, c; } Obj12;
typedef struct { long long a, b; } Obj16;
/* `ints` ints, an Obj16, an Obj12 if `ints` is 0, an int: their values go to `out` */
void variadicObjects(long long *out, int ints, ...) {
  va_list ap;
  int i, n = 0;
  va_start(ap, ints);
  for (i = 0; i < ints; i++) out[n++] = va_arg(ap, int);
  Obj16 y = va_arg(ap, Obj16);
  out[n++] = y.a; out[n++] = y.b;
  if (ints == 0) {
    Obj12 x = va_arg(ap, Obj12);
    out[n++] = x.a; out[n++] = x.b; out[n++] = x.c;
  }
  out[n++] = va_arg(ap, int);
  va_end(ap);
}
