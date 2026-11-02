/* nkx_allegro.c — implementation of NK_PLATFORM rendering on top of Allegro 5.
 *
 * This is the only file of the facade that knows both the canonical Nuklear format
 * (nkx_draw.h) and Allegro. It also holds the texture table: SML operates on
 * integer identifiers, and here they correspond to ALLEGRO_BITMAP*.
 */

#include "nkx.h"
#include "nkx_draw.h"

#include <allegro5/allegro.h>
#include <allegro5/allegro_primitives.h>

#include <stdlib.h>
#include <string.h>

/* ---------- texture table ---------- */

typedef struct {
  int id;
  ALLEGRO_BITMAP *bitmap;
} nkx_texture_slot;

static nkx_texture_slot *g_textures = NULL;
static int g_texture_count = 0;
static int g_texture_cap = 0;
static int g_next_id = 1;

/* Registers a bitmap and returns an identifier (0 on failure). */
static int nkx_texture_register(ALLEGRO_BITMAP *bitmap) {
  if (g_texture_count == g_texture_cap) {
    int cap = g_texture_cap > 0 ? g_texture_cap * 2 : 8;
    nkx_texture_slot *grown = (nkx_texture_slot *)realloc(
        g_textures, sizeof(nkx_texture_slot) * (size_t)cap);
    if (grown == NULL) {
      return 0;
    }
    g_textures = grown;
    g_texture_cap = cap;
  }
  g_textures[g_texture_count].id = g_next_id;
  g_textures[g_texture_count].bitmap = bitmap;
  g_texture_count++;
  return g_next_id++;
}

static ALLEGRO_BITMAP *nkx_texture_lookup(int id) {
  int i;
  if (id <= 0) {
    return NULL;
  }
  for (i = 0; i < g_texture_count; ++i) {
    if (g_textures[i].id == id) {
      return g_textures[i].bitmap;
    }
  }
  return NULL;
}

/* Atlas texture format.
 *
 * IMPORTANT: in Allegro, ALLEGRO_PIXEL_FORMAT_RGBA_8888 is laid out in memory as
 * A,B,G,R (not R,G,B,A), causing the glyph alpha to land in the red channel,
 * and white to alpha (the text looked like bluish opaque
 * squares). ABGR_8888_LE is the only 8888 format whose bytes in
 * memory are exactly R,G,B,A, as returned by nk_font_atlas_bake(RGBA32). */
#define NKX_ALLEGRO_ATLAS_FORMAT ALLEGRO_PIXEL_FORMAT_ABGR_8888_LE

/* Creates a bitmap from RGBA pixels (0..255) and returns an identifier.
 * 0 — on failure. */
int32_t nkx_allegro_texture_from_rgba(int32_t width, int32_t height,
                                      const uint8_t *pixels) {
  ALLEGRO_BITMAP *bmp;
  ALLEGRO_LOCKED_REGION *locked;
  int saved_format;
  int saved_flags;
  int y;
  size_t row;

  if (width <= 0 || height <= 0 || pixels == NULL) {
    return 0;
  }

  /* A font atlas must have an alpha channel. The default format of a
   * memory bitmap often lacks alpha, causing glyphs to render as squares. */
  saved_format = al_get_new_bitmap_format();
  saved_flags = al_get_new_bitmap_flags();
  al_set_new_bitmap_format(NKX_ALLEGRO_ATLAS_FORMAT);
  al_set_new_bitmap_flags(ALLEGRO_MEMORY_BITMAP);
  bmp = al_create_bitmap((int)width, (int)height);
  al_set_new_bitmap_format(saved_format);
  al_set_new_bitmap_flags(saved_flags);
  if (bmp == NULL) {
    return 0;
  }

  locked =
      al_lock_bitmap(bmp, NKX_ALLEGRO_ATLAS_FORMAT, ALLEGRO_LOCK_WRITEONLY);
  if (locked == NULL) {
    al_destroy_bitmap(bmp);
    return 0;
  }

  /* The atlas — R,G,B,A bytes; copy row by row using pitch. */
  row = (size_t)width * 4u;
  for (y = 0; y < (int)height; ++y) {
    uint8_t *dst = (uint8_t *)locked->data + (size_t)y * (size_t)locked->pitch;
    memcpy(dst, pixels + (size_t)y * row, row);
  }
  al_unlock_bitmap(bmp);

  {
    int id = nkx_texture_register(bmp);
    if (id == 0) {
      al_destroy_bitmap(bmp);
    }
    return id;
  }
}

void nkx_allegro_texture_destroy(int32_t id) {
  int i;
  if (id <= 0) {
    return;
  }
  for (i = 0; i < g_texture_count; ++i) {
    if (g_textures[i].id == id) {
      al_destroy_bitmap(g_textures[i].bitmap);
      g_textures[i] = g_textures[g_texture_count - 1];
      g_texture_count--;
      return;
    }
  }
}

/* ---------- rendering ---------- */

/* Draws one canonical command.
 * vertices — nkx_vertex[vertex_count];
 * indices  — uint16[]; takes the range [index_offset,
 * index_offset+index_count). texture  — an identifier, 0 means "no
 * texture". */
void nkx_allegro_draw(const void *vertices, int32_t vertex_count,
                      const void *indices, int32_t index_offset,
                      int32_t index_count, int32_t clip_x, int32_t clip_y,
                      int32_t clip_w, int32_t clip_h, int32_t texture) {
  const nkx_vertex *src;
  const uint16_t *isrc;
  ALLEGRO_VERTEX *vs;
  int *idx;
  int32_t i;
  ALLEGRO_BITMAP *target;

  if (vertices == NULL || indices == NULL || vertex_count <= 0 ||
      index_count <= 0) {
    return;
  }

  vs = (ALLEGRO_VERTEX *)malloc(sizeof(ALLEGRO_VERTEX) * (size_t)vertex_count);
  idx = (int *)malloc(sizeof(int) * (size_t)index_count);
  if (vs == NULL || idx == NULL) {
    free(vs);
    free(idx);
    return;
  }

  /* Key point: Nuklear provides UV in the 0..1 range, while Allegro expects
   * texture coordinates in pixels. Without multiplying by the texture size
   * all glyphs sample the top-left corner (solid squares). */
  src = (const nkx_vertex *)vertices;
  {
    ALLEGRO_BITMAP *tex = nkx_texture_lookup(texture);
    float tw = tex != NULL ? (float)al_get_bitmap_width(tex) : 1.0f;
    float th = tex != NULL ? (float)al_get_bitmap_height(tex) : 1.0f;
    for (i = 0; i < vertex_count; ++i) {
      vs[i].x = src[i].x;
      vs[i].y = src[i].y;
      vs[i].z = 0.0f;
      vs[i].u = src[i].u * tw;
      vs[i].v = src[i].v * th;
      vs[i].color = al_map_rgba(src[i].r, src[i].g, src[i].b, src[i].a);
    }
  }

  isrc = (const uint16_t *)indices + index_offset;
  for (i = 0; i < index_count; ++i) {
    idx[i] = (int)isrc[i];
  }

  /* Nuklear atlas is a non-premultiplied mask: RGB is white, coverage is in alpha
   * (RGBA32). Therefore straight-alpha blending SRC_ALPHA/INV_SRC_ALPHA is needed.
   * With ONE/INV_ALPHA (premultiplied), glyphs become solid blocks,
   * because the texel's RGB is not multiplied by its alpha. */
  al_set_blender(ALLEGRO_ADD, ALLEGRO_ALPHA, ALLEGRO_INVERSE_ALPHA);

  al_set_clipping_rectangle((int)clip_x, (int)clip_y, (int)clip_w, (int)clip_h);
  al_draw_indexed_prim(vs, NULL, nkx_texture_lookup(texture), idx,
                       (int)index_count, ALLEGRO_PRIM_TRIANGLE_LIST);

  /* Reset clipping to the current target bounds. */
  target = al_get_target_bitmap();
  al_set_clipping_rectangle(0, 0, al_get_bitmap_width(target),
                            al_get_bitmap_height(target));
  al_set_blender(ALLEGRO_ADD, ALLEGRO_ALPHA, ALLEGRO_INVERSE_ALPHA);

  free(idx);
  free(vs);
}

/* Resets the texture table (when the platform is destroyed). */
void nkx_allegro_shutdown(void) {
  int i;
  for (i = 0; i < g_texture_count; ++i) {
    al_destroy_bitmap(g_textures[i].bitmap);
  }
  free(g_textures);
  g_textures = NULL;
  g_texture_count = 0;
  g_texture_cap = 0;
  g_next_id = 1;
}
