/* nkx_widget.c — basic Nuklear widgets.
 *
 * All strings come from SML null-terminated (MLton passes string as
 * char*, appending a null byte). Stateful widgets return the new
 * value directly: passing out-pointers via MLton FFI is inconvenient, while
 * returning a scalar is simpler and requires no temporary buffers.
 */

#include "nkx.h"
#include "nkx_internal.h"

#include <string.h>

/* ---------- layout ---------- */

void nkx_layout_row_static(void *p, float height, int32_t item_width,
                           int32_t cols) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_layout_row_static(&c->ctx, height, (int)item_width, (int)cols);
  }
}

void nkx_layout_row_dynamic(void *p, float height, int32_t cols) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_layout_row_dynamic(&c->ctx, height, (int)cols);
  }
}

void nkx_layout_row_begin(void *p, int32_t fmt, float row_height,
                          int32_t cols) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_layout_row_begin(&c->ctx, (enum nk_layout_format)fmt, row_height,
                        (int)cols);
  }
}

void nkx_layout_row_push(void *p, float value) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_layout_row_push(&c->ctx, value);
  }
}

void nkx_layout_row_end(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_layout_row_end(&c->ctx);
  }
}

void nkx_layout_spacing(void *p, int32_t cols) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_spacing(&c->ctx, (int)cols);
  }
}

/* ---------- widgets ---------- */

void nkx_widget_label(void *p, const char *text, int32_t align) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_label(&c->ctx, text, (nk_flags)align);
  }
}

void nkx_widget_label_wrap(void *p, const char *text) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_label_wrap(&c->ctx, text);
  }
}

int32_t nkx_widget_button(void *p, const char *text) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_button_label(&c->ctx, text) ? 1 : 0;
}

/* checkbox: returns the new value 0/1. */
int32_t nkx_widget_checkbox(void *p, const char *text, int32_t value) {
  nkx_ctx *c = (nkx_ctx *)p;
  nk_bool active;
  if (c == NULL) {
    return value;
  }
  active = value != 0 ? nk_true : nk_false;
  (void)nk_checkbox_label(&c->ctx, text, &active);
  return active != 0 ? 1 : 0;
}

/* option (radio): returns 1 if selected. */
int32_t nkx_widget_option(void *p, const char *text, int32_t active) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return active;
  }
  return nk_option_label(&c->ctx, text, active != 0 ? nk_true : nk_false) ? 1
                                                                          : 0;
}

/* progress: returns the new value in the range 0..max. */
int32_t nkx_widget_progress(void *p, int32_t value, int32_t max) {
  nkx_ctx *c = (nkx_ctx *)p;
  nk_size v;
  if (c == NULL || max <= 0) {
    return value;
  }
  v = (nk_size)(value < 0 ? 0 : value);
  nk_progress(&c->ctx, &v, (nk_size)max, nk_false);
  return (int32_t)v;
}

/* ---------- value: slider ----------
 * Returns the new value; SML determines change by comparison. */
float nkx_value_slider_real(void *p, float min, float max, float step,
                            float value) {
  nkx_ctx *c = (nkx_ctx *)p;
  float v;
  if (c == NULL) {
    return value;
  }
  v = value;
  nk_slider_float(&c->ctx, min, &v, max, step);
  return v;
}

/* ---------- string editing ---------- */

/* Copies the string to a buffer, lets Nuklear edit it, and returns
 * the new string (allocated by nkx_alloc, freed by nkx_free) on change.
 * NULL — no changes or allocation error.
 */
void *nkx_edit_string(void *p, const char *text, int32_t max_len,
                      int32_t flags) {
  nkx_ctx *c = (nkx_ctx *)p;
  char *buffer;
  int len;
  nk_flags result;
  char *out;

  if (c == NULL || max_len <= 0) {
    return NULL;
  }
  buffer = (char *)nkx_alloc((uint32_t)max_len + 1u);
  if (buffer == NULL) {
    return NULL;
  }
  len = (int)strlen(text);
  if (len > max_len) {
    len = max_len;
  }
  memcpy(buffer, text, (size_t)len);
  buffer[len] = '\0';

  result = nk_edit_string_zero_terminated(&c->ctx, (nk_flags)flags, buffer,
                                          max_len, nk_filter_default);
  if ((result & NK_EDIT_ACTIVE) == 0) {
    nkx_free(buffer);
    return NULL;
  }

  out = (char *)nkx_strdup_len(buffer, (uint32_t)strlen(buffer));
  nkx_free(buffer);
  return out;
}
