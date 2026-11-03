/* nkx_allegro.c — implementation of NK_PLATFORM rendering on top of Allegro 5.
 *
 * This is the only file of the facade that knows both the canonical Nuklear format
 * (nkx_draw.h) and Allegro. It also holds the texture table: SML operates on
 * integer identifiers, and here they correspond to ALLEGRO_BITMAP*.
 *
 * Performance:
 *  - vertex and index buffers are reused between frames and between
 *    commands (no malloc per command);
 *  - for each command, only those vertices are converted that are
 *    referenced by its indices, not the entire frame;
 *  - input events are drained into one flat buffer in a single call, without
 *    fully decoding every event.
 */

#include "nkx.h"
#include "nkx_draw.h"
#include "nkx_internal.h"

#include <allegro5/allegro.h>
#include <allegro5/allegro_primitives.h>

#include <stdint.h>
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

/* Display that must be acknowledged on ALLEGRO_EVENT_DISPLAY_RESIZE and to
 * which the clipboard is attached. One instance per process — just like the table
 * textures above. */
static ALLEGRO_DISPLAY *g_display = NULL;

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

  /* MEMORY_BITMAP — a software surface: each frame it would have to be
   * copied to the GPU. Convert it to a hardware one (if a display exists), so that
   * sampling occurs on the GPU. Without a display, it remains a memory bitmap. */
  al_convert_bitmap(bmp);

  {
    int id = nkx_texture_register(bmp);
    if (id == 0) {
      al_destroy_bitmap(bmp);
    }
    return id;
  }
}

/* Loads an image from disk and returns a texture identifier.
 * 0 — on failure. The loader must be initialized (al_init_image_addon). */
int32_t nkx_allegro_texture_from_file(const char *path) {
  ALLEGRO_BITMAP *bmp;
  int id;
  if (path == NULL) {
    return 0;
  }
  bmp = al_load_bitmap(path);
  if (bmp == NULL) {
    return 0;
  }
  id = nkx_texture_register(bmp);
  if (id == 0) {
    al_destroy_bitmap(bmp);
  }
  return id;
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

/* Reusable frame buffers: one allocation on growth, not per command. */
static ALLEGRO_VERTEX *g_vs = NULL;
static size_t g_vs_cap = 0;
static int *g_idx = NULL;
static size_t g_idx_cap = 0;

static int nkx_ensure_vs(size_t n) {
  ALLEGRO_VERTEX *grown;
  size_t cap;
  if (n <= g_vs_cap) {
    return 1;
  }
  cap = g_vs_cap > 0 ? g_vs_cap : 2048;
  while (cap < n) {
    cap *= 2;
  }
  grown = (ALLEGRO_VERTEX *)realloc(g_vs, cap * sizeof(ALLEGRO_VERTEX));
  if (grown == NULL) {
    return 0;
  }
  g_vs = grown;
  g_vs_cap = cap;
  return 1;
}

static int nkx_ensure_idx(size_t n) {
  int *grown;
  size_t cap;
  if (n <= g_idx_cap) {
    return 1;
  }
  cap = g_idx_cap > 0 ? g_idx_cap : 2048;
  while (cap < n) {
    cap *= 2;
  }
  grown = (int *)realloc(g_idx, cap * sizeof(int));
  if (grown == NULL) {
    return 0;
  }
  g_idx = grown;
  g_idx_cap = cap;
  return 1;
}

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
  ALLEGRO_BITMAP *tex;
  float tw;
  float th;
  int32_t i;
  int32_t min_v;
  int32_t max_v;
  ALLEGRO_BITMAP *target;

  if (vertices == NULL || indices == NULL || vertex_count <= 0 ||
      index_count <= 0) {
    return;
  }

  isrc = (const uint16_t *)indices + index_offset;

  /* Each command covers a contiguous range of indices and references
   * only its own vertex range. We find this range so as not to
   * convert the entire frame for every command. */
  min_v = INT32_MAX;
  max_v = -1;
  for (i = 0; i < index_count; ++i) {
    int32_t v = (int32_t)isrc[i];
    if (v < min_v) {
      min_v = v;
    }
    if (v > max_v) {
      max_v = v;
    }
  }
  if (max_v < 0 || min_v >= vertex_count) {
    return;
  }
  if (max_v >= vertex_count) {
    max_v = vertex_count - 1;
  }
  if (min_v > max_v) {
    return;
  }

  if (!nkx_ensure_vs((size_t)vertex_count) ||
      !nkx_ensure_idx((size_t)index_count)) {
    return;
  }

  /* Nuklear UVs are in 0..1, Allegro expects pixels: multiply by the texture size. */
  tex = nkx_texture_lookup(texture);
  tw = tex != NULL ? (float)al_get_bitmap_width(tex) : 1.0f;
  th = tex != NULL ? (float)al_get_bitmap_height(tex) : 1.0f;

  src = (const nkx_vertex *)vertices;
  for (i = min_v; i <= max_v; ++i) {
    g_vs[i].x = src[i].x;
    g_vs[i].y = src[i].y;
    g_vs[i].z = 0.0f;
    g_vs[i].u = src[i].u * tw;
    g_vs[i].v = src[i].v * th;
    g_vs[i].color = al_map_rgba(src[i].r, src[i].g, src[i].b, src[i].a);
  }

  /* Indices are absolute: converted vertices are at the same addresses. */
  for (i = 0; i < index_count; ++i) {
    g_idx[i] = (int)isrc[i];
  }

  /* The Nuklear atlas — a non-premultiplied mask: RGB is white, coverage is in alpha.
   * Straight-alpha blending SRC_ALPHA/INV_SRC_ALPHA is needed. */
  al_set_blender(ALLEGRO_ADD, ALLEGRO_ALPHA, ALLEGRO_INVERSE_ALPHA);

  /* Nuklear resets the scissor to nk_null_rect = (-8192,-8192,16384,16384)
   * for the "no clipping" mode (popup menus and some subpanels do this).
   * Allegro intersects the rectangle with the target, and negative coordinates
   * produce an empty area — so all menu content silently disappeared.
   * We normalize the clip to the target bounds. */
  target = al_get_target_bitmap();
  {
    int tw_i = al_get_bitmap_width(target);
    int th_i = al_get_bitmap_height(target);
    int cx = clip_x;
    int cy = clip_y;
    int cw = clip_w;
    int ch = clip_h;

    if (cx < 0) {
      cw += cx;
      cx = 0;
    }
    if (cy < 0) {
      ch += cy;
      cy = 0;
    }
    if (cw < 0) {
      cw = 0;
    }
    if (ch < 0) {
      ch = 0;
    }
    if (cx + cw > tw_i) {
      cw = tw_i - cx;
    }
    if (cy + ch > th_i) {
      ch = th_i - cy;
    }
    if (cw > 0 && ch > 0) {
      al_set_clipping_rectangle(cx, cy, cw, ch);
    } else {
      al_set_clipping_rectangle(0, 0, 0, 0);
    }
  }
  al_draw_indexed_prim(g_vs, NULL, tex, g_idx, (int)index_count,
                       ALLEGRO_PRIM_TRIANGLE_LIST);

  /* Reset clipping to the current target bounds. */
  al_set_clipping_rectangle(0, 0, al_get_bitmap_width(target),
                            al_get_bitmap_height(target));
  al_set_blender(ALLEGRO_ADD, ALLEGRO_ALPHA, ALLEGRO_INVERSE_ALPHA);
}

/* Resets the texture table and frame buffers (on platform destruction). */
void nkx_allegro_shutdown(void) {
  int i;
  g_display = NULL;
  for (i = 0; i < g_texture_count; ++i) {
    al_destroy_bitmap(g_textures[i].bitmap);
  }
  free(g_textures);
  g_textures = NULL;
  g_texture_count = 0;
  g_texture_cap = 0;
  g_next_id = 1;

  free(g_vs);
  g_vs = NULL;
  g_vs_cap = 0;
  free(g_idx);
  g_idx = NULL;
  g_idx_cap = 0;
}

/* ---------- window, event queue, vsync ---------- */

/* Hints vertical synchronization to Allegro before display creation. */
void nkx_allegro_set_vsync(int32_t on) {
  al_set_new_display_option(ALLEGRO_VSYNC, on != 0 ? 1 : 0, ALLEGRO_SUGGEST);
}

/* ---------- clipboard for the edit field ----------
 *
 * Nuklear expects copy/paste plugins in ctx.clip. We implement them here: this is
 * the only place where both nk_context (via nkx_ctx) and the display
 * Allegro are available. SML attaches them to the context by calling
 * nkx_allegro_attach_clipboard.
 */

static void nkx_allegro_clip_copy(nk_handle userdata, const char *text,
                                  int len) {
  char *buffer;
  (void)userdata;
  if (g_display == NULL || text == NULL || len < 0) {
    return;
  }
  buffer = (char *)malloc((size_t)len + 1u);
  if (buffer == NULL) {
    return;
  }
  memcpy(buffer, text, (size_t)len);
  buffer[len] = '\0';
  (void)al_set_clipboard_text(g_display, buffer);
  free(buffer);
}

static void nkx_allegro_clip_paste(nk_handle userdata,
                                   struct nk_text_edit *edit) {
  char *text;
  (void)userdata;
  if (g_display == NULL || edit == NULL) {
    return;
  }
  text = al_get_clipboard_text(g_display);
  if (text != NULL) {
    nk_textedit_paste(edit, text, (int)strlen(text));
    al_free(text);
  }
}

/* Attaches the clipboard plugins to the Nuklear context. */
void nkx_allegro_attach_clipboard(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return;
  }
  c->ctx.clip.userdata = nk_handle_ptr(c);
  c->ctx.clip.copy = nkx_allegro_clip_copy;
  c->ctx.clip.paste = nkx_allegro_clip_paste;
}

/* Allows/disallows window resizing. Call before creating the
 * display: the flag is applied in al_create_display. */
void nkx_allegro_set_resizable(int32_t on) {
  int flags = al_get_new_display_flags();
  if (on != 0) {
    flags |= ALLEGRO_RESIZABLE;
  } else {
    flags &= ~ALLEGRO_RESIZABLE;
  }
  al_set_new_display_flags(flags);
}

void *nkx_allegro_queue_create(void) { return (void *)al_create_event_queue(); }

void nkx_allegro_queue_destroy(void *queue) {
  if (queue != NULL) {
    al_destroy_event_queue((ALLEGRO_EVENT_QUEUE *)queue);
  }
}

void nkx_allegro_queue_register_display(void *queue, void *display) {
  if (queue != NULL && display != NULL) {
    g_display = (ALLEGRO_DISPLAY *)display;
    al_register_event_source(
        (ALLEGRO_EVENT_QUEUE *)queue,
        al_get_display_event_source((ALLEGRO_DISPLAY *)display));
  }
}

void nkx_allegro_queue_register_keyboard(void *queue) {
  if (queue != NULL) {
    al_register_event_source((ALLEGRO_EVENT_QUEUE *)queue,
                             al_get_keyboard_event_source());
  }
}

void nkx_allegro_queue_register_mouse(void *queue) {
  if (queue != NULL) {
    al_register_event_source((ALLEGRO_EVENT_QUEUE *)queue,
                             al_get_mouse_event_source());
  }
}

/* ---------- draining events into a flat buffer ----------
 *
 * Slot format (8 x int32), must match the decoder in
 * NkPlatformAllegro:
 *   [0] event kind
 *   [1..7] event fields
 *
 * Kinds:
 *   1 MOVE(x,y), 2 DOWN(button,x,y), 3 UP(button,x,y),
 *   4 SCROLL(dz,dw), 5 KEY_DOWN(nk_key), 6 KEY_UP(nk_key),
 *   7 CHAR(codepoint), 8 RESIZE(w,h), 9 CLOSE.
 *
 * Key codes — enum nk_keys values (see NkKeys/nkx_enum_assert.c). */
enum {
  NKX_EV_MOVE = 1,
  NKX_EV_DOWN = 2,
  NKX_EV_UP = 3,
  NKX_EV_SCROLL = 4,
  NKX_EV_KEY_DOWN = 5,
  NKX_EV_KEY_UP = 6,
  NKX_EV_CHAR = 7,
  NKX_EV_RESIZE = 8,
  NKX_EV_CLOSE = 9
};

#define NKX_EV_STRIDE 8

/* Allegro keycode -> enum nk_keys; -1 — key not needed by Nuklear. */
static int32_t nkx_key_from_allegro(int kc) {
  switch (kc) {
  case ALLEGRO_KEY_LSHIFT:
  case ALLEGRO_KEY_RSHIFT:
    return 1; /* NK_KEY_SHIFT */
  case ALLEGRO_KEY_LCTRL:
  case ALLEGRO_KEY_RCTRL:
    return 2; /* NK_KEY_CTRL */
  case ALLEGRO_KEY_DELETE:
    return 3; /* NK_KEY_DEL */
  case ALLEGRO_KEY_ENTER:
  case ALLEGRO_KEY_PAD_ENTER:
    return 4; /* NK_KEY_ENTER */
  case ALLEGRO_KEY_TAB:
    return 5; /* NK_KEY_TAB */
  case ALLEGRO_KEY_BACKSPACE:
    return 6; /* NK_KEY_BACKSPACE */
  case ALLEGRO_KEY_UP:
    return 10; /* NK_KEY_UP */
  case ALLEGRO_KEY_DOWN:
    return 11; /* NK_KEY_DOWN */
  case ALLEGRO_KEY_LEFT:
    return 12; /* NK_KEY_LEFT */
  case ALLEGRO_KEY_RIGHT:
    return 13; /* NK_KEY_RIGHT */
  case ALLEGRO_KEY_ALT:
  case ALLEGRO_KEY_ALTGR:
    return 30; /* NK_KEY_ALT */
  default:
    return -1;
  }
}

/* Allegro mouse button -> enum nk_buttons (0 left, 1 middle, 2 right). */
static int32_t nkx_button_from_allegro(int b) {
  switch (b) {
  case 1:
    return 0; /* ALLEGRO_MOUSE_BUTTON_LEFT */
  case 3:
    return 1; /* ALLEGRO_MOUSE_BUTTON_MIDDLE */
  case 2:
    return 2; /* ALLEGRO_MOUSE_BUTTON_RIGHT */
  default:
    return -1;
  }
}

/* Drains the queue into out (cap slots of 8 int32). Returns the number of
 * written events; the remainder of the queue will be taken by the next call. */
int32_t nkx_allegro_poll_events(void *queue, int32_t *out, int32_t cap) {
  ALLEGRO_EVENT ev;
  int32_t n = 0;

  if (queue == NULL || out == NULL || cap <= 0) {
    return 0;
  }

  while (n < cap && al_get_next_event((ALLEGRO_EVENT_QUEUE *)queue, &ev)) {
    int32_t *slot = out + (int32_t)n * NKX_EV_STRIDE;
    int emit = 1;
    int32_t key;

    memset(slot, 0, sizeof(int32_t) * NKX_EV_STRIDE);

    switch (ev.type) {
    case ALLEGRO_EVENT_MOUSE_AXES:
      if (ev.mouse.dz != 0 || ev.mouse.dw != 0) {
        slot[0] = NKX_EV_SCROLL;
        slot[1] = (int32_t)ev.mouse.dz;
        slot[2] = (int32_t)ev.mouse.dw;
      } else {
        slot[0] = NKX_EV_MOVE;
        slot[1] = (int32_t)ev.mouse.x;
        slot[2] = (int32_t)ev.mouse.y;
      }
      break;
    case ALLEGRO_EVENT_MOUSE_BUTTON_DOWN:
    case ALLEGRO_EVENT_MOUSE_BUTTON_UP: {
      int32_t b = nkx_button_from_allegro((int)ev.mouse.button);
      if (b < 0) {
        emit = 0;
      } else {
        slot[0] = ev.type == ALLEGRO_EVENT_MOUSE_BUTTON_DOWN ? NKX_EV_DOWN
                                                             : NKX_EV_UP;
        slot[1] = b;
        slot[2] = (int32_t)ev.mouse.x;
        slot[3] = (int32_t)ev.mouse.y;
      }
      break;
    }
    case ALLEGRO_EVENT_KEY_DOWN:
    case ALLEGRO_EVENT_KEY_UP:
      key = nkx_key_from_allegro((int)ev.keyboard.keycode);
      if (key < 0) {
        emit = 0; /* printable characters come via KEY_CHAR */
      } else {
        slot[0] =
            ev.type == ALLEGRO_EVENT_KEY_DOWN ? NKX_EV_KEY_DOWN : NKX_EV_KEY_UP;
        slot[1] = key;
      }
      break;
    case ALLEGRO_EVENT_KEY_CHAR:
      if (ev.keyboard.unichar < 32) {
        emit = 0; /* control characters are handled as keys */
      } else {
        slot[0] = NKX_EV_CHAR;
        slot[1] = (int32_t)ev.keyboard.unichar;
      }
      break;
    case ALLEGRO_EVENT_DISPLAY_CLOSE:
      slot[0] = NKX_EV_CLOSE;
      break;
    case ALLEGRO_EVENT_DISPLAY_RESIZE:
      /* Without confirmation, Allegro blocks further resizing and the window
       * "gets stuck". We confirm and report the new sizes upward. */
      if (g_display != NULL) {
        al_acknowledge_resize(g_display);
      }
      slot[0] = NKX_EV_RESIZE;
      slot[1] = (int32_t)ev.display.width;
      slot[2] = (int32_t)ev.display.height;
      break;
    default:
      emit = 0;
      break;
    }

    if (emit) {
      ++n;
    }
  }
  return n;
}
