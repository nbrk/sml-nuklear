(*! example/main.sml — build check for the core and frame loop.
 *
 * Opens a window, draws a Nuklear window with text, a text field, a slider and
 * a checkbox, runs the frame loop until the window closes.
 *)

type app_state =
  { name : string
  , volume : real
  , running : bool
  }

val initial : app_state =
  { name = "player", volume = 0.5, running = true }

fun draw_ui (ctx : NkContext.t) (s : app_state) : app_state =
  let
    (* Width chosen for the resulting line "name=... volume=..." at
     * default font size 16 px (see NkBackendFn.default_font_height). *)
    val rect = NkRect.make { x = 16.0, y = 16.0, w = 440.0, h = 210.0 }
    (* begin returns false if the window is hidden/minimized. In that case
     * widgets must not be added, but end_ still must be called. *)
    val visible =
      NkWindow.begin
        { title = "sml-nuklear"
        , rect = rect
        , flags = NkKeys.window_border
                  + NkKeys.window_movable
                  + NkKeys.window_title
                  + NkKeys.window_closable
        }
        ctx
    val state =
      if not visible
        then s
        else
          let
            val () = NkLayout.row_static ctx 20.0 90 1
            val () = NkWidget.label "Name" NkKeys.text_left ctx
            val name =
              case NkEdit.edit_string
                     { flags = NkKeys.edit_field, max_len = 63 } (#name s) ctx of
                SOME v => v
              | NONE => #name s
            val () = NkLayout.row_static ctx 20.0 90 1
            val () = NkWidget.label "Volume" NkKeys.text_left ctx
            val volume =
              case NkValue.slider_real
                     { min = 0.0, max = 1.0, step = 0.01 } (#volume s) ctx of
                SOME v => v
              | NONE => #volume s
            val running = NkWidget.checkbox "Running" (#running s) ctx
            (* The resulting line is longer than 90 px — give it the full window width,
             * otherwise row_static truncates the text. *)
            val () = NkLayout.row_dynamic ctx 20.0 1
            val () = NkWidget.label
                       ("name=" ^ name ^ " volume=" ^ Real.toString volume)
                       NkKeys.text_left ctx
          in
            { name = name, volume = volume, running = running }
          end
    val () = NkWindow.end_ ctx
  in
    state
  end

(* Nuklear's window close button does not close the platform by itself: we finish the loop
 * when the user has closed this very window. *)
fun ui_closed (ctx : NkContext.t) = NkWindow.is_closed "sml-nuklear" ctx

fun run () =
  let
    val backend =
      NkBackend.create { width = 640, height = 480, title = "sml-nuklear" }
    val ctx = NkBackend.context backend

    fun step (state, alive) =
      if not alive
        then ()
        else
          let
            val () = NkContext.begin_input ctx
            val () = NkBackend.pump_input backend
            val () = NkContext.end_input ctx
            val state' = draw_ui ctx state
            val () = NkBackend.clear { r = 16, g = 32, b = 48, a = 255 } backend
            val () = NkBackend.render backend
            val () = NkBackend.flip backend
            val () = AlSystem.rest 0.016
            val alive' = NkBackend.is_alive backend andalso not (ui_closed ctx)
          in
            step (state', alive')
          end

    val () = step (initial, true)
    val () = NkBackend.destroy backend
    val () = print "sml-nuklear: frame loop finished\n"
  in
    ()
  end

val () =
  run ()
  handle NkError.NUKLEAR message =>
    print ("Nuklear error: " ^ message ^ "\n")
       | AlError.ALLEGRO { code, message } =>
    print ("Allegro error " ^ Int.toString code ^ ": " ^ message ^ "\n")
