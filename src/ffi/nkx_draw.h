/* nkx_draw.h — canonical drawing format.
 *
 * The same format must be understood by the core (command producer) and every
 * NK_PLATFORM implementation (command consumer). The size and offsets of a vertex
 * are checked by _Static_assert, so a mismatch breaks the build, not the frame.
 */

#ifndef NKX_DRAW_H
#define NKX_DRAW_H

#include <stddef.h>
#include <stdint.h>

/* Vertex: position, texture coordinates, and RGBA color (0..255). */
typedef struct {
  float x;
  float y;
  float u;
  float v;
  uint8_t r;
  uint8_t g;
  uint8_t b;
  uint8_t a;
} nkx_vertex;

_Static_assert(sizeof(nkx_vertex) == 20, "nkx_vertex must be 20 bytes");
_Static_assert(offsetof(nkx_vertex, x) == 0, "nkx_vertex.x offset");
_Static_assert(offsetof(nkx_vertex, y) == 4, "nkx_vertex.y offset");
_Static_assert(offsetof(nkx_vertex, u) == 8, "nkx_vertex.u offset");
_Static_assert(offsetof(nkx_vertex, v) == 12, "nkx_vertex.v offset");
_Static_assert(offsetof(nkx_vertex, r) == 16, "nkx_vertex.r offset");
_Static_assert(offsetof(nkx_vertex, g) == 17, "nkx_vertex.g offset");
_Static_assert(offsetof(nkx_vertex, b) == 18, "nkx_vertex.b offset");
_Static_assert(offsetof(nkx_vertex, a) == 19, "nkx_vertex.a offset");

#endif /* NKX_DRAW_H */
