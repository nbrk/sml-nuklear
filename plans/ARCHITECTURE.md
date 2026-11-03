# Architecture of the SML bindings to Nuklear

This document describes the SML bindings project for the Nuklear library.
The target compiler is MLton; the platforms are Linux and BSD. All "glue" is
minimal C based on the stable MLton FFI (`_import`/`_export`), without
varargs, without code generation.

The project is **not tied to a specific graphics backend**. The `Nk*` core depends
only on the abstract contract `NK_PLATFORM`. Currently, one
implementation is available — `NkPlatformAllegro` on top of `sml-allegro`. Other implementations
can be plugged in without changing the core.

## 1. Goal and constraints

- The public API is close to the original Nuklear API but idiomatic for SML.
- Nuklear is a single-header library; it is vendored as a dependency.
- The platform (window, input, textures, drawing) is hidden behind `NK_PLATFORM`.
- The current sole platform implementation is on top of `sml-allegro`.
- `CODING_STYLE.md` is followed: opaque types `t`, `snake_case`,
  a signature for each structure, and imperativeness only at the FFI boundary.
- The code is as simple as possible; complex optimizations are not used.

## 2. The key problem: immediate-mode GUI and the functional paradigm

Nuklear is an immediate-mode GUI: UI state lives in a mutable `nk_context`,
and widgets are called as the frame progresses. A fully immutable UI descriptor would have made
the API far from the original and would have required reproducing the entire widget model.
A compromise was adopted:

1. **All state is isolated in an opaque `NkContext.t`.** 
2. **Data are pure immutable values** (`NkVec2.t`, `NkRect.t`,
   `NkEvent.t`).
3. **Widgets with user state work value-in/value-out**:
   they take the current value and return an `option` of the new one. The user stores
   state functionally; mutability remains inside the context.

### 2.1 Alternatives considered

| Option                                     | Pros                               | Cons                                     | Decision   |
| ------------------------------------------ | ---------------------------------- | ---------------------------------------- | ---------- |
| Thin immediate-mode + value-in/value-out   | close to the original, simple, fast | widgets are called as the frame progresses | **Chosen** |
| Additional `Frame.t` descriptor            | maximally "pure"                   | duplicates the widget model, complex      | Rejected   |
| Fully declarative UI                       | ideologically pure                  | huge scope, does not match Nuklear        | Rejected   |

## 3. Backend abstraction layer

The core knows nothing about Allegro. It works with a single abstract structure
`NK_PLATFORM`, describing everything Nuklear needs from the host platform:

```sml
(*! NK_PLATFORM.sig — host-platform contract for Nuklear. *)
signature NK_PLATFORM = sig
  (* Platform instance: window, graphics, texture table. *)
  type t

  (* Lifecycle. *)
  val create : { width : int, height : int, title : string } -> t
  val destroy : t -> unit
  val flip : t -> unit

  (* The user closed the window (the platform's DISPLAY_CLOSE). *)
  val should_close : t -> bool
  val size : t -> { width : int, height : int }

  (* Monotonic time in seconds (for UI timings). *)
  val time : unit -> real

  (* Draining accumulated input events in canonical form. *)
  val poll_events : t -> NkEvent.t list

  (* Texture from raw RGBA pixels. Returns an identifier or NONE. *)
  val create_texture : { width : int, height : int, pixels : Word8Array.array }
    -> t -> int option
  val destroy_texture : int -> t -> unit

  (* Clipboard (copy/paste in text widgets). *)
  val clipboard_get : t -> string option
  val clipboard_set : string -> t -> unit

  (* Clearing the frame with a color 0..255. *)
  val clear : { r : int, g : int, b : int, a : int } -> t -> unit

  (* Drawing one Nuklear command in canonical format.
   * vertices/indices — full frame buffers (MLton passes them by reference,
   * without copying); index_offset/index_count select the index range.
   * Writes to the current draw target set by the platform. *)
  val draw :
    { vertices : Word8Array.array   (* canonical pack, see §5 *)
    , indices : Word16Array.array
    , index_offset : int
    , index_count : int
    , clip : { x : int, y : int, w : int, h : int }
    , texture : int                 (* 0 — no texture *)
    } -> t -> unit
end
```

Key decisions:

- **One abstract type `t`** — the platform instance. Textures are represented
  by integer identifiers and live inside the platform, so there is no second
  abstract type (the rule "one `t` per structure" is observed).
- **Events** — a canonical pure type `NkEvent.t`, independent of the platform.
- **Drawing** — via a canonical vertex and index format defined
  by the project, not by Nuklear or Allegro (see §5).
- The contract contains no mention of `Al*`. The core depends only on
  `NK_PLATFORM`, `NkEvent`, and its own `Nk*` modules.

### 3.1 How implementations are plugged in

- A platform implementation is a structure with signature `NK_PLATFORM` (for example
  `NkPlatformAllegro :> NK_PLATFORM`), located in its own directory.
- `NkBackendFn` is a functor over `NK_PLATFORM` that assembles the Nuklear context,
  the default font, the renderer, and input translation. Its result is ascribed
  `NK_BACKEND`.
- The concrete structure `NkBackend = NkBackendFn (NkPlatformAllegro)` is selected
  in `sources.mlb`. The application uses only `NkBackend`.
- A new platform = a new `NK_PLATFORM` implementation + its C adapter implementing
  the same `draw` contract. The core and application code do not change.

```sml
(* NkBackend.sml — default platform selection. *)
structure NkBackend = NkBackendFn (NkPlatformAllegro)
```

## 4. Layers

```mermaid
graph TD
  A[SML application] --> B[Nk modules window layout widgets values edit]
  B --> C[NkBackendFn and NkContext]
  C --> D[NK_PLATFORM contract]
  D --> E[NkPlatformAllegro]
  C --> F[C facade nkx_ Nuklear core]
  E --> G[C adapter nkx_allegro]
  E --> H[sml-allegro Al*]
  F --> I[vendor nuklear.h]
  G --> I
  G --> J[Allegro 5]
  H --> J
```

Layer rules:

- Application code sees only `Nk*`; the current platform is a build detail.
- `_import` declarations are private and live inside `.sml` as `local`; structures
  receive opaque ascription.
- The core C facade (`nkx_*`, except the adapter) knows nothing about any platform: only
  Nuklear and memory.
- `nkx_allegro.c` is the only meeting point of Nuklear, Allegro, and the canonical
  drawing format.

## 5. Canonical drawing format

The core translates Nuklear commands into canonical data that any
platform receives. The format is fixed in the C header `nkx_draw.h` and in the SML contract:

- A vertex is a 20-byte packet: `float x, y, u, v; uint8 r, g, b, a`.
  The size is checked by `_Static_assert`.
- Indices are `uint16_t`.
- A command is a range in the vertex/index buffers, a clipping rectangle, and
  a texture identifier.

Frame flow:

1. The core calls Nuklear and gets a list of commands (`nk_draw_command`).
2. `NkBackendFn` reads the number of commands via FFI and, for each, the vertex range,
   index range, clipping, and texture identifier.
3. Vertices are copied into `Word8Array`, indices into `Word16Array` (via FFI).
4. Each command is passed to `NK_PLATFORM.draw`.
5. The platform converts the canonical packet into its own vertex format and draws.

Thus thousands of vertices are not marshalled one by one: a contiguous buffer is copied,
whose layout is known to both sides.

### 5.1 Consistency check with sml-allegro

The `NK_PLATFORM` contract requires more from the platform than `sml-allegro`
provides out of the box. Below is an exact breakdown: what exists, what
is added by the thin C adapter `nkx_allegro.c`, and what is missing entirely.

| Contract capability            | sml-allegro                                                              | Result                                        |
| ------------------------------ | ------------------------------------------------------------------------ | --------------------------------------------- |
| `create` / `destroy` / `size`  | `AlDisplay.create/destroy/width/height`                                  | Available directly                            |
| `flip`                         | `AlDisplay.flip`                                                         | Available directly                            |
| `should_close`                 | Only `AlEvent.DISPLAY_CLOSE`                                             | The implementation accumulates a flag during `poll_events` |
| `time`                         | `AlSystem.time`                                                          | Available directly                            |
| `poll_events`                  | `AlEventQueue.next` (one at a time)                                      | The implementation drains the queue into a list |
| `clipboard_get/set`            | `AlClipboard.get_text/set_text`                                          | Available directly                            |
| `clear`                        | `AlGraphics.clear_to_color` / `al_clear_to_color`                        | Available directly                            |
| `draw` with clipping           | `AlPrimitives.draw_prim` does not set a clip                              | **Needs `al_set_clipping_rectangle`**         |
| `draw` by indices              | `draw_prim` accepts a list of vertices and draws `al_draw_prim` without indices | **Needs `al_draw_indexed_prim`**              |
| `create_texture` (RGBA→bitmap) | No creation of a bitmap from pixels; `AlBitmap.create` exists             | **Needs `al_lock_bitmap`/writing pixels**     |
| IME, cursor, DPI               | None                                                                     | Not included in the first version             |

Conclusions:

- The public `sml-allegro` API covers the window, events, time, clipboard, and
  clearing without modifications.
- Three things require new code specifically in `nkx_allegro.c`: clipping,
  indexed drawing, and loading RGBA pixels into `ALLEGRO_BITMAP`. This does not
  change `sml-allegro`; everything is localized in the adapter.
- `AlPrimitives.draw_prim` is not suitable as is: it accepts a `t list` of vertices
  (marshalling each vertex from SML) and does not support indices. Therefore the adapter draws
  directly, bypassing `AlPrimitives`; the dependency on `Al*` in the adapter is limited to
  the types `ALLEGRO_BITMAP*` and window/event functions.
- `draw_prim` returns the number of vertices; `al_draw_indexed_prim` accepts
  an index buffer — this is exactly the canonical format of §5.

## 6. Modules

Values (pure data, each is a single type `t`):

| Module    | Purpose                                                       |
| --------- | ------------------------------------------------------------- |
| `NkVec2`  | A two-dimensional vector.                                     |
| `NkRect`  | A rectangle.                                                  |
| `NkEvent` | A canonical input event (mouse, key, text, scroll).           |
| `NkKeys`  | Nuklear key and flag constants (bit masks).                   |

Handles and core:

| Module        | Purpose                                                |
| ------------- | ------------------------------------------------------ |
| `NkContext`   | Opaque `nk_context` and frame buffers.                 |
| `NkStyle`     | Nuklear style (colors, padding, rounding).             |
| `NkFont`      | Font atlas; the texture is created via `NK_PLATFORM`.  |
| `NkBackendFn` | Functor: context + font + input translation + rendering. |

Functions over the context (without their own type):

| Module     | Purpose                                                |
| ---------- | ------------------------------------------------------ |
| `NkWindow` | Windows, panels, popup, groups, tree.                  |
| `NkLayout` | Rows, columns, padding, sizes.                         |
| `NkWidget` | Text, buttons, checkboxes, radio, progress, images.    |
| `NkValue`  | Slider, combo, color picker, properties.               |
| `NkEdit`   | Text editing (value-in/value-out).                     |

Utility and platform:

| Module                              | Purpose                                            |
| ----------------------------------- | -------------------------------------------------- |
| `NkError`                           | `NUKLEAR` exception for Nuklear/platform errors.   |
| `NK_PLATFORM` + `NkPlatformAllegro` | Platform abstraction and its implementation.       |
| `NkBackend`                         | Alias for the selected platform (see §3.1).        |

## 7. Context and frame

`NkContext.t` is an opaque handle to `nk_context` and buffers. The frame protocol
repeats Nuklear:

1. `begin_input` — `nk_input_begin`.
2. Translation of `NkEvent.t` from `NK_PLATFORM.poll_events` into `nk_input_*`.
3. `end_input` — `nk_input_end`.
4. Widgets (`NkWindow.begin ... / ... / NkWindow.end_`).
5. `NkBackend.render` — converting commands and calling `NK_PLATFORM.draw`.
6. `NK_PLATFORM.flip`.

## 8. Widgets and state

Widgets without user state:

```sml
val label : string -> NkContext.t -> unit
val button : string -> NkContext.t -> bool
val checkbox : string -> bool -> NkContext.t -> bool
```

Widgets with user state return a new value:

```sml
val slider_real :
  { min : real, max : real, step : real } -> real -> NkContext.t -> real option

val edit_string :
  { flags : int, max_len : int } -> string -> NkContext.t -> string option
```

`NONE` — no change, `SOME v` — new value.

## 9. Fonts and textures

- `NkFont` bakes the atlas (`nk_font_atlas_bake`), retrieves RGBA pixels, and
  creates a texture via `NK_PLATFORM.create_texture`; the identifier
  is stored in the atlas's `nk_handle`.
- Widget images are passed by texture identifier (`int`), created
  via `NkBackend.create_texture`.
- Deallocation is explicit `destroy_texture` plus an MLton finalizer.

## 10. Errors and enums

- Nuklear and platform errors are `NkError.NUKLEAR of string`.
- Constant families (`NK_KEY_*`, `NK_WINDOW_*`, `NK_EDIT_*`, `NK_BUTTON_*`,
  `NK_ALIGN_*`, `NK_TEXT_*`) are fixed in SML and checked
  by `nkx_enum_assert.c` via `_Static_assert`.
- The canonical vertex format is checked by `_Static_assert` in `nkx_draw.h`.

## 11. Directory layout

```text
.
├── Makefile
├── sources.mlb
├── CODING_STYLE.md
├── plans/
│   ├── ARCHITECTURE.md
│   ├── FFI_CONVENTIONS.md
│   └── TODO.md
├── vendor/
│   ├── nuklear/
│   │   └── nuklear.h
│   └── sml-allegro/           git-submodule
├── src/
│   ├── ffi/
│   │   ├── nkx.h
│   │   ├── nkx_draw.h         canonical drawing format
│   │   ├── nkx_common.c
│   │   ├── nkx_nuklear.c      NK_IMPLEMENTATION
│   │   ├── nkx_context.c
│   │   ├── nkx_input.c
│   │   ├── nkx_window.c
│   │   ├── nkx_layout.c
│   │   ├── nkx_widget.c
│   │   ├── nkx_value.c
│   │   ├── nkx_edit.c
│   │   ├── nkx_style.c         themes and geometry
│   │   ├── nkx_font.c
│   │   ├── nkx_draw.c         emitting canonical commands from Nuklear
│   │   ├── nkx_allegro.c      implementation of NK_PLATFORM.draw on Allegro
│   │   └── nkx_enum_assert.c
│   ├── error/    NK_ERROR.sig    NkError.sml
│   ├── vec2/     NK_VEC2.sig     NkVec2.sml
│   ├── rect/     NK_RECT.sig     NkRect.sml
│   ├── event/    NK_EVENT.sig    NkEvent.sml
│   ├── keys/     NK_KEYS.sig     NkKeys.sml
│   ├── context/  NK_CONTEXT.sig  NkContext.sml
│   ├── window/   NK_WINDOW.sig   NkWindow.sml
│   ├── layout/   NK_LAYOUT.sig   NkLayout.sml
│   ├── widget/   NK_WIDGET.sig   NkWidget.sml
│   ├── value/    NK_VALUE.sig    NkValue.sml
│   ├── edit/     NK_EDIT.sig     NkEdit.sml
│   ├── style/    NK_STYLE.sig    NkStyle.sml
│   ├── font/     NK_FONT.sig     NkFont.sml
│   ├── platform/ NK_PLATFORM.sig
│   ├── backend/  NK_BACKEND.sig  NkBackend.fun  NkBackend.sml
│   └── platform_allegro/
│       └── NkPlatformAllegro.sml
├── example/
│   └── main.sml              comprehensive demo (menu, tabs, tree, ...)
├── bench/
│   ├── main.sml              benchmark ms/frame
│   └── sources.mlb
└── test/
    ├── Tests.sml
    └── sources.mlb
```

## 12. Build

- `sml-allegro` — git submodule; its `src/sources.mlb` is included in our
  `sources.mlb` only for the implementation of `NkPlatformAllegro`.
- `vendor/nuklear/nuklear.h`; exactly one translation unit `nkx_nuklear.c`
  defines `NK_IMPLEMENTATION`.
- `Makefile`: Allegro flags via `pkg-config`, C facade into object files,
  MLton `allowFFI true`, targets `all`/`test`/`clean`.
- Platform selection is a string in `NkBackend.sml`; everything else is independent of it.

## 13. Typical frame loop

```sml
type app_state =
  { name : string
  , volume : real
  , running : bool
  }

val initial : app_state =
  { name = "player", volume = 0.5, running = true }

fun draw_ui (ctx : NkContext.t) (s : app_state) : app_state =
  let
    val rect = NkRect.make { x = 16.0, y = 16.0, w = 300.0, h = 180.0 }
    val _ =
      NkWindow.begin
        { title = "Demo", rect = rect, flags = NkKeys.window_border } ctx
    val () = NkLayout.row_static ctx 24.0 1
    val name =
      case NkEdit.edit_string
             { flags = NkKeys.edit_field, max_len = 63 } s.name ctx of
        SOME v => v
      | NONE => s.name
    val () = NkWidget.label "Volume" ctx
    val volume =
      case NkValue.slider_real
             { min = 0.0, max = 1.0, step = 0.01 } s.volume ctx of
        SOME v => v
      | NONE => s.volume
    val running = NkWidget.checkbox "Running" s.running ctx
    val () = NkWindow.end_ ctx
  in
    { name = name, volume = volume, running = running }
  end

fun run () =
  let
    val backend =
      NkBackend.create
        { width = 800, height = 600, title = "sml-nuklear"
        , font_path = NONE, font_height = 14.0
        }
    val ctx = NkBackend.context backend

    fun step (state, alive) =
      if not alive
        then ()
        else
          let
            val () = NkContext.begin_input ctx
            val () = NkBackend.pump_input backend
            val () = NkContext.end_input ctx
            val state' = draw_ui ctx state
            val () = NkBackend.render backend
            val () = NkBackend.flip backend
            val () = AlSystem.rest 0.016
          in
            step (state', NkBackend.is_alive backend)
          end

    val () = step (initial, true)
    val () = NkBackend.destroy backend
  in
    ()
  end
```

Properties of the example:
- UI state is an immutable record;
- the application does not know that the platform is built on Allegro;
- errors are exceptions `NkError.NUKLEAR`.

## 14. Testing

- `_Static_assert` on Nuklear constants and on the canonical vertex format.
- Unit tests for pure modules: `NkVec2`, `NkRect`, `NkEvent`, `NkKeys`.
- Test of `NkPlatformAllegro` for `NkEvent` conversion and for `draw` with empty and
  non-empty buffer.
- Smoke test under Xvfb: context, window, widgets, `render`, `flip`.
- Check of idempotency of `destroy`.

## 15. Risks and mitigation

- Drift of Nuklear constants — `_Static_assert`.
- Drift of the canonical vertex format — `_Static_assert` in `nkx_draw.h`.
- Forgotten release — MLton finalizer.
- Divergence of platform implementations — a single `NK_PLATFORM` contract and a shared
  canonical format.
- API scope — per-file coverage by widget families.
- Dependency on `sml-allegro` — only inside `NkPlatformAllegro`; pinned
  by the submodule version.
