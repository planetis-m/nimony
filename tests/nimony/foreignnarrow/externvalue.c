#include <stdlib.h>
#include <string.h>
int isLabs(long (*f)(long)) { return f == labs; }
int isMemcpy(void *f) { return f == (void *)memcpy; }
long applyFn(long (*f)(long), long x) { return f(x); }
long addOne(long x) { return x + 1; }
