#include <stdarg.h>
#define PACKED __attribute__((packed))

// Every function gets `n`, `after` and `d` around the object, to see which registers
// the object took.
#define REST (n == 3 && after == 7 && d == 9.25)
#define SHAPE(T, INIT, OK)                                                              \
  static int good##T(T v) { return OK; }                                                \
  static int take##T(int n, T v, int after, double d) { return good##T(v) && REST; }    \
  static T make##T(int n) { T v = INIT; return v; }                                     \
  static int callTake##T(int (*f)(int, T, int, double)) { return f(3, make##T(0), 7, 9.25); } \
  static int callMake##T(T (*f)(int)) { return good##T(f(3)); }
#define INIT(...) __VA_ARGS__

typedef struct { float a; } F1;
SHAPE(F1, INIT({ 1.5 }), v.a == 1.5)
typedef struct { float a; float b; } F2;
SHAPE(F2, INIT({ 1.5, 2.5 }), v.a == 1.5 && v.b == 2.5)
typedef struct { float a; float b; float c; } F3;
SHAPE(F3, INIT({ 1.5, 2.5, 3.5 }), v.a == 1.5 && v.b == 2.5 && v.c == 3.5)
typedef struct { float a; float b; float c; float d; } F4;
SHAPE(F4, INIT({ 1.5, 2.5, 3.5, 4.5 }), v.a == 1.5 && v.b == 2.5 && v.c == 3.5 && v.d == 4.5)
typedef struct { double a; } D1;
SHAPE(D1, INIT({ 1.5 }), v.a == 1.5)
typedef struct { double a; double b; } D2;
SHAPE(D2, INIT({ 1.5, 2.5 }), v.a == 1.5 && v.b == 2.5)
typedef struct { double a; float b; } DF;
SHAPE(DF, INIT({ 1.5, 2.5 }), v.a == 1.5 && v.b == 2.5)
typedef struct { double a; long long b; } DL;
SHAPE(DL, INIT({ 1.5, 12 }), v.a == 1.5 && v.b == 12)
typedef struct { long long a; double b; } LD;
SHAPE(LD, INIT({ 11, 2.5 }), v.a == 11 && v.b == 2.5)
typedef struct { float a; float b; long long c; } FFL;
SHAPE(FFL, INIT({ 1.5, 2.5, 13 }), v.a == 1.5 && v.b == 2.5 && v.c == 13)
typedef struct { float a; int b; } FI;
SHAPE(FI, INIT({ 1.5, 12 }), v.a == 1.5 && v.b == 12)
typedef struct { long long a; long long b; } LL;
SHAPE(LL, INIT({ 11, 12 }), v.a == 11 && v.b == 12)
typedef struct { double a; double b; double c; } D3;
SHAPE(D3, INIT({ 1.5, 2.5, 3.5 }), v.a == 1.5 && v.b == 2.5 && v.c == 3.5)
typedef struct { float a; float b; float c; float d; float e; } F5;
SHAPE(F5, INIT({ 1.5, 2.5, 3.5, 4.5, 5.5 }), v.a == 1.5 && v.b == 2.5 && v.c == 3.5 && v.d == 4.5 && v.e == 5.5)
typedef struct { float a[4]; } Arr;
SHAPE(Arr, INIT({ { 1.5, 2.5, 3.5, 4.5 } }), v.a[0] == 1.5 && v.a[1] == 2.5 && v.a[2] == 3.5 && v.a[3] == 4.5)
typedef struct { F2 a; double b; } Nest;
SHAPE(Nest, INIT({ { 1.5, 2.5 }, 3.5 }), v.a.a == 1.5 && v.a.b == 2.5 && v.b == 3.5)
typedef union { double d; float f[2]; } UFloat;
SHAPE(UFloat, INIT({ 1.5 }), v.d == 1.5)
typedef union { float f; int i; } UMixed;
SHAPE(UMixed, INIT({ 1.5 }), v.f == 1.5)
typedef struct { long long k; union { double d; float f; } u; } Variant;
SHAPE(Variant, INIT({ 1, { 1.5 } }), v.k == 1 && v.u.d == 1.5)
typedef struct PACKED { signed char a; int b; } PBI;
SHAPE(PBI, INIT({ 11, 12 }), v.a == 11 && v.b == 12)
typedef struct PACKED { short a; int b; short c; } PHIH;
SHAPE(PHIH, INIT({ 11, 12, 13 }), v.a == 11 && v.b == 12 && v.c == 13)
typedef struct PACKED { int a; long long b; } PIL;
SHAPE(PIL, INIT({ 11, 12 }), v.a == 11 && v.b == 12)
typedef struct PACKED { float a; double b; } PFD;
SHAPE(PFD, INIT({ 1.5, 2.5 }), v.a == 1.5 && v.b == 2.5)
typedef struct PACKED { signed char a; long long b; } PBL;
SHAPE(PBL, INIT({ 11, 12 }), v.a == 11 && v.b == 12)
typedef struct PACKED { char h; unsigned char k; union { struct PACKED { char c; long long x; } b; char d; } u; } CaseL;
SHAPE(CaseL, INIT({ 'h', 1, { { 'c', 77 } } }), v.h == 'h' && v.k == 1 && v.u.b.c == 'c' && v.u.b.x == 77)
typedef struct PACKED { char h; unsigned char k; union { struct PACKED { char c; int x; } b; char d; } u; } CaseI;
SHAPE(CaseI, INIT({ 'h', 1, { { 'c', 77 } } }), v.h == 'h' && v.k == 1 && v.u.b.c == 'c' && v.u.b.x == 77)
typedef struct PACKED { char h; unsigned char k; union { struct PACKED { char c; double x; } b; char d; } u; } CaseD;
SHAPE(CaseD, INIT({ 'h', 1, { { 'c', 77.5 } } }), v.h == 'h' && v.k == 1 && v.u.b.c == 'c' && v.u.b.x == 77.5)
typedef struct PACKED { char h; unsigned char k; union { struct PACKED { char c; short x; } b; char d; } u; } CaseH;
SHAPE(CaseH, INIT({ 'h', 1, { { 'c', 77 } } }), v.h == 'h' && v.k == 1 && v.u.b.c == 'c' && v.u.b.x == 77)
typedef struct PACKED { short a; signed char b; unsigned char k; union PACKED { struct PACKED { signed char c; float f; } x; int n; } u; } CaseF;
SHAPE(CaseF, INIT({ 1, 2, 1, { { 3, 4.5 } } }), v.a == 1 && v.b == 2 && v.k == 1 && v.u.x.c == 3 && v.u.x.f == 4.5)

void *fn(int shape, int role) {
  switch (shape * 4 + role) {
#define FNS(I, T) \
  case I * 4: return (void *)take##T; \
  case I * 4 + 1: return (void *)make##T; \
  case I * 4 + 2: return (void *)callTake##T; \
  case I * 4 + 3: return (void *)callMake##T;
  FNS(0, F1)
  FNS(1, F2)
  FNS(2, F3)
  FNS(3, F4)
  FNS(4, D1)
  FNS(5, D2)
  FNS(6, DF)
  FNS(7, DL)
  FNS(8, LD)
  FNS(9, FFL)
  FNS(10, FI)
  FNS(11, LL)
  FNS(12, D3)
  FNS(13, F5)
  FNS(14, Arr)
  FNS(15, Nest)
  FNS(16, UFloat)
  FNS(17, UMixed)
  FNS(18, Variant)
  FNS(19, PBI)
  FNS(20, PHIH)
  FNS(21, PIL)
  FNS(22, PFD)
  FNS(23, PBL)
  FNS(24, CaseL)
  FNS(25, CaseI)
  FNS(26, CaseD)
  FNS(27, CaseH)
  FNS(28, CaseF)
  }
  return 0;
}

int variadic(int shape, int n, ...) {
  int ok = 0;
  va_list ap;
  va_start(ap, n);
  switch (shape) {
#define ARG(I, T) case I: ok = good##T(va_arg(ap, T)); break;
  ARG(0, F1)
  ARG(1, F2)
  ARG(2, F3)
  ARG(3, F4)
  ARG(4, D1)
  ARG(5, D2)
  ARG(6, DF)
  ARG(7, DL)
  ARG(8, LD)
  ARG(9, FFL)
  ARG(10, FI)
  ARG(11, LL)
  ARG(12, D3)
  ARG(13, F5)
  ARG(14, Arr)
  ARG(15, Nest)
  ARG(16, UFloat)
  ARG(17, UMixed)
  ARG(18, Variant)
  ARG(19, PBI)
  ARG(20, PHIH)
  ARG(21, PIL)
  ARG(22, PFD)
  ARG(23, PBL)
  ARG(24, CaseL)
  ARG(25, CaseI)
  ARG(26, CaseD)
  ARG(27, CaseH)
  ARG(28, CaseF)
  }
  int after = va_arg(ap, int);
  double d = va_arg(ap, double);
  va_end(ap);
  return ok && REST;
}

// Both register files run out, on different arguments.
int noFloatRegs(double a, double b, double c, double d, double e, double f, double g,
                F3 v, double h, F2 w, int n) {
  return a == 1 && b == 2 && c == 3 && d == 4 && e == 5 && f == 6 && g == 7 &&
         goodF3(v) && h == 8 && goodF2(w) && n == 9;
}
int noIntRegs(int a, int b, int c, int d, int e, int f, DL v, double g, F2 w) {
  return a == 1 && b == 2 && c == 3 && d == 4 && e == 5 && f == 6 && goodDL(v) &&
         g == 8 && goodF2(w);
}
int sumF3(int n, ...) {
  double s = 0;
  va_list ap;
  va_start(ap, n);
  for (int i = 0; i < n; i++) { F3 v = va_arg(ap, F3); s += v.a + v.b * 10 + v.c * 100; }
  va_end(ap);
  return (int)s;
}
F2 addF2(F2 a, F2 b) { F2 r = { a.a + b.a, a.b + b.b }; return r; }
