#include <stdarg.h>
#include <stdint.h>

typedef struct { int32_t a, b; } Ints;
typedef struct { uint8_t r, g, b, a; } Color;
typedef struct { double x, y; } Floats;
typedef struct { int64_t a, b; } Longs;
typedef struct { float f; int32_t i; double d; } Mixed;
typedef struct { int64_t v[5]; } Big;
typedef struct {
  int64_t k;
  union { struct { char tag; double x; } a; struct { int32_t d[4]; } b; } u;
} Shape;

#define CHECKS(T, isRight, ...) \
  int take##T(T v) { return isRight; } \
  T ret##T(void) { T v = __VA_ARGS__; return v; } \
  int call##T(int (*f)(T)) { return f(ret##T()); } \
  int get##T(T (*f)(void)) { return take##T(f()); }

CHECKS(Ints, v.a == 1 && v.b == 77, {1, 77})
CHECKS(Color, v.r == 10 && v.g == 20 && v.b == 30 && v.a == 255, {10, 20, 30, 255})
CHECKS(Floats, v.x == 1.5 && v.y == 2.5, {1.5, 2.5})
CHECKS(Longs, v.a == 70001 && v.b == 70002, {70001, 70002})
CHECKS(Mixed, v.f == 1.5f && v.i == 77 && v.d == 2.5, {1.5f, 77, 2.5})
CHECKS(Big, v.v[0] == 1 && v.v[4] == 5, {{1, 2, 3, 4, 5}})
CHECKS(Shape, v.k == 1 && v.u.a.tag == 'q' && v.u.a.x == 2.5, {1, {{'q', 2.5}}})

int sevenInts(int64_t a, int64_t b, int64_t c, int64_t d, int64_t e, int64_t f,
              int64_t g, Floats v) {
  return a + b + c + d + e + f + g == 28 && takeFloats(v);
}
int nineFloats(double a, double b, double c, double d, double e, double f, double g,
               double h, double i, Longs v) {
  return a + b + c + d + e + f + g + h + i == 45.0 && takeLongs(v);
}
int fiveInts(int64_t a, int64_t b, int64_t c, int64_t d, int64_t e, Longs v, int64_t w) {
  return a + b + c + d + e == 15 && takeLongs(v) && w == 6;
}
int variadic(int n, ...) {
  va_list args;
  va_start(args, n);
  Ints i = va_arg(args, Ints);
  Floats f = va_arg(args, Floats);
  Big b = va_arg(args, Big);
  va_end(args);
  return n == 3 && takeInts(i) && takeFloats(f) && takeBig(b);
}
