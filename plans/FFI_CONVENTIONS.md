# FFI Conventions

The document fixes the rules of the raw FFI layer of SML bindings to Nuklear. It supplements
`plans/ARCHITECTURE.md`.

## 1. Boundaries

- The only source of external calls is the C facade of the `src/ffi` directory.
- SML modules declare `_import` only to facade symbols `nkx_*`.
- Direct import of `nk_*` from Nuklear is forbidden: all Nuklear specifics are hidden in
  one place.
- `_export` is not used: input is polled via `NK_PLATFORM.poll_events`,
  Nuklear callbacks are not needed.
- The core (`nkx_*`, except `nkx_allegro.c`) knows nothing about the platform or the graphics
  library. Dependency on Allegro is allowed only in `nkx_allegro.c`.

## 2. Symbol naming

- Prefix `nkx_`, then scope and action: `nkx_context_begin_input`,
  `nkx_window_begin`, `nkx_widget_button`.
- One facade file per scope: `nkx_context.c`, `nkx_window.c`, `nkx_widget.c`.
- `nkx_common.c` — memory and errors only.
- `nkx_nuklear.c` — the only translation unit with `#define NK_IMPLEMENTATION`.
- `nkx_draw.c` — output of canonical draw commands.
- `nkx_allegro.c` — implementation of `NK_PLATFORM.draw` on Allegro.

## 3. Types at the boundary

- Scalar fixed-width types only: `int32_t`, `uint32_t`,
  `uint8_t`, `uint16_t`, `float`, `double`, `bool` via `int32_t`.
- Pointers — `void*` or `const void*`.
- Nuklear structures **do not cross the boundary by value**:
  - `nk_vec2` — as a pair `float x, float y`;
  - `nk_rect` — as a quadruple `float x, y, w, h`;
  - `nk_color` — as a quadruple `float r, g, b, a`.
- Strings are passed with an explicit length (`nkx_strdup_len`) or null-terminated,
  if the facade allocates them.

## 4. Canonical draw format

The format is defined in `nkx_draw.h` and is mandatory for all implementations
`NK_PLATFORM`:

- Vertex — 20 bytes: `float x, y, u, v; uint8 r, g, b, a`.
  `_Static_assert` checks the size and offsets.
- Indices are `uint16_t`.
- Command: number of vertices, number of indices, clipping rectangle
  (`int32_t x, y, w, h`) and `int32_t texture` (0 — no texture).

The `NK_PLATFORM.draw` implementation on Allegro uses
`al_draw_indexed_prim` (indices) and `al_set_clipping_rectangle` (clipping) —
the `sml-allegro` functions are insufficient for this, so they are called directly in
`nkx_allegro.c`. After the command, clipping is reset.

### 4.1 Texture coordinates and font texture

Two mandatory rules without which the font is drawn as squares:

- **Nuklear UVs are normalized (0..1), Allegro expects pixels.** In `ALLEGRO_VERTEX`
  the `u`/`v` fields are specified in texture pixels, so the adapter multiplies
  `uv * (width, height)` of the texture.
- **The font atlas must be RGBA with an alpha channel.** The bitmap is created with
  `ALLEGRO_PIXEL_FORMAT_RGBA_8888` and the `ALLEGRO_MEMORY_BITMAP` flag, pixels
  are written via `al_lock_bitmap(..., RGBA_8888, WRITEONLY)` taking `pitch` into account.
  Before drawing, `al_set_blender(ALLEGRO_ADD, ALLEGRO_ONE,
  ALLEGRO_INVERSE_ALPHA)`.
- Filtering — nearest neighbor (no `MAG_LINEAR`/`MIN_LINEAR`), otherwise glyphs
  "float".

The facade outputs command data in contiguous buffers:

- `int32_t nkx_draw_cmd_count(void* ctx);`
- `int32_t nkx_draw_cmd_vertex_count(void* ctx, int32_t cmd);`
- `int32_t nkx_draw_cmd_index_count(void* ctx, int32_t cmd);`
- `const void* nkx_draw_cmd_vertices(void* ctx, int32_t cmd);`
- `const uint16_t* nkx_draw_cmd_indices(void* ctx, int32_t cmd);`
- `void nkx_draw_cmd_clip(void* ctx, int32_t cmd, int32_t* out_rect);`
- `int32_t nkx_draw_cmd_texture(void* ctx, int32_t cmd);`

SML copies the contiguous buffer as a whole, not vertex by vertex.

## 5. Context state

- The C adapter keeps `nk_context`, command, vertex and index buffers, as well as
  a texture table (id → `ALLEGRO_BITMAP*`) in a private structure.
- SML sees it as `void*` inside `NkContext.t`.
- Buffers are reused between frames; freed on `destroy`.

## 6. Input

- Input is translated into canonical `NkEvent.t` by the `NK_PLATFORM` implementation.
- The core accepts scalars: `nkx_input_motion(void*, float x, float y)`,
  `nkx_input_button(void*, int32_t button, int32_t down)`,
  `nkx_input_scroll(void*, float dx, float dy)`,
  `nkx_input_key(void*, int32_t key, int32_t down)`,
  `nkx_input_unicode(void*, int32_t codepoint)`.
- Mapping of `NkEvent`/`NkKeys` key codes to Nuklear is encapsulated in
  `NkBackendFn`, and translation of platform events into `NkEvent` is in the implementation
  `NK_PLATFORM`.

## 7. Widgets with custom state

- Text editing: the facade copies the string into a buffer, calls Nuklear and
  returns the new string via `char*`, freed by `AlFfi.free_string`,
  or `NULL` if there are no changes.
- Slider/property: take the current value and return the new one via an out flag:
  `int32_t nkx_value_slider_real(nkx_ctx*, float min, float max, float step,
  float value, float* out)`; return `1` — the value has changed.

## 8. Errors

- Functions that create a resource return `void*` and `NULL` on failure.
- Nuklear has no `errno`; on `NULL`, SML raises `NkError.NUKLEAR`.
- Platform errors (including Allegro) are translated by the `NK_PLATFORM` implementation into
  `NkError.NUKLEAR`.

## 9. Memory and ownership

- Resource ownership is expressed by a handle with a pointer, a release function and
  an MLton finalizer (following the `AlFfi` pattern).
- `destroy` is idempotent; access to the pointer only through a closed check;
  accessing a closed handle raises an exception.
- Strings and pixel buffers — via `nkx_alloc`/`nkx_free` with an explicit length.

## 10. Enums

- Values `NK_KEY_*`, `NK_WINDOW_*`, `NK_EDIT_*`, `NK_BUTTON_*`, `NK_ALIGN_*`,
  `NK_TEXT_*` are hardcoded in SML.
- `nkx_enum_assert.c` checks them with `_Static_assert`; the build fails on
  a mismatch with the vendored header.

## 11. Order of declarations in a module

```sml
structure NkWidget :> NK_WIDGET = struct
  local
    val nkx_widget_label = _import "nkx_widget_label" : MLton.Pointer.t * string -> unit;
    val nkx_widget_button =
      _import "nkx_widget_button" : MLton.Pointer.t * string -> Int32.int;
  in
    fun label text ctx = NkContext.use ctx (fn ptr => nkx_widget_label (ptr, text))

    fun button text ctx =
      NkContext.use ctx (fn ptr => Int32.toInt (nkx_widget_button (ptr, text)) <> 0)
  end
end
```

## 12. Forbidden

- Pass Nuklear structures by value.
- Using varargs on the SML side.
- Import `nk_*` directly in modules above the C facade.
- Mention `Al*` outside the `platform_allegro/` directory and `nkx_allegro.c`.
- Dereference the context pointer without a closed check.
- Expose the `nk_context` representation.
