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
on top of [sml-allegro](../sml-allegro).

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
vendor/sml-allegro/       submodule with Allegro bindings (platform backend)
src/ffi/                  C facade: nkx_* (core) and nkx_allegro_* (renderer)
src/<module>/             Idiomatic Nk* modules, one type t per structure
src/platform/NK_PLATFORM.sig  host platform contract
src/platform_allegro/     the only implementation on top of sml-allegro
src/backend/              NkBackendFn functor and platform selection
example/                  frame loop
test/                     unit tests of pure modules and a context smoke test
```

## Build

Requirements: MLton 20241230 or newer, a C compiler, Allegro 5 with addons,
`pkg-config`. `sml-allegro` must be located in `vendor/sml-allegro` (submodule or
symlink).

```sh
make          # builds example
make test     # builds and runs the tests
make clean
```

Allegro flags are taken from `pkg-config`. `sml-allegro` is linked in its entirety,
so all its addons are linked; the Nuklear core needs only core and primitives.

## Usage

```sml
val backend = NkBackend.create { width = 640, height = 480, title = "demo" }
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
- [ ] Extension of the widget set (combo, property, color pickers, groups,
      trees) and `NkStyle` style.
- [ ] IME, mouse cursor, DPI.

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
| `nk_edit_string_zero_terminated` | `NkEdit.edit_string`               |
| `nk_convert` + `nk_draw_foreach` | `NkBackend.render`                 |
