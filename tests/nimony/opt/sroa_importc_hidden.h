#ifndef SROA_IMPORTC_HIDDEN_H
#define SROA_IMPORTC_HIDDEN_H
struct HS { long a; long b; long hidden; };
static struct HS garr[4] = {{1,2,100},{3,4,200},{5,6,300},{7,8,400}};
static long sum3(struct HS s) { return s.a + s.b + s.hidden; }
static struct HS* getArr(void) { return garr; }
#endif
