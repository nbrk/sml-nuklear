(*! NK_BACKEND.sig
 *  Gluing of the platform and the Nuklear context.
 *
 *  The NkBackendFn (NK_PLATFORM) functor assembles the context, the default font,
 *  input event translation, and frame rendering. The result is ascribed by this
 *  signature.
 *)

signature NK_BACKEND = sig
  (* Instance of the bundle: platform + context + font. *)
  type t

  (* Creates a window, context, and loads the font.
   * font_path = NONE — built-in Nuklear font; SOME path — TTF file.
   * font_height — glyph height in pixels. *)
  val create :
    { width : int
    , height : int
    , title : string
    , font_path : string option
    , font_height : real
    } -> t

  (* Same, but with an explicit glyph range: NkKeys.glyph_default / glyph_cyrillic
   * / glyph_chinese / glyph_korean. *)
  val create_with_glyphs :
    { width : int
    , height : int
    , title : string
    , font_path : string option
    , font_height : real
    , glyph_ranges : int
    } -> t

  (* Creates a window and context with multiple font faces in one
   * atlas (order = indices for NkContext.set_font). *)
  val create_with_fonts :
    { width : int
    , height : int
    , title : string
    , fonts : { path : string option, height : real } list
    } -> t

  (* Same with an explicit glyph range (shared by all faces). *)
  val create_with_fonts_and_glyphs :
    { width : int
    , height : int
    , title : string
    , fonts : { path : string option, height : real } list
    , glyph_ranges : int
    } -> t

  (* Frees all resources. Idempotent. *)
  val destroy : t -> unit

  (* Nuklear context for calling widgets. *)
  val context : t -> NkContext.t

  (* Feeds accumulated platform events into the context. *)
  val pump_input : t -> unit

  (* Window resize handler: called on NkEvent.RESIZE.
   * NONE removes the handler. *)
  val set_resize_handler : ({ width : int, height : int } -> unit) option
    -> t -> unit

  (* Finishes the frame: conversion, clearing, and drawing of commands. *)
  val render : t -> unit

  (* Presents the frame. *)
  val flip : t -> unit

  (* Whether closing of the window has been requested. *)
  val is_alive : t -> bool

  (* Window size. *)
  val size : t -> { width : int, height : int }

  (* Fills the background with color 0..255. *)
  val clear : { r : int, g : int, b : int, a : int } -> t -> unit

  (* Loads an image from disk as a texture. *)
  val load_texture : string -> t -> int option

  (* Destroys the texture. *)
  val destroy_texture : int -> t -> unit
end
