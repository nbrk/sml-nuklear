(*! NkPlatformAllegro.sml — NK_PLATFORM on top of sml-allegro.
 *
 * This is the only place where the core meets Allegro. The other modules
 * Nk* do not know about the platform.
 *)

structure NkPlatformAllegro :> NK_PLATFORM = struct
  (* Platform: window, event queue and close flag.
   * Textures live in the C table nkx_allegro.c; SML operates on their id. *)
  type t =
    { display : AlDisplay.t
    , queue : AlEventQueue.t
    , closing : bool ref
    }

  fun get_display (p : t) = #display p
  fun get_queue (p : t) = #queue p
  fun get_closing (p : t) = #closing p

  local
    val nkx_allegro_texture_from_rgba =
      _import "nkx_allegro_texture_from_rgba"
        : Int32.int * Int32.int * Word8Array.array -> Int32.int;
    val nkx_allegro_texture_destroy =
      _import "nkx_allegro_texture_destroy" : Int32.int -> unit;
    val nkx_allegro_shutdown = _import "nkx_allegro_shutdown" : unit -> unit;
    val nkx_allegro_draw =
      _import "nkx_allegro_draw"
        : Word8Array.array * Int32.int * Word16Array.array * Int32.int
          * Int32.int * Int32.int * Int32.int * Int32.int * Int32.int
          * Int32.int -> unit;
  in
    fun create { width, height, title } =
      let
        val system = AlSystem.init ()
        val () = AlSystem.install_keyboard system
        val () = AlSystem.install_mouse system
        val () = AlPrimitives.init ()
        val display = AlDisplay.create { width = width, height = height }
        val () = AlDisplay.set_title title display
        val queue = AlEventQueue.create ()
        val () = AlEventQueue.register (AlEventSource.keyboard ()) queue
        val () = AlEventQueue.register (AlEventSource.mouse ()) queue
        val () =
          case AlDisplay.event_source display of
            SOME source => AlEventQueue.register source queue
          | NONE => ()
      in
        { display = display, queue = queue, closing = ref false }
      end

    fun destroy (platform : t) =
      let
        val () = nkx_allegro_shutdown ()
        val () = AlEventQueue.destroy (get_queue platform)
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

    (* Allegro buttons (1 — left, 2 — right, 3 — middle) are mapped to
     * Nuklear's canonical numbering (0 — left, 1 — middle, 2 — right). *)
    fun button_of (b : int) =
      case b of
        1 => NkEvent.button_left
      | 3 => NkEvent.button_middle
      | 2 => NkEvent.button_right
      | n => n

    (* Translates one Allegro event to canonical; CLOSE raises the flag. *)
    fun translate (platform : t) (event : AlEvent.t) =
      case #kind event of
        AlEvent.MOUSE_AXES m =>
          SOME (NkEvent.MOUSE_MOVE { x = #x m, y = #y m })
      | AlEvent.MOUSE_BUTTON_DOWN m =>
          SOME (NkEvent.MOUSE_DOWN
                  { button = button_of (#button m), x = #x m, y = #y m })
      | AlEvent.MOUSE_BUTTON_UP m =>
          SOME (NkEvent.MOUSE_UP
                  { button = button_of (#button m), x = #x m, y = #y m })
      | AlEvent.DISPLAY_CLOSE _ =>
          ( get_closing platform := true; SOME NkEvent.CLOSE )
      | AlEvent.DISPLAY_RESIZE r =>
          SOME (NkEvent.RESIZE { width = #width r, height = #height r })
      | AlEvent.KEY_DOWN k =>
          SOME (NkEvent.CHAR (#unichar k))
      | AlEvent.KEY_CHAR k =>
          SOME (NkEvent.CHAR (#unichar k))
      | _ => NONE

    fun poll_events (platform : t) =
      let
        fun drain acc =
          case AlEventQueue.next (get_queue platform) of
            NONE => List.rev acc
          | SOME event =>
              case translate platform event of
                SOME e => drain (e :: acc)
              | NONE => drain acc
      in
        drain []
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

    fun destroy_texture id (platform : t) =
      let val _ = platform in
        nkx_allegro_texture_destroy (Int32.fromInt id)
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
