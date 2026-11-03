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

void nkx_layout_row(void *p, int32_t fmt, float height, int32_t cols,
                    const float *ratios) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_layout_row(&c->ctx, (enum nk_layout_format)fmt, height, (int)cols,
                  ratios);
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

/* Colored text. align — NK_TEXT_*, color — components 0..255. */
void nkx_widget_label_colored(void *p, const char *text, int32_t align,
                              int32_t r, int32_t g, int32_t b, int32_t a) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_label_colored(&c->ctx, text, (nk_flags)align, nk_rgba(r, g, b, a));
  }
}

/* Selectable row (tab/list item). Returns the new state. */
int32_t nkx_widget_selectable_label(void *p, const char *text, int32_t align,
                                    int32_t value) {
  nkx_ctx *c = (nkx_ctx *)p;
  nk_bool v;
  if (c == NULL) {
    return value;
  }
  v = value != 0 ? nk_true : nk_false;
  (void)nk_selectable_label(&c->ctx, text, (nk_flags)align, &v);
  return v != 0 ? 1 : 0;
}

/* Color swatch button. */
int32_t nkx_widget_button_color(void *p, int32_t r, int32_t g, int32_t b,
                                int32_t a) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_button_color(&c->ctx, nk_rgba(r, g, b, a)) ? 1 : 0;
}

/* ---------- groups, tree, menus ---------- */

/* Popup panels (menus, combo, context menu) do not inherit the parent's
 * layout: if the user has not called nk_layout_row_* explicitly, the panel's
 * row.columns == 0, and nk_widget() yields a degenerate rectangle — items
 * are drawn "into nowhere". We ensure a single-column row by default:
 * row height is the font plus the menu's vertical padding. */
static void nkx_popup_ensure_row(nkx_ctx *c) {
  struct nk_window *win;
  float height;

  if (c == NULL) {
    return;
  }
  win = c->ctx.current;
  if (win == NULL || win->layout == NULL) {
    return;
  }
  if (win->layout->row.columns != 0) {
    return;
  }
  height =
      c->ctx.style.font->height + 2.0f * c->ctx.style.window.menu_padding.y;
  nk_layout_row_dynamic(&c->ctx, height, 1);
}

/* Scrolling group. When 1, the matching nkx_widget_group_end is required. */
int32_t nkx_widget_group_begin(void *p, const char *title, int32_t flags) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_group_begin(&c->ctx, title, (nk_flags)flags) ? 1 : 0;
}

void nkx_widget_group_end(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_group_end(&c->ctx);
  }
}

/* Collapsible tree branch. When 1, the matching nkx_widget_tree_pop is required.
 * seed — unique branch identifier within the frame. */
int32_t nkx_widget_tree(void *p, int32_t type, const char *title,
                        int32_t minimized, int32_t seed) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_tree_push_hashed(&c->ctx, (enum nk_tree_type)type, title,
                             minimized != 0 ? NK_MINIMIZED : NK_MAXIMIZED,
                             title, (int)strlen(title), (int)seed)
             ? 1
             : 0;
}

void nkx_widget_tree_pop(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_tree_pop(&c->ctx);
  }
}

void nkx_widget_menubar_begin(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_menubar_begin(&c->ctx);
  }
}

void nkx_widget_menubar_end(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_menubar_end(&c->ctx);
  }
}

/* Dropdown menu. When 1, the matching nkx_widget_menu_end is required. */
int32_t nkx_widget_menu_begin(void *p, const char *title, int32_t align,
                              float w, float h) {
  nkx_ctx *c = (nkx_ctx *)p;
  int r;
  if (c == NULL) {
    return 0;
  }
  r = nk_menu_begin_label(&c->ctx, title, (nk_flags)align, nk_vec2(w, h));
  if (r) {
    nkx_popup_ensure_row(c);
  }
  return r ? 1 : 0;
}

int32_t nkx_widget_menu_item(void *p, const char *title, int32_t align) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  /* The row is guaranteed in menu_begin; nk_panel_alloc_space itself advances to
   * the next one when row.index exhausts columns. */
  return nk_menu_item_label(&c->ctx, title, (nk_flags)align) ? 1 : 0;
}

void nkx_widget_menu_end(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_menu_end(&c->ctx);
  }
}

/* ---------- abstract combo ---------- */

/* Opens a combo with the selected item's label. When 1, a matching end is needed
 * nkx_widget_combo_end. */
int32_t nkx_widget_combo_begin(void *p, const char *selected, float w,
                               float h) {
  nkx_ctx *c = (nkx_ctx *)p;
  int r;
  if (c == NULL) {
    return 0;
  }
  r = nk_combo_begin_label(&c->ctx, selected, nk_vec2(w, h));
  if (r) {
    nkx_popup_ensure_row(c);
  }
  return r ? 1 : 0;
}

int32_t nkx_widget_combo_item(void *p, const char *label) {
  nkx_ctx *c = (nkx_ctx *)p;
  int r;
  if (c == NULL) {
    return 0;
  }
  nkx_popup_ensure_row(c);
  r = nk_combo_item_label(&c->ctx, label, NK_TEXT_LEFT);
  return r ? 1 : 0;
}

void nkx_widget_combo_end(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_combo_end(&c->ctx);
  }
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

/* Integer slider. Returns the new value. */
int32_t nkx_value_slider_int(void *p, int32_t min, int32_t max, int32_t step,
                             int32_t value) {
  nkx_ctx *c = (nkx_ctx *)p;
  int v;
  if (c == NULL) {
    return value;
  }
  v = (int)value;
  nk_slider_int(&c->ctx, (int)min, &v, (int)max, (int)(step > 0 ? step : 1));
  return (int32_t)v;
}

/* Property (number with increment buttons). Returns the new value. */
int32_t nkx_value_property_int(void *p, const char *name, int32_t min,
                               int32_t value, int32_t max, int32_t step) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return value;
  }
  return (int32_t)nk_propertyi(&c->ctx, name, (int)min, (int)value, (int)max,
                               (int)step, 1.0f);
}

float nkx_value_property_real(void *p, const char *name, float min, float value,
                              float max, float step) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return value;
  }
  return nk_propertyf(&c->ctx, name, min, value, max, step, 0.1f);
}

/* Color picker. Input and result are RGBA in 0..1 (4 floats each). */
void nkx_value_color_picker(void *p, const float *rgba, int32_t alpha,
                            float *out) {
  nkx_ctx *c = (nkx_ctx *)p;
  struct nk_colorf col;
  if (out == NULL) {
    return;
  }
  col.r = rgba != NULL ? rgba[0] : 0.0f;
  col.g = rgba != NULL ? rgba[1] : 0.0f;
  col.b = rgba != NULL ? rgba[2] : 0.0f;
  col.a = rgba != NULL ? rgba[3] : 1.0f;
  if (c != NULL) {
    col = nk_color_picker(&c->ctx, col, alpha != 0 ? NK_RGBA : NK_RGB);
  }
  out[0] = col.r;
  out[1] = col.g;
  out[2] = col.b;
  out[3] = col.a;
}

/* Chart. values — count floats; offset — window shift. */
void nkx_value_plot(void *p, int32_t type, const float *values, int32_t count,
                    int32_t offset) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL || values == NULL || count <= 0) {
    return;
  }
  nk_plot(&c->ctx, (enum nk_chart_type)type, values, (int)count, (int)offset);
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
