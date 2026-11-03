(*! NkBackend.fun — functor gluing the platform and the Nuklear context.
 *
 * The result is NK_BACKEND. The concrete platform is chosen in NkBackend.sml.
 * Font atlas baking, translation of NkEvent.t into
 * nk_input_*, and drawing of canonical commands via the platform are also done here.
 *)

functor NkBackendFn (P : NK_PLATFORM) :> NK_BACKEND = struct
  type t = { platform : P.t, context : NkContext.t }

  local
    val nkx_frame_end = _import "nkx_frame_end" : MLton.Pointer.t -> Int32.int;
    val nkx_frame_command_count =
      _import "nkx_frame_command_count" : MLton.Pointer.t -> Int32.int;
    val nkx_frame_vertex_count =
      _import "nkx_frame_vertex_count" : MLton.Pointer.t -> Int32.int;
    val nkx_frame_index_count =
      _import "nkx_frame_index_count" : MLton.Pointer.t -> Int32.int;
    val nkx_frame_vertices_into =
      _import "nkx_frame_vertices_into"
        : MLton.Pointer.t * Word8Array.array * Int32.int -> Int32.int;
    val nkx_frame_indices_into =
      _import "nkx_frame_indices_into"
        : MLton.Pointer.t * Word16Array.array * Int32.int -> Int32.int;
    val nkx_frame_cmd_index_offset =
      _import "nkx_frame_cmd_index_offset" : MLton.Pointer.t * Int32.int -> Int32.int;
    val nkx_frame_cmd_index_count =
      _import "nkx_frame_cmd_index_count" : MLton.Pointer.t * Int32.int -> Int32.int;
    val nkx_frame_cmd_texture =
      _import "nkx_frame_cmd_texture" : MLton.Pointer.t * Int32.int -> Int32.int;
    val nkx_frame_cmd_clip_x =
      _import "nkx_frame_cmd_clip_x" : MLton.Pointer.t * Int32.int -> Int32.int;
    val nkx_frame_cmd_clip_y =
      _import "nkx_frame_cmd_clip_y" : MLton.Pointer.t * Int32.int -> Int32.int;
    val nkx_frame_cmd_clip_w =
      _import "nkx_frame_cmd_clip_w" : MLton.Pointer.t * Int32.int -> Int32.int;
    val nkx_frame_cmd_clip_h =
      _import "nkx_frame_cmd_clip_h" : MLton.Pointer.t * Int32.int -> Int32.int;
    val nkx_frame_clear = _import "nkx_frame_clear" : MLton.Pointer.t -> unit;

    val nkx_context_atlas_copy =
      _import "nkx_context_atlas_copy"
        : MLton.Pointer.t * Word8Array.array * Int32.int -> Int32.int;

    val nkx_input_motion =
      _import "nkx_input_motion" : MLton.Pointer.t * Int32.int * Int32.int -> unit;
    val nkx_input_button =
      _import "nkx_input_button"
        : MLton.Pointer.t * Int32.int * Int32.int * Int32.int * Int32.int -> unit;
    val nkx_input_scroll =
      _import "nkx_input_scroll"
        : MLton.Pointer.t * Real32.real * Real32.real -> unit;
    val nkx_input_key =
      _import "nkx_input_key" : MLton.Pointer.t * Int32.int * Int32.int -> unit;
    val nkx_input_unicode =
      _import "nkx_input_unicode" : MLton.Pointer.t * Int32.int -> unit;

    val r32 = AlFfi.to_real32

    (* Frame buffers are reused between frames. *)
    val vertices = ref (AlFfi.bytes 0)
    val indices = ref (Word16Array.array (0, 0w0))

    fun ensure_vertices n =
      if Word8Array.length (! vertices) >= n
        then ()
        else vertices := AlFfi.bytes (Int.max (n, 4096))

    fun ensure_indices n =
      if Word16Array.length (! indices) >= n
        then ()
        else indices := Word16Array.array (Int.max (n, 2048), 0w0)

    (* Resize handler: a mutable field inside the instance closure. *)
    val resize_handler =
      ref (NONE : ({ width : int, height : int } -> unit) option)

    fun feed ctx event =
      case event of
        NkEvent.MOUSE_MOVE { x, y } =>
          NkContext.use ctx
            (fn p => nkx_input_motion (p, Int32.fromInt x, Int32.fromInt y))
      | NkEvent.MOUSE_DOWN { button, x, y } =>
          NkContext.use ctx
            (fn p =>
              nkx_input_button
                ( p, Int32.fromInt button, Int32.fromInt x, Int32.fromInt y
                , Int32.fromInt 1 ))
      | NkEvent.MOUSE_UP { button, x, y } =>
          NkContext.use ctx
            (fn p =>
              nkx_input_button
                ( p, Int32.fromInt button, Int32.fromInt x, Int32.fromInt y
                , Int32.fromInt 0 ))
      | NkEvent.SCROLL { dx, dy } =>
          NkContext.use ctx (fn p => nkx_input_scroll (p, r32 dx, r32 dy))
      | NkEvent.KEY_DOWN key =>
          NkContext.use ctx
            (fn p => nkx_input_key (p, Int32.fromInt key, Int32.fromInt 1))
      | NkEvent.KEY_UP key =>
          NkContext.use ctx
            (fn p => nkx_input_key (p, Int32.fromInt key, Int32.fromInt 0))
      | NkEvent.CHAR code =>
          NkContext.use ctx (fn p => nkx_input_unicode (p, Int32.fromInt code))
      | NkEvent.RESIZE { width, height } =>
          (case ! resize_handler of
             SOME f => f { width = width, height = height }
           | NONE => ())
      | NkEvent.CLOSE => ()

    (* Baking the atlas and creating the texture via the platform. *)
    fun bake_font platform context =
      let
        val size = NkContext.atlas_size context
        val byte_count = #width size * #height size * 4
        val pixels = AlFfi.bytes (Int.max (byte_count, 1))
        val copied =
          NkContext.use context
            (fn ptr =>
              Int32.toInt
                (nkx_context_atlas_copy (ptr, pixels, Int32.fromInt byte_count)))
      in
        if copied <= 0
          then ()
          else
            case P.create_texture
                   { width = #width size, height = #height size, pixels = pixels }
                   platform of
              SOME id => NkContext.end_bake id context
            | NONE => ()
      end

    fun draw_commands platform context =
      NkContext.use context
        (fn ptr =>
          let
            val () = ignore (nkx_frame_end ptr)
            val ncmd = Int32.toInt (nkx_frame_command_count ptr)
            val nvert = Int32.toInt (nkx_frame_vertex_count ptr)
            val nidx = Int32.toInt (nkx_frame_index_count ptr)
            val () = ensure_vertices (nvert * 20)
            val () = ensure_indices nidx
            val () =
              ignore
                (nkx_frame_vertices_into
                   (ptr, ! vertices, Int32.fromInt (Word8Array.length (! vertices))))
            val () =
              ignore
                (nkx_frame_indices_into
                   (ptr, ! indices, Int32.fromInt (Word16Array.length (! indices))))
            fun draw_at i =
              if i >= ncmd
                then ()
                else
                  ( P.draw
                      { vertices = ! vertices
                      , indices = ! indices
                      , index_offset =
                          Int32.toInt
                            (nkx_frame_cmd_index_offset (ptr, Int32.fromInt i))
                      , index_count =
                          Int32.toInt
                            (nkx_frame_cmd_index_count (ptr, Int32.fromInt i))
                      , clip =
                          { x = Int32.toInt (nkx_frame_cmd_clip_x (ptr, Int32.fromInt i))
                          , y = Int32.toInt (nkx_frame_cmd_clip_y (ptr, Int32.fromInt i))
                          , w = Int32.toInt (nkx_frame_cmd_clip_w (ptr, Int32.fromInt i))
                          , h = Int32.toInt (nkx_frame_cmd_clip_h (ptr, Int32.fromInt i))
                          }
                      , texture =
                          Int32.toInt
                            (nkx_frame_cmd_texture (ptr, Int32.fromInt i))
                      }
                      platform
                  ; draw_at (i + 1) )
            val () = draw_at 0
          in
            nkx_frame_clear ptr
          end)
  in
    (* Font height is a create parameter: the demo passes Fira Code 14 px.
     * Nuklear's built-in font (ProggyClean) is baked "as is" without
     * hinting, so below about 13 px it is no longer legible. *)

    fun create { width, height, title, font_path, font_height } =
      create_with_glyphs
        { width = width, height = height, title = title
        , font_path = font_path, font_height = font_height
        , glyph_ranges = NkKeys.glyph_cyrillic
        }

    and create_with_glyphs
          { width, height, title, font_path, font_height, glyph_ranges } =
      create_with_fonts_and_glyphs
        { width = width, height = height, title = title
        , fonts = [ { path = font_path, height = font_height } ]
        , glyph_ranges = glyph_ranges
        }

    and create_with_fonts { width, height, title, fonts } =
      create_with_fonts_and_glyphs
        { width = width, height = height, title = title
        , fonts = fonts
        , glyph_ranges = NkKeys.glyph_cyrillic
        }

    and create_with_fonts_and_glyphs
          { width, height, title, fonts, glyph_ranges } =
      let
        val platform = P.create { width = width, height = height, title = title }
        val context =
          case fonts of
            [] =>
              NkContext.create
                { font_path = NONE, font_height = 13.0
                , glyph_ranges = glyph_ranges }
          | first :: rest =>
              let
                val ctx =
                  NkContext.create_pending
                    { font_path = #path first, font_height = #height first
                    , glyph_ranges = glyph_ranges }
                val () =
                  List.app
                    (fn f =>
                       ignore
                         (NkContext.add_font
                            { font_path = #path f, font_height = #height f }
                            ctx))
                    rest
                val () = NkContext.finalize ctx
              in
                ctx
              end
        val () = P.attach_context platform (NkContext.use context (fn p => p))
        val () = bake_font platform context
      in
        { platform = platform, context = context }
      end

    fun destroy (b : t) =
      let
        val () = NkContext.destroy (#context b)
      in
        P.destroy (#platform b)
      end

    fun context (b : t) = #context b

    fun pump_input (b : t) =
      List.app (feed (#context b)) (P.poll_events (#platform b))

    fun set_resize_handler handler (_ : t) = resize_handler := handler

    fun render (b : t) = draw_commands (#platform b) (#context b)

    fun flip (b : t) = P.flip (#platform b)

    fun is_alive (b : t) = not (P.should_close (#platform b))

    fun size (b : t) = P.size (#platform b)

    fun clear color (b : t) = P.clear color (#platform b)

    fun load_texture path (b : t) =
      P.create_texture_from_file path (#platform b)

    fun destroy_texture id (b : t) = P.destroy_texture id (#platform b)
  end
end
