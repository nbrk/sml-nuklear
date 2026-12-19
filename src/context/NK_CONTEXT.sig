(*! NK_CONTEXT.sig
 *  Nuklear context: lifecycle, frame input, and access to the pointer.
 *
 *  t — opaque handle of nk_context and frame buffers. Created by
 *  the NkBackend factory, not directly by the user.
 *)

signature NK_CONTEXT = sig
  (* Opaque context. *)
  type t

  (* Creates a context; font_path = NONE — built-in font.
   * glyph_ranges — a set of codepoints, NkKeys.glyph_default / glyph_cyrillic /
   * glyph_chinese / glyph_korean. By default, Latin+Cyrillic is used,
   * so Cyrillic works without additional configuration. *)
  val create :
    { font_path : string option, font_height : real, glyph_ranges : int }
      -> t

  (* Two-phase creation: create_pending + add_font* + finalize. Allows
   * having multiple faces in one atlas. *)
  val create_pending :
    { font_path : string option, font_height : real, glyph_ranges : int }
      -> t
  val add_font : { font_path : string option, font_height : real }
    -> t -> int option
  val finalize : t -> unit

  (* Changes the glyph range before finalize; after baking, returns false. *)
  val set_glyph_ranges : int -> t -> bool

  (* Activates the font by index (0 — base). *)
  val set_font : int -> t -> unit

  (* Height of the active font in pixels. *)
  val font_height : t -> real

  (* Whether the active font has a glyph for the codepoint (e.g., 0x410 — Cyrillic letter A). *)
  val has_glyph : int -> t -> bool

  (* Frees the context. Idempotent. *)
  val destroy : t -> unit
  val is_closed : t -> bool

  (* Access to the pointer protected against closure. *)
  val use : t -> (MLton.Pointer.t -> 'a) -> 'a

  (* Pair for input. *)
  val begin_input : t -> unit
  val end_input : t -> unit

  (* Pixels of the font atlas (RGBA) and its dimensions — for creating a texture. *)
  val atlas_pixels : t -> MLton.Pointer.t
  val atlas_size : t -> { width : int, height : int }

  (* Finishes baking the atlas with the texture identifier. *)
  val end_bake : int -> t -> unit
end
