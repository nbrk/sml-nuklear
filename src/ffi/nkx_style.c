/* nkx_style.c — Nuklear themes.
 *
 * Nuklear sets colors with the NK_COLOR_* table, so themes are expressed
 * by rebuilding this table. Additionally configured are rounding and
 * internal padding — what one most often wants to change for a demo.
 */

#include "nkx_internal.h"

#include <string.h>

/* Index in the style table (matches enum nk_style_colors). */
#define NKX_STYLE_TEXT 0
#define NKX_STYLE_WINDOW 1
#define NKX_STYLE_HEADER 2
#define NKX_STYLE_BORDER 3
#define NKX_STYLE_BUTTON 4
#define NKX_STYLE_BUTTON_HOVER 5
#define NKX_STYLE_BUTTON_ACTIVE 6
#define NKX_STYLE_TOGGLE 7
#define NKX_STYLE_TOGGLE_HOVER 8
#define NKX_STYLE_TOGGLE_CURSOR 9
#define NKX_STYLE_SELECT 10
#define NKX_STYLE_SELECT_ACTIVE 11
#define NKX_STYLE_SLIDER 12
#define NKX_STYLE_SLIDER_CURSOR 13
#define NKX_STYLE_SLIDER_CURSOR_HOVER 14
#define NKX_STYLE_SLIDER_CURSOR_ACTIVE 15
#define NKX_STYLE_PROPERTY 16
#define NKX_STYLE_EDIT 17
#define NKX_STYLE_EDIT_CURSOR 18
#define NKX_STYLE_COMBO 19
#define NKX_STYLE_CHART 20
#define NKX_STYLE_CHART_COLOR 21
#define NKX_STYLE_CHART_COLOR_HIGHLIGHT 22
#define NKX_STYLE_SCROLLBAR 23
#define NKX_STYLE_SCROLLBAR_CURSOR 24
#define NKX_STYLE_SCROLLBAR_CURSOR_HOVER 25
#define NKX_STYLE_SCROLLBAR_CURSOR_ACTIVE 26
#define NKX_STYLE_TAB_HEADER 27
#define NKX_STYLE_KNOB 28
#define NKX_STYLE_KNOB_CURSOR 29
#define NKX_STYLE_KNOB_CURSOR_HOVER 30
#define NKX_STYLE_KNOB_CURSOR_ACTIVE 31
#define NKX_STYLE_COUNT 32

/* Fills a table entry with components 0..255. */
static void nkx_style_put(struct nk_color *t, int i, int r, int g, int b,
                          int a) {
  if (i < 0 || i >= NKX_STYLE_COUNT) {
    return;
  }
  t[i] = nk_rgba(r, g, b, a);
}

/* Dark blue theme (demo default). */
static void nkx_style_theme_dark(struct nk_color *t) {
  nkx_style_put(t, NKX_STYLE_TEXT, 235, 240, 248, 255);
  nkx_style_put(t, NKX_STYLE_WINDOW, 28, 34, 46, 255);
  nkx_style_put(t, NKX_STYLE_HEADER, 40, 50, 68, 255);
  nkx_style_put(t, NKX_STYLE_BORDER, 70, 84, 108, 255);
  nkx_style_put(t, NKX_STYLE_BUTTON, 46, 58, 78, 255);
  nkx_style_put(t, NKX_STYLE_BUTTON_HOVER, 60, 76, 102, 255);
  nkx_style_put(t, NKX_STYLE_BUTTON_ACTIVE, 78, 100, 134, 255);
  nkx_style_put(t, NKX_STYLE_TOGGLE, 46, 58, 78, 255);
  nkx_style_put(t, NKX_STYLE_TOGGLE_HOVER, 60, 76, 102, 255);
  nkx_style_put(t, NKX_STYLE_TOGGLE_CURSOR, 96, 170, 255, 255);
  nkx_style_put(t, NKX_STYLE_SELECT, 55, 70, 94, 255);
  nkx_style_put(t, NKX_STYLE_SELECT_ACTIVE, 72, 116, 176, 255);
  nkx_style_put(t, NKX_STYLE_SLIDER, 46, 58, 78, 255);
  nkx_style_put(t, NKX_STYLE_SLIDER_CURSOR, 96, 170, 255, 255);
  nkx_style_put(t, NKX_STYLE_SLIDER_CURSOR_HOVER, 120, 186, 255, 255);
  nkx_style_put(t, NKX_STYLE_SLIDER_CURSOR_ACTIVE, 150, 202, 255, 255);
  nkx_style_put(t, NKX_STYLE_PROPERTY, 40, 50, 68, 255);
  nkx_style_put(t, NKX_STYLE_EDIT, 38, 47, 63, 255);
  nkx_style_put(t, NKX_STYLE_EDIT_CURSOR, 235, 240, 248, 255);
  nkx_style_put(t, NKX_STYLE_COMBO, 46, 58, 78, 255);
  nkx_style_put(t, NKX_STYLE_CHART, 46, 58, 78, 255);
  nkx_style_put(t, NKX_STYLE_CHART_COLOR, 255, 168, 76, 255);
  nkx_style_put(t, NKX_STYLE_CHART_COLOR_HIGHLIGHT, 255, 210, 140, 255);
  nkx_style_put(t, NKX_STYLE_SCROLLBAR, 38, 47, 63, 255);
  nkx_style_put(t, NKX_STYLE_SCROLLBAR_CURSOR, 70, 88, 114, 255);
  nkx_style_put(t, NKX_STYLE_SCROLLBAR_CURSOR_HOVER, 90, 112, 144, 255);
  nkx_style_put(t, NKX_STYLE_SCROLLBAR_CURSOR_ACTIVE, 110, 138, 176, 255);
  nkx_style_put(t, NKX_STYLE_TAB_HEADER, 40, 50, 68, 255);
  nkx_style_put(t, NKX_STYLE_KNOB, 38, 47, 63, 255);
  nkx_style_put(t, NKX_STYLE_KNOB_CURSOR, 96, 170, 255, 255);
  nkx_style_put(t, NKX_STYLE_KNOB_CURSOR_HOVER, 120, 186, 255, 255);
  nkx_style_put(t, NKX_STYLE_KNOB_CURSOR_ACTIVE, 150, 202, 255, 255);
}

/* Light theme. */
static void nkx_style_theme_light(struct nk_color *t) {
  nkx_style_put(t, NKX_STYLE_TEXT, 30, 34, 42, 255);
  nkx_style_put(t, NKX_STYLE_WINDOW, 244, 246, 250, 255);
  nkx_style_put(t, NKX_STYLE_HEADER, 222, 228, 238, 255);
  nkx_style_put(t, NKX_STYLE_BORDER, 176, 186, 200, 255);
  nkx_style_put(t, NKX_STYLE_BUTTON, 226, 232, 242, 255);
  nkx_style_put(t, NKX_STYLE_BUTTON_HOVER, 210, 220, 234, 255);
  nkx_style_put(t, NKX_STYLE_BUTTON_ACTIVE, 190, 206, 228, 255);
  nkx_style_put(t, NKX_STYLE_TOGGLE, 226, 232, 242, 255);
  nkx_style_put(t, NKX_STYLE_TOGGLE_HOVER, 210, 220, 234, 255);
  nkx_style_put(t, NKX_STYLE_TOGGLE_CURSOR, 52, 122, 210, 255);
  nkx_style_put(t, NKX_STYLE_SELECT, 206, 218, 236, 255);
  nkx_style_put(t, NKX_STYLE_SELECT_ACTIVE, 150, 186, 236, 255);
  nkx_style_put(t, NKX_STYLE_SLIDER, 214, 222, 234, 255);
  nkx_style_put(t, NKX_STYLE_SLIDER_CURSOR, 52, 122, 210, 255);
  nkx_style_put(t, NKX_STYLE_SLIDER_CURSOR_HOVER, 72, 138, 220, 255);
  nkx_style_put(t, NKX_STYLE_SLIDER_CURSOR_ACTIVE, 92, 154, 230, 255);
  nkx_style_put(t, NKX_STYLE_PROPERTY, 232, 238, 246, 255);
  nkx_style_put(t, NKX_STYLE_EDIT, 236, 242, 250, 255);
  nkx_style_put(t, NKX_STYLE_EDIT_CURSOR, 30, 34, 42, 255);
  nkx_style_put(t, NKX_STYLE_COMBO, 226, 232, 242, 255);
  nkx_style_put(t, NKX_STYLE_CHART, 232, 238, 246, 255);
  nkx_style_put(t, NKX_STYLE_CHART_COLOR, 220, 120, 40, 255);
  nkx_style_put(t, NKX_STYLE_CHART_COLOR_HIGHLIGHT, 240, 160, 90, 255);
  nkx_style_put(t, NKX_STYLE_SCROLLBAR, 214, 222, 234, 255);
  nkx_style_put(t, NKX_STYLE_SCROLLBAR_CURSOR, 186, 198, 214, 255);
  nkx_style_put(t, NKX_STYLE_SCROLLBAR_CURSOR_HOVER, 168, 184, 204, 255);
  nkx_style_put(t, NKX_STYLE_SCROLLBAR_CURSOR_ACTIVE, 150, 170, 194, 255);
  nkx_style_put(t, NKX_STYLE_TAB_HEADER, 222, 228, 238, 255);
  nkx_style_put(t, NKX_STYLE_KNOB, 214, 222, 234, 255);
  nkx_style_put(t, NKX_STYLE_KNOB_CURSOR, 52, 122, 210, 255);
  nkx_style_put(t, NKX_STYLE_KNOB_CURSOR_HOVER, 72, 138, 220, 255);
  nkx_style_put(t, NKX_STYLE_KNOB_CURSOR_ACTIVE, 92, 154, 230, 255);
}

/* Warm amber theme. */
static void nkx_style_theme_amber(struct nk_color *t) {
  nkx_style_put(t, NKX_STYLE_TEXT, 248, 238, 220, 255);
  nkx_style_put(t, NKX_STYLE_WINDOW, 44, 34, 24, 255);
  nkx_style_put(t, NKX_STYLE_HEADER, 64, 48, 32, 255);
  nkx_style_put(t, NKX_STYLE_BORDER, 110, 84, 52, 255);
  nkx_style_put(t, NKX_STYLE_BUTTON, 74, 56, 38, 255);
  nkx_style_put(t, NKX_STYLE_BUTTON_HOVER, 96, 72, 46, 255);
  nkx_style_put(t, NKX_STYLE_BUTTON_ACTIVE, 124, 94, 58, 255);
  nkx_style_put(t, NKX_STYLE_TOGGLE, 74, 56, 38, 255);
  nkx_style_put(t, NKX_STYLE_TOGGLE_HOVER, 96, 72, 46, 255);
  nkx_style_put(t, NKX_STYLE_TOGGLE_CURSOR, 240, 176, 64, 255);
  nkx_style_put(t, NKX_STYLE_SELECT, 88, 66, 44, 255);
  nkx_style_put(t, NKX_STYLE_SELECT_ACTIVE, 140, 100, 52, 255);
  nkx_style_put(t, NKX_STYLE_SLIDER, 74, 56, 38, 255);
  nkx_style_put(t, NKX_STYLE_SLIDER_CURSOR, 240, 176, 64, 255);
  nkx_style_put(t, NKX_STYLE_SLIDER_CURSOR_HOVER, 250, 194, 92, 255);
  nkx_style_put(t, NKX_STYLE_SLIDER_CURSOR_ACTIVE, 255, 210, 128, 255);
  nkx_style_put(t, NKX_STYLE_PROPERTY, 64, 48, 32, 255);
  nkx_style_put(t, NKX_STYLE_EDIT, 60, 46, 32, 255);
  nkx_style_put(t, NKX_STYLE_EDIT_CURSOR, 248, 238, 220, 255);
  nkx_style_put(t, NKX_STYLE_COMBO, 74, 56, 38, 255);
  nkx_style_put(t, NKX_STYLE_CHART, 64, 48, 32, 255);
  nkx_style_put(t, NKX_STYLE_CHART_COLOR, 96, 200, 170, 255);
  nkx_style_put(t, NKX_STYLE_CHART_COLOR_HIGHLIGHT, 130, 224, 196, 255);
  nkx_style_put(t, NKX_STYLE_SCROLLBAR, 60, 46, 32, 255);
  nkx_style_put(t, NKX_STYLE_SCROLLBAR_CURSOR, 100, 76, 50, 255);
  nkx_style_put(t, NKX_STYLE_SCROLLBAR_CURSOR_HOVER, 124, 96, 62, 255);
  nkx_style_put(t, NKX_STYLE_SCROLLBAR_CURSOR_ACTIVE, 150, 116, 74, 255);
  nkx_style_put(t, NKX_STYLE_TAB_HEADER, 64, 48, 32, 255);
  nkx_style_put(t, NKX_STYLE_KNOB, 60, 46, 32, 255);
  nkx_style_put(t, NKX_STYLE_KNOB_CURSOR, 240, 176, 64, 255);
  nkx_style_put(t, NKX_STYLE_KNOB_CURSOR_HOVER, 250, 194, 92, 255);
  nkx_style_put(t, NKX_STYLE_KNOB_CURSOR_ACTIVE, 255, 210, 128, 255);
}

/* Applies a theme: 0 — dark, 1 — light, 2 — amber. */
void nkx_style_apply(void *p, int32_t theme) {
  nkx_ctx *c = (nkx_ctx *)p;
  struct nk_color table[NKX_STYLE_COUNT];
  if (c == NULL) {
    return;
  }
  memset(table, 0, sizeof(table));
  switch (theme) {
  case 1:
    nkx_style_theme_light(table);
    break;
  case 2:
    nkx_style_theme_amber(table);
    break;
  default:
    nkx_style_theme_dark(table);
    break;
  }
  nk_style_from_table(&c->ctx, table);
  /* The font survives a table change, but nk_style_from_table does not touch it,
   * so there is no need to restore it. */
}

/* Configures geometry: rounding and padding. */
void nkx_style_configure(void *p, float rounding, float padding_x,
                         float padding_y, float spacing) {
  nkx_ctx *c = (nkx_ctx *)p;
  struct nk_style *s;
  if (c == NULL) {
    return;
  }
  s = &c->ctx.style;
  s->window.rounding = rounding;
  s->window.padding = nk_vec2(padding_x, padding_y);
  s->window.spacing = nk_vec2(spacing, spacing);
  s->window.group_padding = nk_vec2(padding_x, padding_y);
  s->window.popup_padding = nk_vec2(padding_x, padding_y);
  s->window.combo_padding = nk_vec2(padding_x, padding_y);
  s->window.menu_padding = nk_vec2(padding_x, padding_y);
  s->window.scrollbar_size = nk_vec2(11.0f, 11.0f);

  s->button.rounding = rounding;
  s->slider.rounding = rounding;
  s->progress.rounding = rounding;
  s->edit.rounding = rounding;
  s->property.rounding = rounding;
  s->combo.rounding = rounding;
  s->chart.rounding = rounding;
  s->scrollv.rounding = rounding;
  s->scrollh.rounding = rounding;
}

/* Recolors the "active" elements (cursors of toggles and sliders,
 * selection, chart line) to the given color. Components 0..255.
 * The theme sets the base, the accent is what the user changes with the picker. */
void nkx_style_set_accent(void *p, int32_t r, int32_t g, int32_t b, int32_t a) {
  nkx_ctx *c = (nkx_ctx *)p;
  struct nk_style *s;
  struct nk_color accent;
  struct nk_color hover;
  struct nk_color active;

  if (c == NULL) {
    return;
  }
  s = &c->ctx.style;
  accent = nk_rgba(r, g, b, a);
  hover = nk_rgba((nk_byte)NK_MIN(255, r + 24), (nk_byte)NK_MIN(255, g + 24),
                  (nk_byte)NK_MIN(255, b + 24), a);
  active = nk_rgba((nk_byte)NK_MIN(255, r + 48), (nk_byte)NK_MIN(255, g + 48),
                   (nk_byte)NK_MIN(255, b + 48), a);

  s->checkbox.cursor_normal = nk_style_item_color(accent);
  s->checkbox.cursor_hover = nk_style_item_color(hover);
  s->option.cursor_normal = nk_style_item_color(accent);
  s->option.cursor_hover = nk_style_item_color(hover);

  s->slider.bar_filled = accent;
  s->slider.cursor_normal = nk_style_item_color(accent);
  s->slider.cursor_hover = nk_style_item_color(hover);
  s->slider.cursor_active = nk_style_item_color(active);

  s->selectable.normal_active = nk_style_item_color(accent);
  s->selectable.hover_active = nk_style_item_color(accent);
  s->selectable.pressed_active = nk_style_item_color(active);

  s->progress.cursor_normal = nk_style_item_color(accent);
  s->progress.cursor_hover = nk_style_item_color(hover);
  s->progress.cursor_active = nk_style_item_color(active);

  s->chart.color = accent;
  s->chart.selected_color = hover;
}
