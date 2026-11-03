(*! NkPlatformAllegro.sml — NK_PLATFORM on top of sml-allegro.
 *
 * This is the only place where the core meets Allegro. The other modules
 * Nk* do not know about the platform.
 *
 * The event queue and its draining are implemented in C (nkx_allegro.c): the queue
 * is taken in one call into a flat buffer, and SML parses only ready-made
 * slots. The queue is not read through sml-allegro because there, for each
 * an event buffer is allocated and all fields are decoded — when dragging
 * of a window the MOUSE_AXES stream makes this too expensive.
 *)

structure NkPlatformAllegro :> NK_PLATFORM = struct
  (* Platform: window, C event queue and close flag.
   * Textures live in the C table nkx_allegro.c; SML operates on their id. *)
  type t =
    { display : AlDisplay.t
    , queue : MLton.Pointer.t ref
    , closing : bool ref
    , events : int array
    }

  fun get_display (p : t) = #display p
  fun get_queue (p : t) = #queue p
  fun get_closing (p : t) = #closing p
  fun get_events (p : t) = #events p

  (* The slot size and slot count must match nkx_allegro.c. *)
  val slot_width = 8
  val slot_count = 256

  local
    val nkx_allegro_texture_from_rgba =
      _import "nkx_allegro_texture_from_rgba"
        : Int32.int * Int32.int * Word8Array.array -> Int32.int;
    val nkx_allegro_texture_from_file =
      _import "nkx_allegro_texture_from_file" : string -> Int32.int;
    val nkx_allegro_texture_destroy =
      _import "nkx_allegro_texture_destroy" : Int32.int -> unit;
    val nkx_allegro_shutdown = _import "nkx_allegro_shutdown" : unit -> unit;
    val nkx_allegro_set_vsync = _import "nkx_allegro_set_vsync" : Int32.int -> unit;
    val nkx_allegro_set_resizable =
      _import "nkx_allegro_set_resizable" : Int32.int -> unit;
    val nkx_allegro_attach_clipboard =
      _import "nkx_allegro_attach_clipboard" : MLton.Pointer.t -> unit;
    val nkx_allegro_queue_create =
      _import "nkx_allegro_queue_create" : unit -> MLton.Pointer.t;
    val nkx_allegro_queue_destroy =
      _import "nkx_allegro_queue_destroy" : MLton.Pointer.t -> unit;
    val nkx_allegro_queue_register_display =
      _import "nkx_allegro_queue_register_display"
        : MLton.Pointer.t * MLton.Pointer.t -> unit;
    val nkx_allegro_queue_register_keyboard =
      _import "nkx_allegro_queue_register_keyboard" : MLton.Pointer.t -> unit;
    val nkx_allegro_queue_register_mouse =
      _import "nkx_allegro_queue_register_mouse" : MLton.Pointer.t -> unit;
    val nkx_allegro_poll_events =
      _import "nkx_allegro_poll_events"
        : MLton.Pointer.t * int array * Int32.int -> Int32.int;
    val nkx_allegro_draw =
      _import "nkx_allegro_draw"
        : Word8Array.array * Int32.int * Word16Array.array * Int32.int
          * Int32.int * Int32.int * Int32.int * Int32.int * Int32.int
          * Int32.int -> unit;

    (* Event kinds — match the enum in nkx_allegro.c. *)
    val ev_move = 1
    val ev_down = 2
    val ev_up = 3
    val ev_scroll = 4
    val ev_key_down = 5
    val ev_key_up = 6
    val ev_char = 7
    val ev_resize = 8
    val ev_close = 9

    fun slot (buf : int array) i field =
      Array.sub (buf, i * slot_width + field)

    (* Decodes one slot into NkEvent.t. *)
    fun decode_slot (buf : int array) i =
      case slot buf i 0 of
        k =>
          if k = ev_move
            then SOME (NkEvent.MOUSE_MOVE { x = slot buf i 1, y = slot buf i 2 })
            else if k = ev_down
              then
                SOME (NkEvent.MOUSE_DOWN
                        { button = slot buf i 1
                        , x = slot buf i 2
                        , y = slot buf i 3
                        })
              else if k = ev_up
                then
                  SOME (NkEvent.MOUSE_UP
                          { button = slot buf i 1
                          , x = slot buf i 2
                          , y = slot buf i 3
                          })
                else if k = ev_scroll
                  then
                    SOME (NkEvent.SCROLL
                            { dx = Real.fromInt (slot buf i 2)
                            , dy = Real.fromInt (slot buf i 1)
                            })
                  else if k = ev_key_down
                    then SOME (NkEvent.KEY_DOWN (slot buf i 1))
                    else if k = ev_key_up
                      then SOME (NkEvent.KEY_UP (slot buf i 1))
                      else if k = ev_char
                        then SOME (NkEvent.CHAR (slot buf i 1))
                        else if k = ev_resize
                          then
                            SOME (NkEvent.RESIZE
                                    { width = slot buf i 1
                                    , height = slot buf i 2
                                    })
                          else if k = ev_close then SOME NkEvent.CLOSE
                          else NONE
  in
    fun create { width, height, title } =
      let
        (* We hint vsync before creating the display; when dragging a window
         * this eliminates extra frames and noticeably reduces load. *)
        val () = nkx_allegro_set_vsync 1
        (* The window can be resized with the mouse; new sizes arrive via the
         * RESIZE event (Allegro requires al_acknowledge_resize — see nkx_allegro.c). *)
        val () = nkx_allegro_set_resizable 1
        val system = AlSystem.init ()
        val () = AlSystem.install_keyboard system
        val () = AlSystem.install_mouse system
        val () = AlPrimitives.init ()
        val () = ignore (AlImage.init ())
        val display = AlDisplay.create { width = width, height = height }
        val () = AlDisplay.set_title title display
        val queue = nkx_allegro_queue_create ()
        val () =
          AlDisplay.with_pointer display
            (fn ptr => nkx_allegro_queue_register_display (queue, ptr))
        val () = nkx_allegro_queue_register_keyboard queue
        val () = nkx_allegro_queue_register_mouse queue
        val events = Array.array (slot_count * slot_width, 0)
      in
        { display = display
        , queue = ref queue
        , closing = ref false
        , events = events
        }
      end

    fun destroy (platform : t) =
      let
        val queue = ! (get_queue platform)
        val () =
          if queue = MLton.Pointer.null then ()
          else (get_queue platform := MLton.Pointer.null;
                nkx_allegro_queue_destroy queue)
        val () = nkx_allegro_shutdown ()
      in
        AlDisplay.destroy (get_display platform)
      end

    fun is_closed (platform : t) = AlDisplay.is_closed (get_display platform)

    fun flip (platform : t) = AlDisplay.flip (get_display platform)

    fun should_close (platform : t) = ! (get_closing platform)

    fun size (platform : t) =
      { width = AlDisplay.width (get_display platform)
      , height = AlDisplay.height (get_display platform)
      }

    fun time () = AlSystem.time ()

    fun poll_events (platform : t) =
      let
        val queue = ! (get_queue platform)
        val buf = get_events platform
      in
        if queue = MLton.Pointer.null
          then []
          else
            let
              val n =
                Int32.toInt
                  (nkx_allegro_poll_events
                     (queue, buf, Int32.fromInt slot_count))
              fun loop i acc =
                if i >= n
                  then List.rev acc
                  else
                    case decode_slot buf i of
                      SOME NkEvent.CLOSE =>
                        ( get_closing platform := true
                        ; loop (i + 1) (NkEvent.CLOSE :: acc) )
                    | SOME e => loop (i + 1) (e :: acc)
                    | NONE => loop (i + 1) acc
            in
              loop 0 []
            end
      end

    fun create_texture { width, height, pixels } (platform : t) =
      let
        val _ = platform
        val id =
          nkx_allegro_texture_from_rgba
            (Int32.fromInt width, Int32.fromInt height, pixels)
      in
        if Int32.toInt id = 0 then NONE else SOME (Int32.toInt id)
      end

    fun create_texture_from_file path (platform : t) =
      let
        val _ = platform
        val id = nkx_allegro_texture_from_file (path ^ "\000")
      in
        if Int32.toInt id = 0 then NONE else SOME (Int32.toInt id)
      end

    fun destroy_texture id (platform : t) =
      let val _ = platform in
        nkx_allegro_texture_destroy (Int32.fromInt id)
      end

    fun attach_context (platform : t) ctx_ptr =
      let val _ = platform in
        nkx_allegro_attach_clipboard ctx_ptr
      end

    fun clear { r, g, b, a } (platform : t) =
      let
        val () = AlDisplay.set_target (get_display platform)
      in
        AlGraphics.clear_to_color (AlColor.rgba { r = r, g = g, b = b, a = a })
      end

    fun draw
          { vertices, indices, index_offset, index_count, clip, texture }
          (platform : t) =
      let
        val () = AlDisplay.set_target (get_display platform)
        val vertex_count = Word8Array.length vertices div 20
        val { x, y, w, h } = clip
      in
        nkx_allegro_draw
          ( vertices, Int32.fromInt vertex_count
          , indices, Int32.fromInt index_offset, Int32.fromInt index_count
          , Int32.fromInt x, Int32.fromInt y
          , Int32.fromInt w, Int32.fromInt h
          , Int32.fromInt texture )
      end
  end
end
