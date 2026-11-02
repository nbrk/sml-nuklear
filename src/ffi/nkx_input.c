/* nkx_input.c — feeding input events to Nuklear.
 *
 * Key codes arrive from SML already as NK_KEY_* values.
 */

#include "nkx_internal.h"

#include <stddef.h>

void nkx_input_motion(void *p, int32_t x, int32_t y) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_input_motion(&c->ctx, (int)x, (int)y);
  }
}

void nkx_input_scroll(void *p, float dx, float dy) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_input_scroll(&c->ctx, nk_vec2(dx, dy));
  }
}

void nkx_input_key(void *p, int32_t key, int32_t down) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_input_key(&c->ctx, (enum nk_keys)key, down != 0 ? nk_true : nk_false);
  }
}

void nkx_input_unicode(void *p, int32_t codepoint) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_input_unicode(&c->ctx, (nk_rune)codepoint);
  }
}

/* button: 0 — left, 1 — middle, 2 — right (matches NK_BUTTON_*). */
void nkx_input_button(void *p, int32_t button, int32_t x, int32_t y,
                      int32_t down) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_input_button(&c->ctx, (enum nk_buttons)button, (int)x, (int)y,
                    down != 0 ? nk_true : nk_false);
  }
}
