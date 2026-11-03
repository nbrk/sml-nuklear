(*! NkContext.sml — implementation of NK_CONTEXT. *)

structure NkContext :> NK_CONTEXT = struct
  type t = AlFfi.t

  local
    val nkx_context_create =
      _import "nkx_context_create"
        : MLton.Pointer.t * Real32.real * Int32.int -> MLton.Pointer.t;
    val nkx_context_create_pending =
      _import "nkx_context_create_pending"
        : MLton.Pointer.t * Real32.real * Int32.int -> MLton.Pointer.t;
    val nkx_context_set_glyph_ranges =
      _import "nkx_context_set_glyph_ranges"
        : MLton.Pointer.t * Int32.int -> Int32.int;
    val nkx_context_add_font =
      _import "nkx_context_add_font"
        : MLton.Pointer.t * MLton.Pointer.t * Real32.real -> Int32.int;
    val nkx_context_finalize =
      _import "nkx_context_finalize" : MLton.Pointer.t -> Int32.int;
    val nkx_context_set_font =
      _import "nkx_context_set_font" : MLton.Pointer.t * Int32.int -> unit;
    val nkx_context_font_height =
      _import "nkx_context_font_height" : MLton.Pointer.t -> Real32.real;
    val nkx_context_has_glyph =
      _import "nkx_context_has_glyph" : MLton.Pointer.t * Int32.int -> Int32.int;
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
    (* Copies the path into a C string; NULL — built-in font. Returns
     * a pointer and a release function. *)
    fun with_path font_path f =
      case font_path of
        NONE => f MLton.Pointer.null
      | SOME path =>
          let
            val ptr = AlFfi.dup_string path
            val result = f ptr
            val () = AlFfi.free_string ptr
          in
            result
          end

    fun create { font_path, font_height, glyph_ranges } =
      let
        val result =
          with_path font_path
            (fn ptr =>
               nkx_context_create (ptr, r32 font_height, Int32.fromInt glyph_ranges))
      in
        AlFfi.wrap (fn () => NkError.check_ptr result) nkx_context_destroy
      end

    fun create_pending { font_path, font_height, glyph_ranges } =
      let
        val result =
          with_path font_path
            (fn ptr =>
               nkx_context_create_pending
                 (ptr, r32 font_height, Int32.fromInt glyph_ranges))
      in
        AlFfi.wrap (fn () => NkError.check_ptr result) nkx_context_destroy
      end

    fun set_glyph_ranges kind ctx =
      AlFfi.use ctx
        (fn ptr =>
           Int32.toInt (nkx_context_set_glyph_ranges (ptr, Int32.fromInt kind))
           <> 0)

    fun add_font { font_path, font_height } ctx =
      AlFfi.use ctx
        (fn ptr =>
          let
            val index =
              with_path font_path
                (fn path_ptr =>
                   nkx_context_add_font (ptr, path_ptr, r32 font_height))
          in
            if Int32.toInt index < 0 then NONE else SOME (Int32.toInt index)
          end)

    fun finalize ctx =
      AlFfi.use ctx (fn ptr => ignore (nkx_context_finalize ptr))

    fun set_font index ctx =
      AlFfi.use ctx
        (fn ptr => nkx_context_set_font (ptr, Int32.fromInt index))

    fun font_height ctx =
      AlFfi.from_real32 (AlFfi.use ctx nkx_context_font_height)

    fun has_glyph codepoint ctx =
      Int32.toInt
        (AlFfi.use ctx
           (fn ptr => nkx_context_has_glyph (ptr, Int32.fromInt codepoint)))
      <> 0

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
