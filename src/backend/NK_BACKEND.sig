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

  (* Frees all resources. Idempotent. *)
  val destroy : t -> unit

  (* Nuklear context for calling widgets. *)
  val context : t -> NkContext.t

  (* Feeds accumulated platform events into the context. *)
  val pump_input : t -> unit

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
end
