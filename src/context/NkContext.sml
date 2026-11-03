(*! NkContext.sml — implementation of NK_CONTEXT. *)

structure NkContext :> NK_CONTEXT = struct
  type t = AlFfi.t

  local
    val nkx_context_create =
      _import "nkx_context_create" : MLton.Pointer.t * Real32.real -> MLton.Pointer.t;
    val nkx_context_destroy =
      _import "nkx_context_destroy" : MLton.Pointer.t -> unit;
    val nkx_context_atlas_pixels =
      _import "nkx_context_atlas_pixels" : MLton.Pointer.t -> MLton.Pointer.t;
    val nkx_context_atlas_width =
      _import "nkx_context_atlas_width" : MLton.Pointer.t -> Int32.int;
    val nkx_context_atlas_height =
      _import "nkx_context_atlas_height" : MLton.Pointer.t -> Int32.int;
    val nkx_context_end_bake =
      _import "nkx_context_end_bake" : MLton.Pointer.t * Int32.int -> unit;
    val nkx_context_begin_input =
      _import "nkx_context_begin_input" : MLton.Pointer.t -> unit;
    val nkx_context_end_input =
      _import "nkx_context_end_input" : MLton.Pointer.t -> unit;

    val r32 = AlFfi.to_real32
  in
    fun create { font_path, font_height } =
      let
        (* The font string lives until create is called; NULL means built-in font.
         * dup_string copies exactly String.size bytes and sets its own NUL,
         * so computed paths are also safe. *)
        val path_ptr =
          case font_path of
            NONE => MLton.Pointer.null
          | SOME path => AlFfi.dup_string path
        val result = nkx_context_create (path_ptr, r32 font_height)
        val () =
          if path_ptr = MLton.Pointer.null then () else AlFfi.free_string path_ptr
      in
        AlFfi.wrap (fn () => NkError.check_ptr result) nkx_context_destroy
      end

    val destroy = AlFfi.destroy
    val is_closed = AlFfi.is_closed
    val use = AlFfi.use

    fun begin_input ctx = AlFfi.use ctx nkx_context_begin_input
    fun end_input ctx = AlFfi.use ctx nkx_context_end_input

    fun atlas_pixels ctx =
      AlFfi.use ctx nkx_context_atlas_pixels

    fun atlas_size ctx =
      AlFfi.use ctx
        (fn ptr =>
          { width = Int32.toInt (nkx_context_atlas_width ptr)
          , height = Int32.toInt (nkx_context_atlas_height ptr) })

    fun end_bake texture_id ctx =
      AlFfi.use ctx
        (fn ptr => nkx_context_end_bake (ptr, Int32.fromInt texture_id))
  end
end
