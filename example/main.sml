(*! example/main.sml — comprehensive sml-nuklear demo.
 *
 * Demonstrates most of the bindings API in the spirit of the demo shipped with Nuklear:
 * menu bar, tabs, tree, scrolling group, sliders, properties,
 * checkboxes, radio buttons, combo, text field and multiline editor,
 * color picker, chart, progress and theme switching.
 *
 * Application state — an immutable record; each frame returns a new one.
 *)

(* ------------------------------------------------------------------ *)
(* Application state.                                                 *)
(* ------------------------------------------------------------------ *)

type app_state =
  { name : string
  , notes : string
  , volume : real
  , playing : bool
  , tab : int
  , theme : int
  , combo : int
  , gain : real
  , quality : int
  , radio : int
    (* Interface accent color (picker on the Style tab). *)
  , color : { r : real, g : real, b : real, a : real }
    (* Window/canvas background color — changed by the Hue slider on the Style tab. *)
  , background : { r : int, g : int, b : int, a : int }
  , history : real list
  , frames : int
  , fps : real
  , last_time : real
  , quit : bool
  }

val history_len = 96

val initial : app_state =
  { name = "player"
  , notes = "Built with sml-nuklear.\nSecond line of text."
  , volume = 0.55
  , playing = true
  , tab = 0
  , theme = NkKeys.theme_dark
  , combo = 0
  , gain = 1.0
  , quality = 2
  , radio = 0
  , color = { r = 0.38, g = 0.66, b = 1.0, a = 1.0 }
  , background = { r = 18, g = 22, b = 30, a = 255 }
  , history = []
  , frames = 0
  , fps = 0.0
  , last_time = 0.0
  , quit = false
  }

val combo_options = [ "Low", "Medium", "High", "Ultra" ]

(* ------------------------------------------------------------------ *)
(* Helpers.                                                          *)
(* ------------------------------------------------------------------ *)

fun clamp01 x = Real.max (0.0, Real.min (1.0, x))

fun byte_of_real x = Real.round (clamp01 x * 255.0)

fun rgba_of_color c =
  { r = byte_of_real (#r c), g = byte_of_real (#g c)
  , b = byte_of_real (#b c), a = byte_of_real (#a c) }

fun fmt_real x = Real.fmt (StringCvt.FIX (SOME 2)) x

fun heading ctx text = NkWidget.label_colored text NkKeys.text_left
  { r = 150, g = 200, b = 255, a = 255 } ctx

(* ------------------------------------------------------------------ *)
(* Menu bar.                                                          *)
(* ------------------------------------------------------------------ *)

fun draw_menu ctx (s : app_state) =
  let
    val () = NkWindow.menubar_begin ctx
    val () = NkLayout.row_dynamic ctx 22.0 1

    val quit_clicked =
      if NkWindow.menu_begin
           { title = "File", align = NkKeys.text_left
           , width = 150.0, height = 110.0 } ctx
        then
          let
            val () = ignore (NkWindow.menu_item
                               { title = "New", align = NkKeys.text_left } ctx)
            val quit = NkWindow.menu_item
                         { title = "Quit", align = NkKeys.text_left } ctx
            val () = NkWindow.menu_end ctx
          in
            quit
          end
        else false

    val () =
      if NkWindow.menu_begin
           { title = "Help", align = NkKeys.text_left
           , width = 190.0, height = 70.0 } ctx
        then
          ( NkLayout.row_dynamic ctx 20.0 1
          ; ignore (NkWindow.menu_item
                      { title = "sml-nuklear demo", align = NkKeys.text_left } ctx)
          ; NkWindow.menu_end ctx )
        else ()

    val () = NkWindow.menubar_end ctx
  in
    if quit_clicked then { name = #name s, notes = #notes s, volume = #volume s
                         , playing = #playing s, tab = #tab s, theme = #theme s
                         , combo = #combo s, gain = #gain s
                         , quality = #quality s, radio = #radio s
                         , color = #color s, background = #background s
                         , history = #history s
                         , frames = #frames s, fps = #fps s
                         , last_time = #last_time s, quit = true }
    else s
  end

(* ------------------------------------------------------------------ *)
(* Tab "Controls".                                                    *)
(* ------------------------------------------------------------------ *)

fun draw_controls ctx (s : app_state) =
  let
    val () = heading ctx "Transport"
    val () = NkLayout.row ctx 28.0 [ 0.34, 0.33, 0.33 ]

    val playing =
      if NkWidget.button (if #playing s then "Pause" else "Play") ctx
        then not (#playing s)
        else #playing s

    val () = ignore (NkWidget.button "Stop" ctx)
    val () = ignore (NkWidget.button "Reload" ctx)

    val () = heading ctx "Volume"
    val () = NkLayout.row_dynamic ctx 25.0 1
    val volume =
      case NkValue.slider_real { min = 0.0, max = 1.0, step = 0.01 }
             (#volume s) ctx of
        SOME v => v
      | NONE => #volume s

    val () = ignore (NkWidget.progress (Real.round (volume * 100.0)) 100 ctx)

    val () = heading ctx "Gain (real property)"
    val () = NkLayout.row_dynamic ctx 25.0 1
    val gain =
      case NkValue.property_real
             { name = "Gain", min = 0.0, max = 4.0, step = 0.05 } (#gain s) ctx of
        SOME v => v
      | NONE => #gain s

    val () = heading ctx "Options"
    val () = NkLayout.row_dynamic ctx 22.0 1
    val playing2 = NkWidget.checkbox "Loop playback" playing ctx

    val () = NkLayout.row_dynamic ctx 22.0 3
    val r0 = NkWidget.option "Mono" (#radio s = 0) ctx
    val r1 = NkWidget.option "Stereo" (#radio s = 1) ctx
    val r2 = NkWidget.option "Surround" (#radio s = 2) ctx
    val radio =
      if r1 then 1 else if r2 then 2 else if r0 then 0 else #radio s

    val () = heading ctx "Quality (combo)"
    val () = NkLayout.row_dynamic ctx 25.0 1
    val combo =
      case NkValue.combo { options = combo_options } (#combo s) ctx of
        SOME i => i
      | NONE => #combo s
  in
    { name = #name s, notes = #notes s, volume = volume
    , playing = playing2, tab = #tab s, theme = #theme s, combo = combo
    , gain = gain, quality = #quality s, radio = radio, color = #color s
    , background = #background s
    , history = #history s, frames = #frames s, fps = #fps s
    , last_time = #last_time s, quit = #quit s }
  end

(* ------------------------------------------------------------------ *)
(* Tab "Text".                                                        *)
(* ------------------------------------------------------------------ *)

fun draw_text ctx (s : app_state) =
  let
    val () = heading ctx "Name"
    val () = NkLayout.row_dynamic ctx 25.0 1
    val name =
      case NkEdit.edit_string
             { flags = NkKeys.edit_field, max_len = 63 } (#name s) ctx of
        SOME v => v
      | NONE => #name s

    val () = heading ctx "Notes (multiline)"
    val () = NkLayout.row_dynamic ctx 110.0 1
    val notes =
      case NkEdit.edit_string
             { flags = NkKeys.edit_box + NkKeys.edit_allow_tab
             , max_len = 1024 } (#notes s) ctx of
        SOME v => v
      | NONE => #notes s
  in
    { name = name, notes = notes, volume = #volume s, playing = #playing s
    , tab = #tab s, theme = #theme s, combo = #combo s, gain = #gain s
    , quality = #quality s, radio = #radio s, color = #color s
    , background = #background s
    , history = #history s, frames = #frames s, fps = #fps s
    , last_time = #last_time s, quit = #quit s }
  end

(* ------------------------------------------------------------------ *)
(* Tab "Style".                                                       *)
(* ------------------------------------------------------------------ *)

fun draw_style ctx (s : app_state) =
  let
    val () = heading ctx "Theme"
    val () = NkLayout.row ctx 26.0 [ 0.34, 0.33, 0.33 ]
    fun pick theme =
      let
        val label =
          if theme = NkKeys.theme_dark then "Dark"
          else if theme = NkKeys.theme_light then "Light"
          else "Amber"
      in
        if NkWidget.button label ctx then theme else #theme s
      end
    val (ta, tb, tc) =
      ( pick NkKeys.theme_dark
      , pick NkKeys.theme_light
      , pick NkKeys.theme_amber
      )
    val theme =
      if ta <> #theme s then ta
      else if tb <> #theme s then tb
      else if tc <> #theme s then tc
      else #theme s

    val () = heading ctx "Accent color (picker)"
    val () = NkLayout.row_dynamic ctx 110.0 1
    val color =
      case NkValue.color_picker { alpha = true } (#color s) ctx of
        SOME c => c
      | NONE => #color s

    val () = NkLayout.row_static ctx 22.0 120 1
    val swatch = rgba_of_color color
    val () = ignore (NkWidget.button_color swatch ctx)

    (* Background of the entire application window: three channels 0..255. *)
    val () = heading ctx "Background (window clear color)"
    fun channel label current =
      let
        val () = NkLayout.row ctx 22.0 [ 0.3, 0.7 ]
        val () = NkWidget.label label NkKeys.text_left ctx
      in
        case NkValue.slider_int { min = 0, max = 255, step = 1 } current ctx of
          SOME v => v
        | NONE => current
      end
    val bg = #background s
    val br = channel "Red" (#r bg)
    val bg_g = channel "Green" (#g bg)
    val bb = channel "Blue" (#b bg)
    val background = { r = br, g = bg_g, b = bb, a = 255 }
  in
    { name = #name s, notes = #notes s, volume = #volume s
    , playing = #playing s, tab = #tab s, theme = theme, combo = #combo s
    , gain = #gain s, quality = #quality s, radio = #radio s, color = color
    , background = background
    , history = #history s, frames = #frames s, fps = #fps s
    , last_time = #last_time s, quit = #quit s }
  end

(* ------------------------------------------------------------------ *)
(* Main window with menu bar and tabs.                                *)
(* ------------------------------------------------------------------ *)

fun draw_main ctx (s : app_state) =
  let
    val rect = NkRect.make { x = 12.0, y = 12.0, w = 470.0, h = 545.0 }
    val visible =
      NkWindow.begin
        { title = "sml-nuklear demo"
        , rect = rect
        , flags = NkKeys.window_border + NkKeys.window_movable
                  + NkKeys.window_title + NkKeys.window_closable
                  + NkKeys.window_scalable
        }
        ctx
  in
    if not visible
      then s
      else
        let
          val s = draw_menu ctx s
          val () = NkLayout.row_dynamic ctx 26.0 3
          fun pick i = if NkWidget.selectable
                              (case i of 0 => "Controls" | 1 => "Text" | _ => "Style")
                              NkKeys.text_centered
                              (#tab s = i) ctx
                        then i
                        else #tab s
          val (c0, c1, c2) = (pick 0, pick 1, pick 2)
          val tab =
            if c0 <> #tab s then c0
            else if c1 <> #tab s then c1
            else if c2 <> #tab s then c2
            else #tab s
          val s = { name = #name s, notes = #notes s, volume = #volume s
                  , playing = #playing s, tab = tab, theme = #theme s
                  , combo = #combo s, gain = #gain s, quality = #quality s
                  , radio = #radio s, color = #color s
                  , background = #background s, history = #history s
                  , frames = #frames s, fps = #fps s
                  , last_time = #last_time s, quit = #quit s }
          val s =
            case tab of
              0 => draw_controls ctx s
            | 1 => draw_text ctx s
            | _ => draw_style ctx s
          val () = NkWindow.end_ ctx
        in
          s
        end
  end

(* ------------------------------------------------------------------ *)
(* Statistics window: chart, FPS, progress.                           *)
(* ------------------------------------------------------------------ *)

fun draw_stats ctx (s : app_state) =
  let
    val rect = NkRect.make { x = 494.0, y = 12.0, w = 320.0, h = 250.0 }
    val visible =
      NkWindow.begin
        { title = "Stats"
        , rect = rect
        , flags = NkKeys.window_border + NkKeys.window_movable
                  + NkKeys.window_title + NkKeys.window_closable
        }
        ctx
    val () = if visible then () else ()
  in
    if not visible
      then ()
      else
        let
          val () = heading ctx "Signal (plot)"
          val () = NkLayout.row_dynamic ctx 70.0 1
          val () = NkValue.plot
                     { kind = NkKeys.chart_lines, values = #history s, offset = 0 } ctx
          val () = NkLayout.row ctx 22.0 [ 0.5, 0.5 ]
          val () = NkWidget.label_colored ("FPS " ^ fmt_real (#fps s))
                     NkKeys.text_left { r = 150, g = 220, b = 150, a = 255 } ctx
          val () = NkWidget.label ("frame " ^ Int.toString (#frames s))
                     NkKeys.text_left ctx
          val () = heading ctx "Buffer"
          val () = NkLayout.row_dynamic ctx 22.0 1
          val () = ignore
                     (NkWidget.progress
                        (Real.round (#volume s * 100.0)) 100 ctx)
          val () = NkWindow.end_ ctx
        in
          ()
        end
  end

(* ------------------------------------------------------------------ *)
(* Tree and scrolling group window.                                   *)
(* ------------------------------------------------------------------ *)

fun draw_tree ctx (s : app_state) =
  let
    val rect = NkRect.make { x = 494.0, y = 274.0, w = 320.0, h = 300.0 }
    val visible =
      NkWindow.begin
        { title = "Tree & Groups"
        , rect = rect
        , flags = NkKeys.window_border + NkKeys.window_movable
                  + NkKeys.window_title + NkKeys.window_closable
                  + NkKeys.window_scroll_auto_hide
        }
        ctx
  in
    if not visible
      then ()
      else
        let
          val () = heading ctx "Tree"
          val () = NkLayout.row_dynamic ctx 20.0 1

          val () =
            if NkWindow.tree
                 { kind = NkKeys.tree_node, title = "Media"
                 , minimized = false, seed = 1 } ctx
              then
                ( NkLayout.row_dynamic ctx 20.0 1
                ; NkWidget.label "audio.flac" NkKeys.text_left ctx
                ; if NkWindow.tree
                       { kind = NkKeys.tree_tab, title = "Video"
                       , minimized = true, seed = 2 } ctx
                    then ( NkLayout.row_dynamic ctx 20.0 1
                         ; NkWidget.label "clip.mp4" NkKeys.text_left ctx
                         ; NkWindow.tree_pop ctx )
                    else ()
                ; NkWindow.tree_pop ctx )
              else ()

          val () = heading ctx "Group (scrolling)"
          val () = NkLayout.row_dynamic ctx 110.0 1
          val () =
            if NkWindow.group_begin
                 { title = "list", flags = NkKeys.window_border } ctx
              then
                let
                  fun opt i =
                    if i >= 12 then ()
                    else
                      ( NkLayout.row_dynamic ctx 20.0 1
                      ; NkWidget.label ("row " ^ Int.toString i) NkKeys.text_left ctx
                      ; opt (i + 1) )
                  val () = opt 0
                in
                  NkWindow.group_end ctx
                end
              else ()
          val () = NkLayout.row_dynamic ctx 22.0 1
          val () = NkWidget.label
                     ("playing=" ^ (if #playing s then "yes" else "no"))
                     NkKeys.text_left ctx
          val () = NkWindow.end_ ctx
        in
          ()
        end
  end

(* ------------------------------------------------------------------ *)
(* Updating state between frames (plot animation and FPS).       *)
(* ------------------------------------------------------------------ *)

fun update (s : app_state) =
  let
    val now = AlSystem.time ()
    val dt = if Real.== (#last_time s, 0.0) then 0.016 else now - #last_time s
    val frames = #frames s + 1
    val inst = if dt > 0.0 then 1.0 / dt else 0.0
    val fps = if #frames s = 0 then inst else #fps s * 0.9 + inst * 0.1
    val value = Real.fromInt frames / 10.0
    val sample = (Math.sin value) * 0.5 + (Math.sin (value * 0.37) * 0.3)
    val history =
      let
        val grown = sample :: #history s
        val n = List.length grown
      in
        if n > history_len then List.take (grown, history_len) else grown
      end
  in
    { name = #name s, notes = #notes s, volume = #volume s
    , playing = #playing s, tab = #tab s, theme = #theme s, combo = #combo s
    , gain = #gain s, quality = #quality s, radio = #radio s
    , color = #color s, background = #background s
    , history = history, frames = frames, fps = fps
    , last_time = now, quit = #quit s }
  end

(* ------------------------------------------------------------------ *)
(* Frame loop. *)
(* ------------------------------------------------------------------ *)

fun run () =
  let
    (* Fira Code 14 px: noticeably more compact than the built-in ProggyClean 16 px,
     * while glyphs remain distinguishable. *)
    val backend =
      NkBackend.create
        { width = 830, height = 590, title = "sml-nuklear demo"
        , font_path = SOME "vendor/font/FiraCode-Regular.ttf"
        , font_height = 14.0
        }
    val ctx = NkBackend.context backend
    val () = NkStyle.apply_theme NkKeys.theme_dark ctx
    val () = NkStyle.configure
               { rounding = 4.0, padding_x = 8.0, padding_y = 6.0, spacing = 4.0 }
               ctx

    fun accent_of color =
      let val c = rgba_of_color color
      in { r = #r c, g = #g c, b = #b c, a = 255 } end

    (* Style is rebuilt only on an actual theme or accent change:
     * nk_style_from_table resets the entire color table. *)
    fun restyle ctx s (prev_theme, prev_accent) =
      let
        val accent = accent_of (#color s)
        val theme_changed = #theme s <> prev_theme
        val accent_changed = accent <> prev_accent
      in
        if theme_changed then NkStyle.apply_theme (#theme s) ctx else ();
        NkStyle.configure
          { rounding = 4.0, padding_x = 8.0, padding_y = 6.0, spacing = 4.0 } ctx;
        NkStyle.set_accent accent ctx;
        ( #theme s, accent )
      end

    fun step (s : app_state) (alive : bool) (style_state : int * { r : int
        , g : int, b : int, a : int }) =
      if not alive orelse #quit s
        then ()
        else
          let
            val frame_start = AlSystem.time ()
            val () = NkContext.begin_input ctx
            val () = NkBackend.pump_input backend
            val () = NkContext.end_input ctx

            val s = update s
            val style_state = restyle ctx s style_state

            val s = draw_main ctx s
            val () = draw_stats ctx s
            val () = draw_tree ctx s

            (* Window background is taken from state: sliders on the Style tab
             * recolor the entire canvas, not just widgets. *)
            val () = NkBackend.clear (#background s) backend
            val () = NkBackend.render backend
            val () = NkBackend.flip backend

            (* Pacing: if vsync did not limit the frame, sleep to ~60 FPS. *)
            val elapsed = AlSystem.time () - frame_start
            val () = if elapsed < 0.016 then AlSystem.rest (0.016 - elapsed) else ()

            val alive' = NkBackend.is_alive backend
                         andalso not (NkWindow.is_closed "sml-nuklear demo" ctx)
          in
            step s alive' style_state
          end

    val initial_style =
      ( NkKeys.theme_dark, accent_of (#color initial) )
    val () = step (update initial) true initial_style
    val () = NkBackend.destroy backend
    val () = print "sml-nuklear: demo finished\n"
  in
    ()
  end

val () =
  run ()
  handle NkError.NUKLEAR message =>
    print ("Nuklear error: " ^ message ^ "\n")
       | AlError.ALLEGRO { code, message } =>
    print ("Allegro error " ^ Int.toString code ^ ": " ^ message ^ "\n")
