# SML style guide

Project-independent document. Version 1.0.

Keywords are interpreted per RFC 2119:

- **MUST** / **MUST NOT** — mandatory requirement; violation blocks merging.
- **SHOULD** / **SHOULD NOT** — strong recommendation; deviation requires justification in review.
- **MAY** — permitted at discretion.

## 1. Philosophy

The style is intended for projects where, alongside pure SML, there is an imperative or
external (FFI) component. The main goal is to **minimize imperative code and isolate
it at the boundary with the outside world**, and write everything else in a pure functional style with
modular abstraction.

Core values in order of priority:

1. **Abstraction over convenience.** A module consumer MUST NOT see the data representation.
2. **Immutability by default.** Mutable state is the exception, not the rule.
3. **The compiler is the first reviewer.** Signatures and opaque ascription turn
   maintenance errors into compilation errors.

## 2. Mandatory principles (briefly)

- **MUST**: every structure has its own signature.
- **MUST**: a structure is ascribed **opaquely** (`:>`) wherever possible.
- **SHOULD**: code is functional and immutable; imperative code is allowed only at the FFI boundary.
- **MUST**: the type in a structure is named only `t`; there is exactly one type per structure.
- **MUST**: the fully qualified type name `MyType.t` is used everywhere.
- **MUST**: constructors and exceptions use `UPPER_CASE`.
- **MUST**: functions and values use `snake_case`.
- **MUST**: a signature, structure, and functor each have a separate file with their own extension and
  a name matching the entity name.

## 3. File layout and artifact naming

### 3.1 “Entity → file” correspondence

| Entity  | Entity name      | File name        | Extension |
|-----------|-------------------|------------------|------------|
| signature | `MY_TYPE`         | `MY_TYPE.sig`    | `.sig`     |
| structure | `MyType`          | `MyType.sml`     | `.sml`     |
| functor   | `MyTypeExtFn`     | `MyTypeExt.fun`  | `.fun`     |

Rules:

- **MUST**: the file name matches the entity name.
- **MUST**: a signature uses `UPPER_CASE` and the `.sig` extension.
- **MUST**: a structure uses `CamelCase` and the `.sml` extension.
- **MUST**: a functor gets the `Fn` suffix in the entity name, but **not** in the file name:
  `functor MyTypeExtFn` lives in the file `MyTypeExt.fun`.
- **MUST NOT**: place more than one entity of the corresponding kind in a single file.
- **MAY**: a single `.sml` file may contain private helper `local` definitions,
  but exactly one exported structure — the one named in the file name.

### 3.2 Directory structure

One directory — one logical module together with its extensions:

```text
.
├── Makefile
├── sources.mlb
├── src/
│   ├── my_type/
│   │   ├── MY_TYPE.sig
│   │   ├── MyType.sml
│   │   ├── MY_TYPE_EXT.sig
│   │   └── MyTypeExt.fun
│   └── ...
└── test/
    ├── MyTypeTest.sml
    └── ...
```

### 3.3 Build system

The file layout is independent of the build system. Below are two options; the choice is up to the project.

**MLton** (`.mlb`). The module order MUST be topological: first `.sig`, then
the corresponding `.sml`, then dependent `.fun` files.

```sml
(* sources.mlb *)
$(SML_LIB)/basis/basis.mlb

src/my_type/MY_TYPE.sig
src/my_type/MyType.sml
src/my_type/MY_TYPE_EXT.sig
src/my_type/MyTypeExt.fun
```

```make
# Makefile
BIN := app

$(BIN): sources.mlb
	mlton -output $(BIN) sources.mlb

.PHONY: clean
clean:
	rm -f $(BIN)
```

**SML/NJ** (Compilation Manager, `.cm`) — an alternative for fast iteration:

```sml
(* sources.cm *)
Group is
  src/my_type/MY_TYPE.sig
  src/my_type/MyType.sml
  src/my_type/MY_TYPE_EXT.sig
  src/my_type/MyTypeExt.fun
```

## 4. Naming

| Category                  | Case                | Example                              |
|----------------------------|------------------------|-------------------------------------|
| signature                  | `UPPER_CASE`           | `COLOR`, `STORAGE`                  |
| structure                  | `CamelCase`            | `Color`, `Storage`                  |
| functor                    | `CamelCase` + `Fn`     | `ColorExtFn`                        |
| type                       | always `t`             | `Color.t`                           |
| value / function (internal)  | `snake_case`           | `with_alpha`, `to_word32`           |
| value constant         | `snake_case`           | `default_color`                     |
| data constructor         | `UPPER_CASE`           | `RGBA`, `LEFT`, `RGB_565`           |
| exception                 | `UPPER_CASE`           | `INVALID_COLOR`                     |
| record field label          | `snake_case`           | `{ r, g, b, a }`, `{ red_channel }` |
| type variable in signature| lowercase, meaningful | `'key`, `'value`, `'a`              |
| local helper  | `snake_case`           | `clamp`, `byte_shift`               |

Notes:

- **MUST**: `snake_case` for functions, `UPPER_CASE` — only for constructors
  (`datatype`/`exn`) and signature names.
- **MUST**: function names are verbal and descriptive: `to_channels`, `from_int`,
  `with_alpha`, `equal`. Avoid abbreviations except generally accepted ones (`rgb`, `rgba`, `ctx`).
- **SHOULD**: use prefixes `to_`/`from_`/`as_` for conversions, `is_` for predicates,
  `with_` for functional “modification” of a copy.
- **MUST NOT**: use `CamelCase` or `lowerCamelCase` for functions.
- **MUST NOT**: use `snake_case` for data constructors and exceptions.

## 5. Single type `t` pattern

Constraint: **a structure has exactly one type, and it is named `t`**.

Consequences:

- **MUST**: the type is declared as `type t = ...` or `datatype t = ...`.
- **MUST**: the type is declared in the structure itself, not factored out under a common name.
- **MUST**: a reference to the type from outside is always `MyType.t`, never via `open`.
- **MUST NOT**: declare helper types in the same structure (`type key`, `type value`
  etc.). If an accompanying type is needed, create a separate structure with its own `t`.
- **MUST**: sum types are expressed as a single `datatype t` with several constructors,
  not as a set of types.

Example: several variants of one concept as one type with constructors, not a set
of separate types.

```sml
structure Color :> COLOR = struct
  (* The structure's only type. *)
  datatype t =
      RGBA of { r : int, g : int, b : int, a : int }
  ...
end
```

## 6. Signatures and ascription

### 6.1 Signature requirement

- **MUST**: every structure has a paired signature in a separate `.sig` file.
- **MUST**: a signature exports only what is part of the public contract.
- **MUST NOT**: export `datatype`/`exn` constructors if the representation is
  an implementation detail. Instead, smart constructors and observers are exported.

### 6.2 Opaque ascription by default

- **SHOULD**: apply **opaque** ascription `:>` — it hides the type representation and
  makes the abstraction complete.
- **MAY**: apply **transparent** ascription `:` only in two cases:
  1. a type needs to be shared between several structures (`sharing`), or
  2. the signature contains no abstract type (a pure stateless utility).

```sml
(* Good: the abstraction is complete, the representation is inaccessible from outside. *)
structure Color :> COLOR = struct
  datatype t = RGBA of { r : int, g : int, b : int, a : int }
  ...
end

(* Bad: : (transparent) — the RGBA constructor leaks into the public contract. *)
structure ColorLeaky : COLOR = struct
  datatype t = RGBA of { r : int, g : int, b : int, a : int }
  ...
end
```

### 6.3 Shared types

When two structures must share one type, the type is moved to a separate structure
(with its own signature and its own `t`), and dependent modules receive it via a signature or
a functor parameter. A permissible technique is `where type`:

```sml
structure ColorExt :> (COLOR_EXT where type t = Color.t) = ColorExtFn (Color)
```

This is the only case where `t` becomes transparent, and it MUST be explicitly
documented.

## 7. Abstraction and invariants

- **MUST**: type invariants are checked in smart constructors.
- **MUST**: observer functions cannot violate the invariant.
- **SHOULD**: constraints accompanying the invariant are documented in `.sig`.

```sml
(* COLOR.sig *)
signature COLOR = sig
  (* Abstract color. *)
  type t

  (* Invariant: each channel is in the range [0, 255]. *)
  val rgb : { r : int, g : int, b : int } -> t

  (* Invariant: alpha is in the range [0, 255]. *)
  val rgba : { r : int, g : int, b : int, a : int } -> t
end
```

## 8. Functional style and immutability

- **SHOULD NOT**: use `ref`, `:=`, `while`, `Array`, `Array.update`,
  `Unsafe.*` outside the external resource interaction layer.
- **MUST**: pure modules return new values rather than mutate arguments.
- **SHOULD**: prefer recursion, `case`, `List.map/foldl/filter`, `Option`.
- **SHOULD NOT**: use partial functions (`hd`, `tl`, `valOf`, `List.nth` without
  bounds checks) — replace them with exhaustive matching or `Option`.
- **SHOULD NOT**: use `if` without an `else` branch for control flow; `case`
  is preferable and provides exhaustiveness checking.
- **MUST NOT**: use `raise` as ordinary control flow; exceptions are only for
  errors (including external resource interaction errors).
- **SHOULD NOT**: use `open` (except deliberately
  and locally opening standard base modules) — it hurts readability and makes names ambiguous.

Bad:

```sml
(* Imperative and incomplete. *)
fun sum lst =
  let val acc = ref 0
      val rest = ref lst
  in
    while not (List.null (!rest)) do (
      acc := !acc + hd (!rest);
      rest := tl (!rest)
    );
    !acc
  end
```

Good:

```sml
fun sum xs =
  List.foldl (fn (x, acc) => x + acc) 0 xs
```

## 9. Isolating imperative code and external resources

All interaction with external (imperative) resources is in separate low-level
modules, one per domain.

- **MUST**: mutable external resources are represented by an abstract `t` (usually
  an opaque handle/pointer) that is created and destroyed according to an explicit
  protocol (`create`/`destroy`).
- **SHOULD**: the low-level layer mirrors the external API 1:1 and contains no business logic.
- **SHOULD**: a pure layer is built on top of it: the user describes an **immutable**
  description value (`Frame.t`), and the low-level wrapper interprets it into external API calls.
- **MAY**: inside the low-level layer, use `ref`, `Array`, `val () = ...` and other
  imperative facilities — that is their legitimate place.

```sml
(* HANDLE.sig — low-level contract for ownership of an external resource. *)
signature HANDLE = sig
  type t

  val create : unit -> t
  val destroy : t -> unit

  (* Imperative by the nature of the external API. *)
  val begin_frame : t -> unit
  val end_frame : t -> unit
end
```

```sml
(* FRAME.sig — pure description layer. *)
signature FRAME = sig
  type t

  val empty : t
  val label : string -> t -> t        (* immutable addition *)
  val button : string -> t -> t
end
```

```sml
(* Renderer.sml — interpreter of the pure description into external API calls. *)
structure Renderer :> RENDERER = struct
  type t = Handle.t

  fun render handle frame =
    let
      val () = Handle.begin_frame handle
      val () = Frame.fold render_widget frame
      val () = Handle.end_frame handle
    in
      ()
    end
end
```

## 10. Functors

- **MUST**: a functor name ends with `Fn`; the file — without this postfix.
- **SHOULD**: a functor parameter is described by a signature, not a concrete structure.
- **SHOULD**: the functor result is ascribed opaquely.
- **MAY**: the result is ascribed `where type t = Param.t` if it is required to preserve
  type separation (see §6.3).

```sml
(* COLOR_EXT.sig *)
signature COLOR_EXT = sig
  include COLOR

  val with_alpha : int -> t -> t
  val lighten : t -> t
end
```

```sml
(* ColorExt.fun *)
functor ColorExtFn (C : COLOR) :> (COLOR_EXT where type t = C.t) = struct
  type t = C.t

  fun with_alpha a c =
    let val { r, g, b, ... } = C.to_channels c
    in C.rgba { r = r, g = g, b = b, a = a } end

  fun lighten c = with_alpha 255 c

  (* Repeat the COLOR contract via C. *)
  val rgb = C.rgb
  val rgba = C.rgba
  val to_channels = C.to_channels
  val equal = C.equal
end
```

## 11. Complete module example

### `COLOR.sig`

```sml
(*! COLOR.sig
 *  Public interface of the Color module.
 *  Type t is abstract; the representation and constructors are not exported.
 *)
signature COLOR = sig
  type t

  (* Creation. *)
  val rgb : { r : int, g : int, b : int } -> t
  val rgba : { r : int, g : int, b : int, a : int } -> t

  (* Predefined values. *)
  val red : t
  val green : t
  val blue : t

  (* Observation. *)
  val to_channels : t -> { r : int, g : int, b : int, a : int }
  val to_word32 : t -> Word32.word

  (* Comparison. *)
  val equal : t * t -> bool
end
```

### `Color.sml`

```sml
(*! Color.sml — implementation of COLOR. *)
structure Color :> COLOR = struct
  datatype t = RGBA of { r : int, g : int, b : int, a : int }

  fun clamp x = Int.max (0, Int.min (255, x))

  fun rgba { r, g, b, a } =
    RGBA { r = clamp r, g = clamp g, b = clamp b, a = clamp a }

  fun rgb { r, g, b } = rgba { r = r, g = g, b = b, a = 255 }

  val red   = rgb { r = 255, g = 0,   b = 0 }
  val green = rgb { r = 0,   g = 255, b = 0 }
  val blue  = rgb { r = 0,   g = 0,   b = 255 }

  fun to_channels (RGBA c) = c

  fun byte shift channel =
    Word32.<< (Word32.fromInt channel, shift)

  fun to_word32 (RGBA { r, g, b, a }) =
    Word32.orb
      (byte 0w24 r,
       Word32.orb
         (byte 0w16 g,
          Word32.orb (byte 0w8 b, byte 0w0 a)))

  fun equal (RGBA a, RGBA b) =
    #r a = #r b andalso #g a = #g b andalso
    #b a = #b b andalso #a a = #a b
end
```

## 12. Documentation

- **MUST**: every `.sig` begins with a `(*! ... *)` block containing the module's purpose.
- **SHOULD**: public values are provided with a `(* ... *)` comment above the declaration.
- **SHOULD**: invariants and preconditions are documented in the signature, not in the implementation.
- **MUST NOT**: leave commented-out “dead” code.

## 13. Formatting

- **MUST**: indentation — 2 spaces, tabs are forbidden.
- **SHOULD**: line length is no more than 100 characters.
- **MUST**: `type`, `val`, `fun`, `structure` declarations are separated by one blank line.
- **SHOULD**: short `fun` declarations are written on one line, long ones — with the body indented.
- **SHOULD**: the `end` of structures/functors is aligned with the start of the corresponding
  declaration.

## 14. Antipattern summary

| Antipattern                                   | Replacement                                   |
|-----------------------------------------------|------------------------------------------|
| Structure without a signature                        | Separate `.sig`                          |
| Transparent ascription by default              | `:>` (opaque)                       |
| Export of `datatype` constructors               | Smart constructors + observers          |
| A type not named `t` or multiple types      | One `datatype t` / separate structure   |
| Type reference without a module (`t` instead of `A.t`)    | Always `MyType.t`                         |
| `ref` / `Array` / `while` in pure code         | Recursion, `fold`, `map`, `Option`         |
| Partial functions (`hd`, `valOf`)               | Exhaustive matching, `Option`            |
| `CamelCase` / `lowerCamelCase` for functions      | `snake_case`                              |
| `snake_case` for constructors                  | `UPPER_CASE`                              |
| Multiple entities in one file               | Separate file per entity               |

## 15. Code review checklist

- [ ] Every structure has a separate `.sig`.
- [ ] File names and extensions match entity names (`.sig` / `.sml` / `.fun`).
- [ ] A functor ends with `Fn`, the file — without the postfix.
- [ ] Ascription is opaque (`:>`), except for justified cases (§6.2, §6.3).
- [ ] A structure has exactly one type named `t`; externally — `MyType.t`.
- [ ] Constructors and exceptions — `UPPER_CASE`; functions and values — `snake_case`.
- [ ] No `ref`/`while`/`Array` outside the low-level layer.
- [ ] Imperative code is isolated in low-level modules.
- [ ] No partial functions and no “dead” code.
- [ ] Invariants are expressed in smart constructors and documented in the signature.
