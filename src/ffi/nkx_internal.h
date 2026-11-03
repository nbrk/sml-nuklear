/* nkx_internal.h — private state of the Nuklear C core.
 *
 * Not part of the public contract: SML sees nkx_ctx only as void*.
 * The frame buffers and drawing command cache also live here.
 */

#ifndef NKX_INTERNAL_H
#define NKX_INTERNAL_H

#include <stddef.h>
#include <stdint.h>

#include "nkx_nuklear_config.h"

/* One canonical drawing command (see nkx_draw.h). */
typedef struct nkx_cmd {
  uint32_t index_offset;
  uint32_t index_count;
  int32_t clip[4]; /* x, y, w, h */
  int32_t texture; /* nk_handle.id; 0 — no texture */
} nkx_cmd;

/* Maximum typefaces: body, large text, heading, title. */
#define NKX_MAX_FONTS 4

typedef struct nkx_ctx {
  struct nk_context ctx;
  struct nk_buffer cmds;
  struct nk_buffer verts;
  struct nk_buffer idx;
  struct nk_convert_config cfg;

  struct nk_font_atlas atlas;
  struct nk_font *fonts[NKX_MAX_FONTS]; /* owned by the atlas */
  int font_count;
  struct nk_font *font; /* current font; always one of fonts[] */
  /* Set of codepoints baked into the atlas. Default — Latin + Cyrillic. */
  const nk_rune *glyph_ranges;
  const void *atlas_pixels;
  int atlas_width;
  int atlas_height;
  int has_font;

  nkx_cmd *commands;
  int command_count;
  int command_cap;

  int initialized;
} nkx_ctx;

#endif /* NKX_INTERNAL_H */
