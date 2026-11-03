/* nkx_context.c — Nuklear context creation and frame management.
 *
 * nkx_ctx — a private structure (see nkx_internal.h); SML sees it as void*.
 */

#include "nkx.h"
#include "nkx_draw.h"
#include "nkx_internal.h"

#include <stdlib.h>
#include <string.h>

/* Layout of a canonical vertex: position, texcoord, color. */
static const struct nk_draw_vertex_layout_element nkx_vertex_layout[] = {
    {NK_VERTEX_POSITION, NK_FORMAT_FLOAT, offsetof(nkx_vertex, x)},
    {NK_VERTEX_TEXCOORD, NK_FORMAT_FLOAT, offsetof(nkx_vertex, u)},
    {NK_VERTEX_COLOR, NK_FORMAT_R8G8B8A8, offsetof(nkx_vertex, r)},
    {NK_VERTEX_LAYOUT_END}};

/* Codepoint set by NkKeys.glyph_* identifier.
 * 0 default (Latin-1), 1 cyrillic, 2 chinese, 3 korean. */
static const nk_rune *nkx_glyph_ranges_of(int32_t kind) {
  switch (kind) {
  case 1:
    return nk_font_cyrillic_glyph_ranges();
  case 2:
    return nk_font_chinese_glyph_ranges();
  case 3:
    return nk_font_korean_glyph_ranges();
  default:
    return nk_font_default_glyph_ranges();
  }
}

/* Font config with the current glyph range. nk_font_config() is copied
 * by Nuklear, but range must point to a live array (it is static). */
static struct nk_font_config nkx_font_cfg(const nkx_ctx *c, float height) {
  struct nk_font_config cfg = nk_font_config(height);
  if (c->glyph_ranges != NULL) {
    cfg.range = c->glyph_ranges;
  }
  return cfg;
}

/* Starts the atlas and adds a font of height height from a file or
 * built-in (path == NULL). Returns 1 on success. */
static int nkx_atlas_begin(nkx_ctx *c, const char *path, float height) {
  struct nk_font *f;
  struct nk_font_config cfg = nkx_font_cfg(c, height);
  nk_font_atlas_init_default(&c->atlas);
  nk_font_atlas_begin(&c->atlas);
  /* add_default/add_from_file return a font but do NOT populate
   * atlas.default_font — it must be stored ourselves. */
  if (path != NULL) {
    f = nk_font_atlas_add_from_file(&c->atlas, path, height, &cfg);
  } else {
    f = nk_font_atlas_add_default(&c->atlas, height, &cfg);
  }
  if (f == NULL) {
    nk_font_atlas_clear(&c->atlas);
    return 0;
  }
  c->fonts[0] = f;
  c->font_count = 1;
  c->font = f;
  return 1;
}

/* Bakes the atlas and initializes the Nuklear context and frame buffers.
 * Returns 1 on success. */
static int nkx_atlas_finalize(nkx_ctx *c) {
  int w = 0;
  int h = 0;

  if (c->font_count <= 0) {
    return 0;
  }
  c->atlas_pixels = nk_font_atlas_bake(&c->atlas, &w, &h, NK_FONT_ATLAS_RGBA32);
  if (c->atlas_pixels == NULL || w <= 0 || h <= 0) {
    nk_font_atlas_clear(&c->atlas);
    return 0;
  }
  c->atlas_width = w;
  c->atlas_height = h;
  c->has_font = 1;

  if (!nk_init_default(&c->ctx, &c->font->handle)) {
    nk_font_atlas_clear(&c->atlas);
    return 0;
  }

  nk_buffer_init_default(&c->cmds);
  nk_buffer_init_default(&c->verts);
  nk_buffer_init_default(&c->idx);

  c->cfg.global_alpha = 1.0f;
  c->cfg.shape_AA = NK_ANTI_ALIASING_ON;
  c->cfg.line_AA = NK_ANTI_ALIASING_ON;
  c->cfg.vertex_layout = nkx_vertex_layout;
  c->cfg.vertex_size = sizeof(nkx_vertex);
  c->cfg.vertex_alignment = NK_ALIGNOF(nkx_vertex);
  /* tex_null will be set by nkx_context_end_frame after texture registration. */
  c->cfg.tex_null.texture = nk_handle_id(0);
  c->cfg.tex_null.uv.x = 0.0f;
  c->cfg.tex_null.uv.y = 0.0f;

  c->initialized = 1;
  return 1;
}

/* Two-phase creation: begin + add_font* + finalize.
 * The one-phase create is kept for compatibility (one font). */
void *nkx_context_create_pending(const char *font_path, float font_height,
                                 int32_t glyph_kind) {
  nkx_ctx *c = (nkx_ctx *)calloc(1, sizeof(nkx_ctx));
  if (c == NULL) {
    return NULL;
  }
  c->glyph_ranges = nkx_glyph_ranges_of(glyph_kind);
  if (!nkx_atlas_begin(c, font_path, font_height)) {
    free(c);
    return NULL;
  }
  return (void *)c;
}

/* Selects the atlas codepoint set. Call before finalize/font creation.
 * kind: 0 default, 1 cyrillic, 2 chinese, 3 korean. */
int32_t nkx_context_set_glyph_ranges(void *p, int32_t kind) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL || c->has_font || c->font_count > 0) {
    return 0;
  }
  c->glyph_ranges = nkx_glyph_ranges_of(kind);
  return 1;
}

/* Adds an additional typeface to the not-yet-baked atlas.
 * Returns the font index or -1 on failure. */
int32_t nkx_context_add_font(void *p, const char *font_path,
                             float font_height) {
  nkx_ctx *c = (nkx_ctx *)p;
  struct nk_font *f;
  struct nk_font_config cfg;
  if (c == NULL || c->has_font || c->font_count >= NKX_MAX_FONTS) {
    return -1;
  }
  cfg = nkx_font_cfg(c, font_height);
  if (font_path != NULL) {
    f = nk_font_atlas_add_from_file(&c->atlas, font_path, font_height, &cfg);
  } else {
    f = nk_font_atlas_add_default(&c->atlas, font_height, &cfg);
  }
  if (f == NULL) {
    return -1;
  }
  c->fonts[c->font_count] = f;
  return c->font_count++;
}

/* Completes two-phase creation: bakes the atlas and initializes the context. */
int32_t nkx_context_finalize(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL || c->has_font) {
    return 0;
  }
  return nkx_atlas_finalize(c) ? 1 : 0;
}

/* Creates a context with a single font. font_path == NULL — built-in.
 * Returns NULL on failure. */
void *nkx_context_create(const char *font_path, float font_height,
                         int32_t glyph_kind) {
  void *p = nkx_context_create_pending(font_path, font_height, glyph_kind);
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return NULL;
  }
  if (!nkx_atlas_finalize(c)) {
    free(c);
    return NULL;
  }
  return p;
}

void nkx_context_destroy(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return;
  }
  if (c->initialized) {
    nk_free(&c->ctx);
  }
  nk_buffer_free(&c->cmds);
  nk_buffer_free(&c->verts);
  nk_buffer_free(&c->idx);
  nk_font_atlas_clear(&c->atlas);
  free(c->commands);
  free(c);
}

/* Access to atlas pixels and dimensions (for creating a texture). */
const void *nkx_context_atlas_pixels(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  return c != NULL ? c->atlas_pixels : NULL;
}

/* Copies atlas pixels into the SML buffer; returns the number of copied bytes. */
int32_t nkx_context_atlas_copy(void *p, void *out, int32_t cap) {
  nkx_ctx *c = (nkx_ctx *)p;
  int32_t n;
  if (c == NULL || out == NULL || c->atlas_pixels == NULL) {
    return 0;
  }
  n = (int32_t)(c->atlas_width * c->atlas_height * 4);
  if (n > cap) {
    n = cap;
  }
  memcpy(out, c->atlas_pixels, (size_t)n);
  return n;
}

int32_t nkx_context_atlas_width(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  return c != NULL ? (int32_t)c->atlas_width : 0;
}

int32_t nkx_context_atlas_height(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  return c != NULL ? (int32_t)c->atlas_height : 0;
}

/* Completes atlas baking by binding the texture with identifier id.
 * Called once after nkx_context_create. */
void nkx_context_end_bake(void *p, int32_t texture_id) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL || !c->has_font) {
    return;
  }
  nk_font_atlas_end(&c->atlas, nk_handle_id((int)texture_id), &c->cfg.tex_null);
  nk_style_set_font(&c->ctx, &c->font->handle);
  c->has_font = 2; /* baking completed */
}

/* Switches the active font by index from fonts[] (0 — base). */
void nkx_context_set_font(void *p, int32_t index) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL || index < 0 || index >= c->font_count) {
    return;
  }
  c->font = c->fonts[index];
  if (c->initialized) {
    nk_style_set_font(&c->ctx, &c->font->handle);
  }
}

/* Whether the active font has a glyph for the codepoint (1/0). Used to verify
 * that the atlas is baked with the required set (e.g., Cyrillic). */
int32_t nkx_context_has_glyph(void *p, int32_t codepoint) {
  nkx_ctx *c = (nkx_ctx *)p;
  const struct nk_font_glyph *g;
  if (c == NULL || c->font == NULL) {
    return 0;
  }
  /* nk_font_find_glyph returns a fallback glyph if the codepoint is absent,
   * so we check the codepoint itself. */
  g = nk_font_find_glyph(c->font, (nk_rune)codepoint);
  if (g == NULL || g->codepoint != (nk_rune)codepoint) {
    return 0;
  }
  return 1;
}

/* Height of the active font in pixels. */
float nkx_context_font_height(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL || c->font == NULL) {
    return 0.0f;
  }
  return c->font->handle.height;
}

/* Frame input. */
void nkx_context_begin_input(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_input_begin(&c->ctx);
  }
}

void nkx_context_end_input(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_input_end(&c->ctx);
  }
}

/* Window. flags — bitmask NK_WINDOW_*. */
int32_t nkx_window_begin(void *p, const char *title, float x, float y, float w,
                         float h, int32_t flags) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_begin(&c->ctx, title, nk_rect(x, y, w, h), (nk_flags)flags) ? 1 : 0;
}

void nkx_window_end(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_end(&c->ctx);
  }
}

int32_t nkx_window_is_closed(void *p, const char *name) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_window_is_closed(&c->ctx, name) ? 1 : 0;
}

void nkx_window_close(void *p, const char *name) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_window_close(&c->ctx, name);
  }
}
