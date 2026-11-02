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

## Next steps

- [ ] `NkStyle`: configuring colors, padding, rounding.
- [ ] Widgets: combo, property, color picker, groups, trees, popup.
- [ ] Image widgets via texture identifiers.
- [ ] IME, system cursor, DPI.
