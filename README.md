# sml-nuklear

Bindings to the [Nuklear](https://github.com/Immediate-Mode-UI/Nuklear) library
for the SML language. Target compiler — MLton, platforms — Linux and BSD.

## Idea

Nuklear is an immediate-mode GUI. The bindings stay close to the original API,
but are idiomatic for SML:

- all state is hidden in an opaque `NkContext.t`;
- data are pure values (`NkVec2.t`, `NkRect.t`, `NkEvent.t`);
- widgets with custom state work **value-in/value-out**:
  accept the current value and return an `option` of the new one, so the application
  state remains immutable.

The core is not tied to a specific graphics library: it depends only on
the `NK_PLATFORM` contract. Currently there is one implementation — `NkPlatformAllegro`
on top of [sml-allegro](https://github.com/nbrk/sml-allegro).

All the “glue” is minimal C: `nkx_*` (Nuklear core) and `nkx_allegro_*`
(renderer and textures). SML uses only the stable MLton FFI
(`_import`), without varargs.

## Documentation

- [plans/ARCHITECTURE.md](plans/ARCHITECTURE.md) — architecture, layers, contract
  `NK_PLATFORM`, canonical drawing format.
- [plans/FFI_CONVENTIONS.md](plans/FFI_CONVENTIONS.md) — C facade and FFI rules.
- [plans/TODO.md](plans/TODO.md) — work plan and status.
- [CODING_STYLE.md](CODING_STYLE.md) — SML style guide, mandatory for all code.

## Layout

```text
vendor/nuklear/           vendored nuklear.h (one NK_IMPLEMENTATION unit)
vendor/sml-allegro/       checkout of sml-allegro with Allegro bindings (platform backend)
src/ffi/                  C facade: nkx_* (core) and nkx_allegro_* (renderer)
src/<module>/             Idiomatic Nk* modules, one type t per structure
src/platform/NK_PLATFORM.sig  host platform contract
src/platform_allegro/     the only implementation on top of sml-allegro
src/backend/              NkBackendFn functor and platform selection
example/                  port of the official Nuklear demo (Button/Basic/Grid + Overview)
bench/                    frame cost benchmark
test/                     unit tests of pure modules and a context smoke test
```

## Demo

![sml-nuklear demo](docs/example.png)

```sh
make && ./example-bin   # interactive demo
make bench              # ms/frame benchmark on a heavy interface
```

The demo is a port of the official `example/extended.c` from the Nuklear repository:
windows **Button Demo**, **Basic Demo**, and **Grid Demo** plus an **Overview** window
with the remaining API widgets. It also serves as a test of the bindings:

- images and icons: `nk_image`, `button_image`, image menus, image combo,
  selecting an image from a popup grid;
- popups, context menus, and tooltips;
- symbol buttons (`NkKeys.symbol_xxx`);
- several font faces (14/18/20/22) from one atlas
  (`NkContext.set_font`, `NkBackend.create_with_fonts`);
- Cyrillic out of the box: the default atlas is baked with a range of
  Latin+Cyrillic (`NkKeys.glyph_cyrillic`), selectable via `NkContext.create` /
  `NkBackend.create_with_glyphs`; Grid Demo has a Cyrillic label and an edit
  field (Russian for "Hello, world"), and `NkContext.has_glyph` is checked;
- multi-channel chart (`NkValue.chart`), a “moving” sparkline
  (`NkValue.plot` with changing values), and input filters
  (`NkEdit.edit_string_filtered`: float/hex/binary/...);
- custom pie menu on canvas: `NkCanvas.fill_circle/fill_arc/draw_image`
  and `NkInput.mouse_pos` — the closest analog of `ui_piemenu` from the original;
- menu bar, toggle/radio buttons, combo, checkboxes, progress;
- edit fields and a multiline editor;
- int/real sliders, properties, color picker, chart, separator rule;
- scrolling group, flex layout `row_begin/push/end`;
- text alignments, colored text, `label_wrap`, color button;
- switching between three themes via combo.

Assets (icons and images) are in `example/assets/`.

## Build

Requirements: MLton 20241230 or newer, a C compiler, Allegro 5 with addons,
`pkg-config`. `sml-allegro` must be located in `vendor/sml-allegro` (a checkout or
symlink of the [sml-allegro](https://github.com/nbrk/sml-allegro) repository).

```sh
make          # builds example
make test     # builds and runs the tests
make clean
```

Allegro flags are taken from `pkg-config`. `sml-allegro` is linked in its entirety,
so all its addons are linked; the Nuklear core needs only core and primitives.

## Usage

```sml
val backend =
  NkBackend.create
    { width = 640, height = 480, title = "demo"
    , font_path = SOME "vendor/font/FiraCode-Regular.ttf"  (* NONE — built-in *)
    , font_height = 14.0
    }
val ctx = NkBackend.context backend

fun step (state, alive) =
  if not alive then ()
  else
    let
      val () = NkContext.begin_input ctx
      val () = NkBackend.pump_input backend
      val () = NkContext.end_input ctx
      val state' = draw_ui ctx state
      val () = NkBackend.clear { r = 16, g = 32, b = 48, a = 255 } backend
      val () = NkBackend.render backend
      val () = NkBackend.flip backend
    in step (state', NkBackend.is_alive backend) end
```

Full example at [example/main.sml](example/main.sml).

## Adding a new platform

1. Implement `NK_PLATFORM` (window, `time`, `poll_events: t -> NkEvent.t list`,
   `create_texture`/`destroy_texture`, `clear`, `draw`).
2. Implement the C adapter `draw` in the canonical `nkx_draw.h` format (20-byte
   vertex `x,y,u,v,rgba`; `uint16` indices; clipping rectangle).
3. Replace the line in [src/backend/NkBackend.sml](src/backend/NkBackend.sml) with
   your functor.

The core, widgets, and application code do not change. Mentions of `Al*`
are allowed only in `src/platform_allegro/` and `nkx_allegro.c`.

## Status

- [x] `NK_PLATFORM` abstraction layer.
- [x] Nuklear C core (`nkx_*`), canonical drawing format, `_Static_assert`.
- [x] Context, input, window, layout, basic widgets, slider, edit.
- [x] `NkPlatformAllegro` and the `nkx_allegro.c` renderer (indices, clipping,
      RGBA → bitmap).
- [x] `NkBackendFn`, example, and unit/smoke tests.
- [x] Expanded widget set: combo, property, color picker, chart,
      groups, tree, menu bar.
- [x] `NkStyle`: three built-in themes and geometry configuration.
- [x] Image widgets: textures from file, `nk_image`, image buttons/menus/
      combo, `selectable_image`.
- [x] Multiple font faces in one atlas (`set_font`).
- [x] Popup, context menus, and tooltip.
- [x] Symbol buttons (`NK_SYMBOL_*`).
- [x] Manual drawing: `NkCanvas` (circles/arcs/lines/images) and `NkInput`.
- [x] Cyrillic: glyph ranges (`NkKeys.glyph_*`), Latin+Cyrillic by default.
- [x] Window resize: `ALLEGRO_RESIZABLE`, `al_acknowledge_resize`, `NkEvent.RESIZE`.
- [x] Text input: filters (`NkEdit.edit_string_filtered`), `focus`/`unfocus`,
      clipboard via `NK_PLATFORM.attach_context`.
- [x] Charts: multi-channel `NkValue.chart`, `chart_hovering/clicked` flags.
- [x] Removed dead code (image combo without a signature, unused symbols).
- [x] Demo: 1040×880 window (everything fits), sparkline, Cyrillic in
      labels and the edit field; tests `test_glyphs`/`test_cyrillic_edit`.
- [x] Rendering and input optimization (reusable buffers, GPU atlas,
      batched event draining, vsync).
- [ ] IME, system mouse cursor, DPI.

## API conformance

| Nuklear                          | SML                                |
| -------------------------------- | ---------------------------------- |
| `nk_init_default`                | `NkContext.create`                 |
| `nk_input_begin/end`             | `NkContext.begin_input/end_input`  |
| `nk_input_*`                     | `NkBackend.pump_input`             |
| `nk_begin` / `nk_end`            | `NkWindow.begin` / `NkWindow.end_` |
| `nk_layout_row_*`                | `NkLayout.row_*`                   |
| `nk_label`                       | `NkWidget.label`                   |
| `nk_button_label`                | `NkWidget.button`                  |
| `nk_checkbox_label`              | `NkWidget.checkbox`                |
| `nk_option_label`                | `NkWidget.option`                  |
| `nk_slider_float`                | `NkValue.slider_real`              |
| `nk_propertyi` / `nk_propertyf`  | `NkValue.property_int/real`        |
| `nk_color_picker`                | `NkValue.color_picker`             |
| `nk_plot`                        | `NkValue.plot`                     |
| `nk_chart_begin/push/end`        | `NkValue.chart`                    |
| `nk_combo_begin_label` + items   | `NkValue.combo`                    |
| `nk_edit_string_zero_terminated` | `NkEdit.edit_string`               |
| `nk_edit_string` + `nk_filter_*` | `NkEdit.edit_string_filtered`      |
| `nk_edit_focus/unfocus`          | `NkEdit.focus/unfocus`             |
| `nk_group_begin/end`             | `NkWindow.group_begin/end`         |
| `nk_tree_push_hashed` / `_pop`   | `NkWindow.tree` / `tree_pop`       |
| `nk_menubar_*`, `nk_menu_*`      | `NkWindow.menubar_*`, `menu_*`     |
| `nk_image`, `nk_button_image*`   | `NkWidget.image`, `button_image*`  |
| `nk_button_symbol*`              | `NkWidget.button_symbol*`          |
| `nk_popup_begin/end`             | `NkWindow.popup_begin/end`         |
| `nk_contextual_*`                | `NkWindow.contextual_*`            |
| `nk_tooltip*`                    | `NkWidget.tooltip*`                |
| `nk_fill_circle/arc/line`        | `NkCanvas.*`                       |
| `nk_input_*` (state reading)  | `NkInput.*`                        |
| `nk_style_set_font`              | `NkContext.set_font`               |
| `nk_style_from_table`            | `NkStyle.apply_theme`              |
| `nk_convert` + `nk_draw_foreach` | `NkBackend.render`                 |

## Performance

Profiling the demo identified and eliminated four sources of stuttering when
dragging a window:

1. **The renderer converted the entire frame for every command** and for each command
   performed two `malloc` calls. Now the vertex/index buffers are reused between
   frames, and only the vertex range referenced by
   the command's indices is converted (`nkx_allegro_draw`).
2. **The font atlas was an `ALLEGRO_MEMORY_BITMAP`** — sampling occurred in
   a software surface. After writing pixels,
   `al_convert_bitmap` is called, and the texture moves to the GPU.
3. **Polling input for every event** allocated a buffer and decoded all fields
   (dozens of FFI calls). Now `nkx_allegro_poll_events` drains the queue into
   one flat buffer in a single call, and SML parses the ready slots; "noisy"
   `MOUSE_AXES` without buttons are collapsed into a single `MOUSE_MOVE`.
4. **There was no vsync.** `nkx_allegro_set_vsync` is enabled before creating the display,
   plus the demo loop has pacing to ~60 FPS.

An input bug was also fixed: `KEY_DOWN` was translated as `CHAR`, so
Backspace/arrows/Enter did not reach Nuklear.

Benchmark (`make bench`, 60 rows × 4 widgets + chart, render-only without `flip`):

```text
bench: 400 frames render-only in 431.9 ms
bench: 1.08 ms/frame, ~926 fps CPU-only
```

## License

BSD 3-Clause License. Copyright (c) 2026, Nikolay Burkov <nbrk@linklevel.net>.
See `LICENSE`. Vendored Nuklear and the Fira Code font keep their own licenses.
