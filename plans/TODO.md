# Work plan: sml-nuklear

Execution order is topological. Each item is one verifiable result.

## Foundation

- [x] Create the repository skeleton: `Makefile`, `sources.mlb`, directories `src/`,
      `example/`, `test/`, `plans/`.
- [x] Vendor `vendor/nuklear/nuklear.h`; connect the submodule
      `vendor/sml-allegro` and its `src/sources.mlb`.
- [x] Fix the canonical draw format in `src/ffi/nkx_draw.h`
      with `_Static_assert` for the vertex size and offsets.
- [x] Configure `Makefile`: `pkg-config` for Allegro, building the C facade into
      `build/`, MLton flags (`allowFFI true`), targets `all`/`test`/`clean`.
- [x] Write `sources.mlb` in topological order.

## Platform abstraction layer

- [x] `NK_PLATFORM.sig`: contract (create/destroy/flip/should_close/size/time/
      poll_events/create_texture/destroy_texture/clear/draw), one type `t`.
- [x] `NkEvent` (`NK_EVENT.sig`/`NkEvent.sml`): canonical input events.
- [x] `NK_BACKEND.sig` and `NkBackendFn` (`NkBackend.fun`): a functor over
      `NK_PLATFORM`, assembling context, font, input and rendering.
- [x] `NkBackend.sml`: `structure NkBackend = NkBackendFn (NkPlatformAllegro)`.

## C facade of the core

- [x] `nkx.h` and `nkx_draw.h`: common declarations.
- [x] `nkx_common.c`: `nkx_alloc`, `nkx_free`, `nkx_strdup_len`.
- [x] `nkx_nuklear.c` + `nkx_nuklear_config.h`: `NK_IMPLEMENTATION`,
      single Nuklear configuration.
- [x] `nkx_context.c`: creation/destruction, atlas, `begin_input`/`end_input`,
      window.
- [x] `nkx_input.c`: motion, button, scroll, key, unicode.
- [x] `nkx_widget.c`: layout, label, button, checkbox, option, progress,
      slider, edit_string.
- [x] `nkx_draw.c`: frame conversion, command cache, buffer copying.

## Allegro platform implementation

- [x] `NkPlatformAllegro.sml`: `NK_PLATFORM` on top of `sml-allegro`
      (display, queue, primitives, clipboard).
- [x] `nkx_allegro.c`: RGBA → `ALLEGRO_BITMAP`, texture table,
      `al_draw_indexed_prim` + `al_set_clipping_rectangle`, `clear`.
- [x] Translation of `AlEvent.t` into `NkEvent.t`; accumulation of the `should_close` flag;
      draining `AlEventQueue.next` into a list.

## Core SML modules

- [x] `NkError` (`NUKLEAR of string`).
- [x] `NkVec2`, `NkRect`, `NkKeys`, `NkEvent`.
- [x] `NkContext`, `NkWindow`, `NkLayout`, `NkWidget`, `NkValue`, `NkEdit`.
- [x] `NkBackend` (functor + platform selection).

## Constants and checks

- [x] `nkx_enum_assert.c`: `_Static_assert` for keys, text, windows, edit.
- [x] Synchronize numeric values in `NkKeys` with the header.

## Example and tests

- [x] `example/main.sml`: frame loop (window, label, edit, slider, checkbox).
- [x] `test/Tests.sml`: `NkVec2`, `NkRect`, `NkEvent`, `NkKeys`, smoke test
      of the context.
- [x] `test/sources.mlb` and the `make test` target.
- [ ] Smoke test of `NkPlatformAllegro` under Xvfb (Xvfb required).

## Documentation

- [x] `README.md`: idea, build, `NK_PLATFORM` layer, `nk_*` → `Nk*` table,
      instructions for adding a new platform.
- [x] Note the `sml-allegro` dependency only inside `NkPlatformAllegro`.

## API extension (done)

- [x] `NkStyle`: themes (dark/light/amber) and configuration of padding/rounding.
- [x] Widgets: combo, property (int/real), color picker, plot,
      scrolling groups, tree, menu bar.
- [x] `NkWidget`: colored text, color button, selectable row.
- [x] `NkLayout.row` with width proportions.
- [x] Demo `example/main.sml`: port of the official `example/extended.c`
      (Button Demo, Basic Demo, Grid Demo) plus an Overview window with all
      API widgets; three themes.

## Performance (done)

- [x] Renderer: reusable vertex/index buffers, conversion of only
      the command's vertices (was O(commands × vertices) with malloc per command).
- [x] GPU font atlas via `al_convert_bitmap`.
- [x] Batch event draining in C without decoding all fields.
- [x] vsync + main loop frame pacing.
- [x] Fixed translation of `KEY_DOWN` → `NkEvent.KEY_DOWN` (was `CHAR`).
- [x] `bench/` and `make bench` for ms/frame benchmarks.

## API completeness for the official demo (done)

- [x] Image widgets and texture loading from file: `NkWidget.image`,
      `button_image(_label)`, `selectable_image`, image menu and image combo.
- [x] Multiple font faces in one atlas: `NkContext.create_pending`/
      `add_font`/`finalize`/`set_font`, `NkBackend.create_with_fonts`.
- [x] Popup (`NkWindow.popup_begin/close/end`), context menus
      (`NkWindow.contextual_*`), tooltip (`NkWidget.tooltip*`).
- [x] Symbol buttons (`NK_SYMBOL_*`, `NkWidget.button_symbol*`).
- [x] Manual drawing: `NkCanvas` (fill_circle/arc/stroke_line/draw_image)
      and `NkInput` (mouse_pos/down/hovering) for pie menu and custom widgets.
- [x] Flex layout `layout_space_begin/push/end`.
- [x] Port of `example/extended.c` with icons, images, popup, menus and
      pie menu (assets in `example/assets/`).

## API coverage (done)

- [x] Cyrillic: `nk_font_cyrillic_glyph_ranges`, `NkContext.set_glyph_ranges`,
      `NkKeys.glyph_*`; Latin+Cyrillic is used by default.
- [x] Window resize: flag `ALLEGRO_RESIZABLE`, `al_acknowledge_resize` on
      `DISPLAY_RESIZE`, event `NkEvent.RESIZE` (no longer lost).
- [x] Text input: filters `nk_filter_*` (`NkEdit.edit_string_filtered`),
      `edit_focus`/`edit_unfocus`, clipboard (`nkx_allegro_attach_clipboard`).
      Result is returned when the string actually changes, not only on `NK_EDIT_ACTIVE`.
- [x] Charts: `nk_chart_begin/add_slot/push_slot/end` — `NkValue.chart`,
      flags `NkKeys.chart_hovering/chart_clicked`.
- [x] Removed dead code: image combo (without signature), unused.
- [x] `NkContext.has_glyph` — check for glyph presence (Cyrillic etc.).
- [x] Demo: 1040×880 window, moving sparkline, Cyrillic in labels and
      text field.
- [x] Cyrillic tests: `test_glyphs` (glyph presence in the atlas) and
      `test_cyrillic_edit` (label + text field in the frame).

## Next steps

- [ ] IME, system cursor, DPI.
- [ ] Links (`nk_link_*`), knobs, toggle, drag, `nk_draw_list_*`.
- [ ] `nk_style_push/pop_*`, cursors, `nk_window_set_*`/`is_*`.
