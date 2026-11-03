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

/* ---------- images and symbols ---------- */

/* nk_image from a texture identifier (0 — empty image). */
static struct nk_image nkx_image_of(int32_t id) { return nk_image_id((int)id); }

/* Static image filling the widget's entire space. */
void nkx_widget_image(void *p, int32_t id) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_image(&c->ctx, nkx_image_of(id));
  }
}

/* Image button. */
int32_t nkx_widget_button_image(void *p, int32_t id) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_button_image(&c->ctx, nkx_image_of(id)) ? 1 : 0;
}

/* Image button with a label. */
int32_t nkx_widget_button_image_label(void *p, int32_t id, const char *text,
                                      int32_t align) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_button_image_label(&c->ctx, nkx_image_of(id), text, (nk_flags)align)
             ? 1
             : 0;
}

/* Symbol button (without a label). */
int32_t nkx_widget_button_symbol(void *p, int32_t symbol) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_button_symbol(&c->ctx, (enum nk_symbol_type)symbol) ? 1 : 0;
}

/* Symbol button with a label. */
int32_t nkx_widget_button_symbol_label(void *p, int32_t symbol,
                                       const char *text, int32_t align) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_button_symbol_label(&c->ctx, (enum nk_symbol_type)symbol, text,
                                (nk_flags)align)
             ? 1
             : 0;
}

/* Selectable row with an image. Returns the new state. */
int32_t nkx_widget_selectable_image_label(void *p, int32_t id, const char *text,
                                          int32_t align, int32_t value) {
  nkx_ctx *c = (nkx_ctx *)p;
  nk_bool v;
  if (c == NULL) {
    return value;
  }
  v = value != 0 ? nk_true : nk_false;
  (void)nk_selectable_image_label(&c->ctx, nkx_image_of(id), text,
                                  (nk_flags)align, &v);
  return v != 0 ? 1 : 0;
}

/* Menu with an image in the header. When 1, nkx_widget_menu_end is required. */
int32_t nkx_widget_menu_begin_image_label(void *p, const char *title,
                                          int32_t align, int32_t id, float w,
                                          float h) {
  nkx_ctx *c = (nkx_ctx *)p;
  int r;
  if (c == NULL) {
    return 0;
  }
  r = nk_menu_begin_image_label(&c->ctx, title, (nk_flags)align,
                                nkx_image_of(id), nk_vec2(w, h));
  if (r) {
    nkx_popup_ensure_row(c);
  }
  return r ? 1 : 0;
}

/* Menu item with an image. */
int32_t nkx_widget_menu_item_image_label(void *p, int32_t id, const char *title,
                                         int32_t align) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_menu_item_image_label(&c->ctx, nkx_image_of(id), title,
                                  (nk_flags)align)
             ? 1
             : 0;
}

/* ---------- popup / contextual / tooltip ---------- */

/* Popup window. When 1, nkx_popup_end is required. */
int32_t nkx_popup_begin(void *p, int32_t type, const char *title, int32_t flags,
                        float x, float y, float w, float h) {
  nkx_ctx *c = (nkx_ctx *)p;
  int r;
  if (c == NULL) {
    return 0;
  }
  r = nk_popup_begin(&c->ctx, (enum nk_popup_type)type, title, (nk_flags)flags,
                     nk_rect(x, y, w, h));
  if (r) {
    nkx_popup_ensure_row(c);
  }
  return r ? 1 : 0;
}

void nkx_popup_close(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_popup_close(&c->ctx);
  }
}

void nkx_popup_end(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_popup_end(&c->ctx);
  }
}

/* Context menu. When 1, nkx_contextual_end is required. */
int32_t nkx_contextual_begin(void *p, int32_t flags, float w, float h, float bx,
                             float by, float bw, float bh) {
  nkx_ctx *c = (nkx_ctx *)p;
  int r;
  if (c == NULL) {
    return 0;
  }
  r = nk_contextual_begin(&c->ctx, (nk_flags)flags, nk_vec2(w, h),
                          nk_rect(bx, by, bw, bh));
  if (r) {
    nkx_popup_ensure_row(c);
  }
  return r ? 1 : 0;
}

int32_t nkx_contextual_item_label(void *p, const char *text, int32_t align) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_contextual_item_label(&c->ctx, text, (nk_flags)align) ? 1 : 0;
}

int32_t nkx_contextual_item_image_label(void *p, int32_t id, const char *text,
                                        int32_t align) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_contextual_item_image_label(&c->ctx, nkx_image_of(id), text,
                                        (nk_flags)align)
             ? 1
             : 0;
}

void nkx_contextual_end(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_contextual_end(&c->ctx);
  }
}

/* Tooltip under the cursor. */
void nkx_tooltip(void *p, const char *text) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_tooltip(&c->ctx, text);
  }
}

void nkx_tooltip_offset(void *p, const char *text, int32_t pos, float dx,
                        float dy) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_tooltip_offset(&c->ctx, text, (enum nk_tooltip_pos)pos, nk_vec2(dx, dy));
  }
}

/* ---------- canvas: manual drawing and layout space ---------- */

/* Bounds of the current widget; writes x,y,w,h to out[0..3]. */
void nkx_widget_bounds(void *p, float *out) {
  nkx_ctx *c = (nkx_ctx *)p;
  struct nk_rect r;
  if (c == NULL || out == NULL) {
    return;
  }
  r = nk_widget_bounds(&c->ctx);
  out[0] = r.x;
  out[1] = r.y;
  out[2] = r.w;
  out[3] = r.h;
}

/* Cursor position; writes x,y to out[0..1]. */
void nkx_input_mouse_pos(void *p, float *out) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL || out == NULL) {
    return;
  }
  out[0] = c->ctx.input.mouse.pos.x;
  out[1] = c->ctx.input.mouse.pos.y;
}

/* 1 if a mouse button is held. */
int32_t nkx_input_mouse_down(void *p, int32_t button) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_input_is_mouse_down(&c->ctx.input, (enum nk_buttons)button) ? 1 : 0;
}

/* 1 if the window is under the cursor. */
int32_t nkx_input_mouse_hovering_rect(void *p, float bx, float by, float bw,
                                      float bh) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return nk_input_is_mouse_hovering_rect(&c->ctx.input, nk_rect(bx, by, bw, bh))
             ? 1
             : 0;
}

/* Drawing on the current window's canvas. */
void nkx_canvas_fill_circle(void *p, float x, float y, float w, float h,
                            int32_t r, int32_t g, int32_t b, int32_t a) {
  nkx_ctx *c = (nkx_ctx *)p;
  struct nk_command_buffer *out;
  if (c == NULL) {
    return;
  }
  out = nk_window_get_canvas(&c->ctx);
  if (out != NULL) {
    nk_fill_circle(out, nk_rect(x, y, w, h), nk_rgba(r, g, b, a));
  }
}

void nkx_canvas_fill_arc(void *p, float cx, float cy, float radius, float amin,
                         float amax, int32_t r, int32_t g, int32_t b,
                         int32_t a) {
  nkx_ctx *c = (nkx_ctx *)p;
  struct nk_command_buffer *out;
  if (c == NULL) {
    return;
  }
  out = nk_window_get_canvas(&c->ctx);
  if (out != NULL) {
    nk_fill_arc(out, cx, cy, radius, amin, amax, nk_rgba(r, g, b, a));
  }
}

void nkx_canvas_stroke_line(void *p, float x0, float y0, float x1, float y1,
                            float thickness, int32_t r, int32_t g, int32_t b,
                            int32_t a) {
  nkx_ctx *c = (nkx_ctx *)p;
  struct nk_command_buffer *out;
  if (c == NULL) {
    return;
  }
  out = nk_window_get_canvas(&c->ctx);
  if (out != NULL) {
    nk_stroke_line(out, x0, y0, x1, y1, thickness, nk_rgba(r, g, b, a));
  }
}

void nkx_canvas_draw_image(void *p, int32_t id, float x, float y, float w,
                           float h, int32_t r, int32_t g, int32_t b,
                           int32_t a) {
  nkx_ctx *c = (nkx_ctx *)p;
  struct nk_command_buffer *out;
  struct nk_image img;
  if (c == NULL) {
    return;
  }
  out = nk_window_get_canvas(&c->ctx);
  if (out != NULL) {
    img = nkx_image_of(id);
    nk_draw_image(out, nk_rect(x, y, w, h), &img, nk_rgba(r, g, b, a));
  }
}

/* Free layout: layout_space_begin / push / end. */
void nkx_layout_space_begin(void *p, int32_t fmt, float height, int32_t count) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_layout_space_begin(&c->ctx, (enum nk_layout_format)fmt, height,
                          (int)count);
  }
}

void nkx_layout_space_push(void *p, float x, float y, float w, float h) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_layout_space_push(&c->ctx, nk_rect(x, y, w, h));
  }
}

void nkx_layout_space_end(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_layout_space_end(&c->ctx);
  }
}

/* Horizontal separator line (rule). */
void nkx_widget_rule_horizontal(void *p, int32_t r, int32_t g, int32_t b,
                                int32_t a, int32_t rounding) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_rule_horizontal(&c->ctx, nk_rgba(r, g, b, a),
                       rounding != 0 ? nk_true : nk_false);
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

/* ---------- multi-channel chart ----------
 * Chart with multiple series: begin -> (add_slot) -> push_slot* -> end.
 * Returned flags are a bitmask of NK_CHART_HOVERING/CLICKED across all
 * channels. */

/* Opens a chart. count — number of points in each series, min/max — range.
 * 1 — the chart is open and requires nkx_value_chart_end. */
int32_t nkx_value_chart_begin(void *p, int32_t type, int32_t count, float min,
                              float max) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL || count <= 0) {
    return 0;
  }
  return nk_chart_begin(&c->ctx, (enum nk_chart_type)type, (int)count, min, max)
             ? 1
             : 0;
}

/* Adds another channel. Call after begin and before push. */
void nkx_value_chart_add_slot(void *p, int32_t type, int32_t count, float min,
                              float max) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL && count > 0) {
    nk_chart_add_slot(&c->ctx, (enum nk_chart_type)type, (int)count, min, max);
  }
}

/* Adds a point to channel slot. Returns NK_CHART_* flags. */
int32_t nkx_value_chart_push_slot(void *p, float value, int32_t slot) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return (int32_t)nk_chart_push_slot(&c->ctx, value, (int)slot);
}

/* Adds a point to channel zero. */
int32_t nkx_value_chart_push(void *p, float value) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c == NULL) {
    return 0;
  }
  return (int32_t)nk_chart_push(&c->ctx, value);
}

/* Closes the chart. */
void nkx_value_chart_end(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_chart_end(&c->ctx);
  }
}

/* ---------- string editing ---------- */

/* Input filter by identifier from NkKeys (nkx_filter_*). */
static nk_plugin_filter nkx_filter_of(int32_t kind) {
  switch (kind) {
  case 1:
    return nk_filter_ascii;
  case 2:
    return nk_filter_float;
  case 3:
    return nk_filter_decimal;
  case 4:
    return nk_filter_hex;
  case 5:
    return nk_filter_oct;
  case 6:
    return nk_filter_binary;
  default:
    return nk_filter_default;
  }
}

/* Copies the string to a buffer, lets Nuklear edit it, and returns
 * the new string (allocated by nkx_alloc, freed by nkx_free) on change.
 * NULL — no changes or allocation error.
 *
 * State is returned upon content change, not only while the field
 * is active: otherwise the last input was lost at the moment of focus loss (e.g.,
 * when moving to the next field via Tab/Enter).
 */
void *nkx_edit_string(void *p, const char *text, int32_t max_len, int32_t flags,
                      int32_t filter) {
  nkx_ctx *c = (nkx_ctx *)p;
  char *buffer;
  int len;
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

  (void)nk_edit_string_zero_terminated(&c->ctx, (nk_flags)flags, buffer,
                                       max_len, nkx_filter_of(filter));
  if (strcmp(buffer, text) == 0) {
    nkx_free(buffer);
    return NULL;
  }

  out = (char *)nkx_strdup_len(buffer, (uint32_t)strlen(buffer));
  nkx_free(buffer);
  return out;
}

/* Moves focus to the last declared edit widget. */
void nkx_edit_focus(void *p, int32_t flags) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_edit_focus(&c->ctx, (nk_flags)flags);
  }
}

/* Removes focus from the active edit field. */
void nkx_edit_unfocus(void *p) {
  nkx_ctx *c = (nkx_ctx *)p;
  if (c != NULL) {
    nk_edit_unfocus(&c->ctx);
  }
}
