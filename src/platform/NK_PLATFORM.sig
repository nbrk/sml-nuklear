(*! NK_PLATFORM.sig
 *  Host platform contract for Nuklear.
 *
 *  The Nk* core does not know which graphics library is used. Everything that
 *  it needs is expressed here: window, time, input events, textures, and
 *  rendering of canonical commands. The implementation (e.g. NkPlatformAllegro)
 *  is ascribed to this signature opaquely.
 *
 *  Textures are integer identifiers within the platform, so the
 *  structure has exactly one abstract type t (the "one t per structure" rule).
 *)

signature NK_PLATFORM = sig
  (* Platform instance: window, graphics, texture table. *)
  type t

  (* Creates the window and platform resources. Raises NkError.NUKLEAR on failure. *)
  val create : { width : int, height : int, title : string } -> t

  (* Frees platform resources. Idempotent. *)
  val destroy : t -> unit
  val is_closed : t -> bool

  (* Displays the current frame. *)
  val flip : t -> unit

  (* The user requested window closure. *)
  val should_close : t -> bool

  (* Current window size in pixels. *)
  val size : t -> { width : int, height : int }

  (* Monotonic platform time in seconds. *)
  val time : unit -> real

  (* Retrieves accumulated input events. The queue is drained. *)
  val poll_events : t -> NkEvent.t list

  (* Creates a texture from RGBA pixels (width*height*4 bytes).
   * Returns a texture identifier or NONE on failure. *)
  val create_texture : { width : int, height : int, pixels : Word8Array.array }
    -> t -> int option

  (* Loads a texture from an image file (PNG, etc.). *)
  val create_texture_from_file : string -> t -> int option

  (* Destroys a texture by identifier. Idempotent. *)
  val destroy_texture : int -> t -> unit

  (* Binds the platform clipboard to the Nuklear context (ctx —
   * opaque pointer). Needed for Ctrl+C/Ctrl+V in NkEdit. *)
  val attach_context : t -> MLton.Pointer.t -> unit

  (* Fills the current drawing target with color 0..255. *)
  val clear : { r : int, g : int, b : int, a : int } -> t -> unit

  (* Draws one canonical command. vertices and indices are full frame
   * buffers; index_offset/index_count select the range. texture = 0 —
   * no texture. *)
  val draw :
    { vertices : Word8Array.array
    , indices : Word16Array.array
    , index_offset : int
    , index_count : int
    , clip : { x : int, y : int, w : int, h : int }
    , texture : int
    } -> t -> unit
end
