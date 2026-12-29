#include <stdint.h>

typedef struct { int32_t id; char c; } Point;
typedef struct __attribute__((packed)) {
  char head;
  char k;
  union {
    struct __attribute__((packed)) { char c; int64_t x; } a;
    struct __attribute__((packed)) { int32_t y; } b;
  } u;
} Node;
typedef struct __attribute__((packed)) {
  int64_t k;
  union { Point p; int32_t y; } u;
} Item;

int nodeSize(void) { return sizeof(Node); }
int64_t nodeX(Node *v) { return v->u.a.x; }
int64_t takeNode(Node v) { return v.u.a.x; }
Node retNode(int64_t x) { Node v = {'r', 1, {{'c', x}}}; return v; }
int takeItem(Item v) { return v.u.y; }
Item retItem(int y) { Item v = {2, {{0, 0}}}; v.u.y = y; return v; }
