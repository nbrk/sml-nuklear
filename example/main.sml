(*! example/main.sml — port of the official Nuklear demo (example/extended.c).
 *
 * The official example consists of three windows: Button Demo, Basic Demo, and
 * Grid Demo. The bindings cover everything it uses:
 *  - images and icons (nk_image, buttons/menu/combo with images);
 *  - multiple font faces (14/18/20/22) in one atlas;
 *  - popup, context menus, and tooltip;
 *  - symbol buttons (NkKeys.symbol_xxx);
 *  - custom pie-menu on canvas (fill_circle/fill_arc/stroke_line,
 *    widget_bounds, mouse state).
 *
 * All state is an immutable record; each frame returns a new one.
 *)

(* ------------------------------------------------------------------ *)
(* Assets: texture IDs, loaded once at startup.    *)
(* ------------------------------------------------------------------ *)

type media =
  { unchecked : int, checked : int
  , rocket : int, cloud : int, pen : int
  , play : int, pause : int, stop : int, next : int, prev : int
  , tools : int, dir : int, copy : int, convert : int, del : int, edit : int
  , menu : int list
  , images : int list
  , font14 : int, font18 : int, font20 : int, font22 : int
  }

val no_texture = 0

fun load_or backend path =
  case NkBackend.load_texture path backend of
    SOME id => id
  | NONE => no_texture

fun load_media backend =
  let
    fun icon name = load_or backend ("example/assets/icons/" ^ name ^ ".png")
    fun image i = load_or backend ("example/assets/images/image" ^ Int.toString i ^ ".png")
  in
    { unchecked = icon "unchecked", checked = icon "checked"
    , rocket = icon "rocket", cloud = icon "cloud", pen = icon "pen"
    , play = icon "play", pause = icon "pause", stop = icon "stop"
    , next = icon "next", prev = icon "prev"
    , tools = icon "tools", dir = icon "directory"
    , copy = icon "copy", convert = icon "export"
    , del = icon "delete", edit = icon "edit"
    , menu = [ icon "home", icon "phone", icon "plane"
             , icon "wifi", icon "settings", icon "volume" ]
    , images = List.tabulate (9, fn i => image (i + 1))
    , font14 = 0, font18 = 1, font20 = 2, font22 = 3
    }
  end

(* ------------------------------------------------------------------ *)
(* State. *)
(* ------------------------------------------------------------------ *)

type button_state =
  { toggle0 : bool
  , toggle1 : bool
  , toggle2 : bool
  , option : int
  }

type basic_state =
  { image_active : bool
  , selected_image : int
  , selected_item : int
  , selected_icon : int
  , check0 : bool
  , check1 : bool
  , prog : int
  , pie : int
  , pie_active : bool
  , pie_x : real
  , pie_y : real
  , show_popup : bool
  , show_about : bool
  }

type grid_state =
  { text_float : string
  , text_hex : string
  , text_binary : string
  , text_name : string
  , check : bool
  , selected_item : int
  }

type overview_state =
  { check_left : bool
  , option_left : int
  , int_slider : int
  , float_slider : real
  , progress : int
  , prop_float : real
  , prop_int : int
  , color : { r : real, g : real, b : real, a : real }
  , theme : int
  , selected : bool
  , tooltip_demo : bool
  , frame : int
  }

type app_state =
  { button : button_state
  , basic : basic_state
  , grid : grid_state
  , overview : overview_state
  }

(* MLton does not allow non-ASCII characters in string literals, so
 * Cyrillic is assembled from UTF-8 code points. *)
fun utf8_code c =
  if c < 0x80
    then String.str (Char.chr c)
    else if c < 0x800
      then
        String.implode
          [ Char.chr (0xC0 + c div 64), Char.chr (0x80 + c mod 64) ]
      else
        String.implode
          [ Char.chr (0xE0 + c div 4096)
          , Char.chr (0x80 + (c div 64) mod 64)
          , Char.chr (0x80 + c mod 64)
          ]

fun utf8 cs = String.concat (List.map utf8_code cs)

(* "Hello, world" *)
val cyr_hello =
  utf8 [ 0x41F, 0x440, 0x438, 0x432, 0x435, 0x442
       , 0x2C, 0x20, 0x43C, 0x438, 0x440 ]

(* Cyrillic text sample: hello, world! plus alphabet letters *)
val cyr_alphabet =
  utf8
    [ 0x41A, 0x438, 0x440, 0x438, 0x43B, 0x43B, 0x438, 0x446, 0x430
    , 0x3A, 0x20
    , 0x43F, 0x440, 0x438, 0x432, 0x435, 0x442, 0x2C, 0x20
    , 0x43C, 0x438, 0x440, 0x21, 0x20
    , 0x401, 0x451, 0x20, 0x419, 0x439, 0x20
    , 0x429, 0x449, 0x20, 0x42A, 0x44A ]

(* "Name (input):" *)
val cyr_name_label =
  utf8
    [ 0x418, 0x43C, 0x44F, 0x20, 0x28, 0x432, 0x432, 0x43E, 0x434, 0x29
    , 0x3A ]

(* "Sparkline (moving)" *)
val cyr_spark_label =
  utf8
    [ 0x421, 0x43F, 0x430, 0x440, 0x43A, 0x43B, 0x430, 0x439, 0x43D
    , 0x20, 0x28, 0x434, 0x432, 0x438, 0x436, 0x435, 0x442, 0x441, 0x44F
    , 0x29 ]

val initial : app_state =
  { button =
      { toggle0 = true
      , toggle1 = false
      , toggle2 = true
      , option = 1
      }
  , basic =
      { image_active = false
      , selected_image = 3
      , selected_item = 0
      , selected_icon = 0
      , check0 = true
      , check1 = false
      , prog = 80
      , pie = 0
      , pie_active = false
      , pie_x = 0.0
      , pie_y = 0.0
      , show_popup = false
      , show_about = false
      }
  , grid =
      { text_float = "0.0"
      , text_hex = "0xFF"
      , text_binary = "1010"
      , text_name = cyr_hello
      , check = true
      , selected_item = 0
      }
  , overview =
      { check_left = false
      , option_left = 0
      , int_slider = 5
      , float_slider = 2.5
      , progress = 40
      , prop_float = 2.0
      , prop_int = 10
      , color = { r = 0.51, g = 0.70, b = 0.20, a = 1.0 }
      , theme = NkKeys.theme_dark
      , selected = false
      , tooltip_demo = false
      , frame = 0
      }
  }

val combo_items = [ "Item 0", "item 1", "item 2" ]
val icon_items = [ "Image 1", "Image 2", "Image 3" ]
val theme_items = [ "Dark", "Light", "Amber" ]
val weapon_items = [ "Fist", "Pistol", "Shotgun", "Plasma", "BFG" ]

fun byte_of_real x =
  Int.max (0, Int.min (255, Real.round (x * 255.0)))

fun nth (xs, i) =
  case List.drop (xs, i) of
    x :: _ => x
  | [] => no_texture

(* Font selection by index in media. *)
fun font media ctx index =
  NkContext.set_font index ctx

(* Row 0.15/0.85 with padding — like ui_widget in the original. *)
fun ui_widget ctx height =
  ( NkLayout.row ctx height [ 0.15, 0.85 ]
  ; NkLayout.spacing ctx 1 )

fun edit_text ctx flags max_len value =
  case NkEdit.edit_string { flags = flags, max_len = max_len } value ctx of
    SOME v => v
  | NONE => value

(* Text field with input filter: like in the original (float/hex/binary). *)
fun edit_filtered ctx filter max_len value =
  case
    NkEdit.edit_string_filtered
      { flags = NkKeys.edit_field, max_len = max_len, filter = filter }
      value ctx of
    SOME v => v
  | NONE => value

(* Section header text (font_18 in the original). *)
fun heading media ctx text =
  ( font media ctx (#font18 media)
  ; NkLayout.row_dynamic ctx 22.0 1
  ; NkWidget.label_colored text NkKeys.text_left
      { r = 150, g = 200, b = 255, a = 255 } ctx
  ; font media ctx (#font14 media) )

(* ------------------------------------------------------------------ *)
(* Button Demo.                                                       *)
(* ------------------------------------------------------------------ *)

fun draw_button_demo media ctx (s : button_state) =
  let
    val visible =
      NkWindow.begin
        { title = "Button Demo"
        , rect = NkRect.make { x = 10.0, y = 10.0, w = 240.0, h = 560.0 }
        , flags = NkKeys.window_border + NkKeys.window_movable
                  + NkKeys.window_title
        }
        ctx
  in
    if not visible
      then ( NkWindow.end_ ctx; s )
      else
        let
          val () = font media ctx (#font20 media)
          (* Menu bar with an image + three icon buttons. *)
          val () = NkWindow.menubar_begin ctx
          val () = NkLayout.row_static ctx 40.0 40 4
          val () =
            if NkWindow.menu_begin_image
                 { title = "Music", align = NkKeys.text_left
                 , image = #play media, width = 110.0, height = 120.0 } ctx
              then
                ( NkLayout.row_dynamic ctx 25.0 1
                ; ignore (NkWindow.menu_item_image
                            { image = #play media, title = "Play"
                            , align = NkKeys.text_right } ctx)
                ; ignore (NkWindow.menu_item_image
                            { image = #stop media, title = "Stop"
                            , align = NkKeys.text_right } ctx)
                ; ignore (NkWindow.menu_item_image
                            { image = #pause media, title = "Pause"
                            , align = NkKeys.text_right } ctx)
                ; ignore (NkWindow.menu_item_image
                            { image = #next media, title = "Next"
                            , align = NkKeys.text_right } ctx)
                ; ignore (NkWindow.menu_item_image
                            { image = #prev media, title = "Prev"
                            , align = NkKeys.text_right } ctx)
                ; NkWindow.menu_end ctx )
              else ()
          val () = ignore (NkWidget.button_image (#tools media) ctx)
          val () = ignore (NkWidget.button_image (#cloud media) ctx)
          val () = ignore (NkWidget.button_image (#pen media) ctx)
          val () = NkWindow.menubar_end ctx

          (* Push buttons. *)
          val () = heading media ctx "Push buttons"
          val () = ui_widget ctx 35.0
          val () = ignore (NkWidget.button "Push me" ctx)
          val () = ui_widget ctx 35.0
          val () = ignore
                     (NkWidget.button_image_label
                        { image = #rocket media, text = "Styled"
                        , align = NkKeys.text_centered } ctx)

          (* Repeater. *)
          val () = heading media ctx "Repeater"
          val () = ui_widget ctx 35.0
          val () = ignore (NkWidget.button "Press me" ctx)

          (* Toggle buttons: checked/unchecked icon. *)
          val () = heading media ctx "Toggle buttons"
          fun toggle value =
            let
              val () = ui_widget ctx 35.0
              val icon = if value then #checked media else #unchecked media
              val clicked =
                NkWidget.button_image_label
                  { image = icon, text = "Toggle", align = NkKeys.text_left } ctx
            in
              if clicked then not value else value
            end
          val toggle0 = toggle (#toggle0 s)
          val toggle1 = toggle (#toggle1 s)
          val toggle2 = toggle (#toggle2 s)

          (* Radio buttons: circle symbols. *)
          val () = heading media ctx "Radio buttons"
          fun radio i current =
            let
              val () = ui_widget ctx 35.0
              val symbol =
                if current = i then NkKeys.symbol_circle_outline
                else NkKeys.symbol_circle_solid
              val clicked =
                NkWidget.button_symbol_label
                  { symbol = symbol, text = "Select"
                  , align = NkKeys.text_left } ctx
            in
              if clicked then i else current
            end
          val opt0 = radio 0 (#option s)
          val opt1 = radio 1 (#option s)
          val opt2 = radio 2 (#option s)
          val option =
            if opt0 <> #option s then opt0
            else if opt1 <> #option s then opt1
            else if opt2 <> #option s then opt2
            else #option s

          (* Contextual menu on right-click in the window area. *)
          val () = heading media ctx "Contextual menu"
          val bounds =
            let
              val () = NkLayout.row_dynamic ctx 28.0 1
              val () = NkWidget.label "Right click me" NkKeys.text_left ctx
            in
              NkWidget.widget_bounds ctx
            end
          val () =
            if NkWindow.contextual_begin
                 { flags = 0, width = 150.0, height = 300.0
                 , trigger = bounds } ctx
              then
                ( NkLayout.row_dynamic ctx 26.0 1
                ; ignore (NkWindow.contextual_item_image
                            { image = #copy media, title = "Clone"
                            , align = NkKeys.text_right } ctx)
                ; ignore (NkWindow.contextual_item_image
                            { image = #del media, title = "Delete"
                            , align = NkKeys.text_right } ctx)
                ; ignore (NkWindow.contextual_item_image
                            { image = #convert media, title = "Convert"
                            , align = NkKeys.text_right } ctx)
                ; ignore (NkWindow.contextual_item_image
                            { image = #edit media, title = "Edit"
                            , align = NkKeys.text_right } ctx)
                ; NkWindow.contextual_end ctx )
              else ()

          val () = font media ctx (#font14 media)
          val () = NkWindow.end_ ctx
        in
          { toggle0 = toggle0
          , toggle1 = toggle1
          , toggle2 = toggle2
          , option = option
          }
        end
  end

(* ------------------------------------------------------------------ *)
(* Basic Demo.                                                        *)
(* ------------------------------------------------------------------ *)

fun draw_basic_demo media ctx (s : basic_state) =
  let
    val visible =
      NkWindow.begin
        { title = "Basic Demo"
        , rect = NkRect.make { x = 260.0, y = 10.0, w = 320.0, h = 560.0 }
        , flags = NkKeys.window_border + NkKeys.window_movable
                  + NkKeys.window_title
        }
        ctx
  in
    if not visible
      then ( NkWindow.end_ ctx; s )
      else
        let
          val () = font media ctx (#font20 media)

          (* Popup & Images. *)
          val () = heading media ctx "Popup & Scrollbar & Images"
          val () = ui_widget ctx 35.0
          val image_active =
            if NkWidget.button_image_label
                 { image = #dir media, text = "Images"
                 , align = NkKeys.text_centered } ctx
              then not (#image_active s)
              else #image_active s

          val () = heading media ctx "Selected Image"
          val () = NkLayout.row ctx 100.0 [ 0.15, 0.50, 0.35 ]
          val () = NkLayout.spacing ctx 1
          val () =
            NkWidget.image (nth (#images media, #selected_image s)) ctx

          (* Image popup: image grid via nk_button_image.
           * Clicking a thumbnail selects the image and closes the popup. *)
          val (selected_image, image_active) =
            if not image_active
              then ( #selected_image s, false )
              else
                if NkWindow.popup_begin
                     { kind = NkKeys.popup_static, title = "Image Popup"
                     , flags = 0
                     , rect = NkRect.make
                         { x = 265.0, y = 0.0, w = 320.0, h = 220.0 } } ctx
                  then
                    let
                      val () = NkLayout.row_static ctx 82.0 82 3
                      fun pick i chosen =
                        if i >= 9
                          then chosen
                          else
                            let
                              val clicked =
                                NkWidget.button_image (nth (#images media, i)) ctx
                            in
                              pick (i + 1) (if clicked then SOME i else chosen)
                            end
                      val chosen = pick 0 NONE
                      val () = NkWindow.popup_end ctx
                    in
                      case chosen of
                        SOME i => ( i, false )
                      | NONE => ( #selected_image s, true )
                    end
                  else ( #selected_image s, false )

          (* Combo box: text and "icon" variants. *)
          val () = heading media ctx "Combo box"
          val () = ui_widget ctx 40.0
          val selected_item =
            case NkValue.combo { options = combo_items }
                   (#selected_item s) ctx of
              SOME i => i
            | NONE => #selected_item s
          val () = ui_widget ctx 40.0
          val selected_icon =
            case NkValue.combo { options = icon_items }
                   (#selected_icon s) ctx of
              SOME i => i
            | NONE => #selected_icon s

          (* Checkbox. *)
          val () = heading media ctx "Checkbox"
          val () = ui_widget ctx 30.0
          val check0 = NkWidget.checkbox "Flag 1" (#check0 s) ctx
          val () = ui_widget ctx 30.0
          val check1 = NkWidget.checkbox "Flag 2" (#check1 s) ctx

          (* Progressbar. *)
          val () = heading media ctx "Progressbar"
          val () = ui_widget ctx 35.0
          val prog = NkWidget.progress (#prog s) 100 ctx

          (* Pie menu on right-click: custom widget on canvas.
           * A button opens the menu; a fan of 6 icons is drawn directly
           * via NkCanvas; the active sector is determined by the cursor angle. *)
          val () = heading media ctx "Pie menu"
          val () = NkLayout.row_dynamic ctx 24.0 1
          val start_pie = NkWidget.button "Open pie menu" ctx
          val pie_active =
            if start_pie then true else #pie_active s
          val (pie, pie_active, pie_x, pie_y) =
            if not pie_active
              then ( #pie s, false, #pie_x s, #pie_y s )
              else
                let
                  (* Area under the fan. *)
                  val () = NkLayout.row_dynamic ctx 150.0 1
                  val area = NkWidget.widget_bounds ctx
                  val cx = NkRect.x area + NkRect.w area / 2.0
                  val cy = NkRect.y area + NkRect.h area / 2.0
                  val radius = 60.0
                  val items = List.length (#menu media)
                  val step =
                    6.2831853071795864 / Real.fromInt (Int.max (1, items))
                  val pos = NkInput.mouse_pos ctx
                  val dx = NkVec2.x pos - cx
                  val dy = NkVec2.y pos - cy
                  val angle0 = Real.fromInt (Real.round (Math.atan2 (dy, dx) * 100.0)) / 100.0
                  val angle =
                    if angle0 < 0.0 then angle0 + 6.2831853071795864 else angle0
                  val active =
                    Int.min (items - 1, Real.floor (angle / step))
                  val () = NkCanvas.fill_circle
                             { rect = NkRect.make
                                 { x = cx - radius, y = cy - radius
                                 , w = radius * 2.0, h = radius * 2.0 }
                             , color = { r = 50, g = 50, b = 50, a = 255 } } ctx
                  fun sector i a_min =
                    if i >= items
                      then ()
                      else
                        let
                          val a_max = a_min + step
                          val col =
                            if i = active
                              then { r = 45, g = 100, b = 255, a = 255 }
                              else { r = 60, g = 60, b = 60, a = 255 }
                          val () = NkCanvas.fill_arc
                                     { center = NkVec2.make { x = cx, y = cy }
                                     , radius = radius
                                     , a_min = a_min, a_max = a_max
                                     , color = col } ctx
                          val a_mid = a_min + step / 2.0
                          val r2 = radius * 0.62
                          val ix = cx + r2 * Math.cos a_mid
                          val iy = cy + r2 * Math.sin a_mid
                          val () = NkCanvas.draw_image
                                     { image = nth (#menu media, i)
                                     , rect = NkRect.make
                                         { x = ix - 14.0, y = iy - 14.0
                                         , w = 28.0, h = 28.0 }
                                     , color = { r = 255, g = 255, b = 255, a = 255 }
                                     } ctx
                        in
                          sector (i + 1) a_max
                        end
                  val () = sector 0 0.0
                  val close = NkWidget.button "Close pie menu" ctx
                  val chosen = if close then active else #pie s
                in
                  ( chosen, not close, cx, cy )
                end

          (* About popup window. *)
          val show_about =
            if not (#show_about s)
              then false
              else
                if NkWindow.popup_begin
                     { kind = NkKeys.popup_static, title = "About"
                     , flags = NkKeys.window_closable
                     , rect = NkRect.make
                         { x = 20.0, y = 100.0, w = 300.0, h = 190.0 } } ctx
                  then
                    ( NkLayout.row_dynamic ctx 20.0 1
                    ; NkWidget.label "Nuklear" NkKeys.text_left ctx
                    ; NkWidget.label "By Micha Mettke" NkKeys.text_left ctx
                    ; NkWidget.label
                        "nuklear is licensed under the public domain License."
                        NkKeys.text_left ctx
                    ; NkWindow.popup_end ctx
                    ; true )
                  else false

          val show_popup =
            if not (#show_popup s)
              then false
              else
                if NkWindow.popup_begin
                     { kind = NkKeys.popup_static, title = "Error"
                     , flags = 0
                     , rect = NkRect.make
                         { x = 20.0, y = 100.0, w = 220.0, h = 90.0 } } ctx
                  then
                    let
                      val () = NkLayout.row_dynamic ctx 25.0 1
                      val () = NkWidget.label "A terrible error has occurred"
                                 NkKeys.text_left ctx
                      val () = NkLayout.row_dynamic ctx 25.0 2
                      val ok = NkWidget.button "OK" ctx
                      val cancel = NkWidget.button "Cancel" ctx
                      val () = if ok orelse cancel
                                 then NkWindow.popup_close ctx
                                 else ()
                      val () = NkWindow.popup_end ctx
                    in
                      not (ok orelse cancel)
                    end
                  else false

          val () = NkLayout.row_dynamic ctx 28.0 1
          val show_popup' =
            if NkWidget.button "Show popup" ctx then true else show_popup

          val () = font media ctx (#font14 media)
          val () = NkWindow.end_ ctx
        in
          { image_active = image_active
          , selected_image = selected_image
          , selected_item = selected_item
          , selected_icon = selected_icon
          , check0 = check0
          , check1 = check1
          , prog = prog
          , pie = pie
          , pie_active = pie_active
          , pie_x = pie_x
          , pie_y = pie_y
          , show_popup = show_popup'
          , show_about = show_about
          }
        end
  end

(* ------------------------------------------------------------------ *)
(* Grid Demo.                                                         *)
(* ------------------------------------------------------------------ *)

fun draw_grid_demo media ctx (s : grid_state) =
  let
    val visible =
      NkWindow.begin
        { title = "Grid Demo"
        , rect = NkRect.make { x = 10.0, y = 578.0, w = 570.0, h = 208.0 }
        , flags = NkKeys.window_border + NkKeys.window_movable
                  + NkKeys.window_title + NkKeys.window_no_scrollbar
        }
        ctx
  in
    if not visible
      then ( NkWindow.end_ ctx; s )
      else
        let
          val () = font media ctx (#font18 media)
          (* Cyrillic in labels: the default atlas is baked with Latin+Cyrillic. *)
          val () = NkLayout.row_dynamic ctx 24.0 1
          val () = NkWidget.label cyr_alphabet NkKeys.text_left ctx
          val () = NkLayout.row_dynamic ctx 30.0 2
          val () = NkWidget.label cyr_name_label NkKeys.text_right ctx
          val text_name = edit_text ctx NkKeys.edit_field 64 (#text_name s)
          val () = NkLayout.row_dynamic ctx 30.0 2
          val () = NkWidget.label "Floating point:" NkKeys.text_right ctx
          val text_float =
            edit_filtered ctx NkKeys.filter_float 64 (#text_float s)
          val () = NkWidget.label "Hexadecimal:" NkKeys.text_right ctx
          val text_hex =
            edit_filtered ctx NkKeys.filter_hex 64 (#text_hex s)
          val () = NkWidget.label "Binary:" NkKeys.text_right ctx
          val text_binary =
            edit_filtered ctx NkKeys.filter_binary 64 (#text_binary s)
          val () = NkWidget.label "Checkbox:" NkKeys.text_right ctx
          val check = NkWidget.checkbox "Check me" (#check s) ctx
          val () = NkWidget.label "Combobox:" NkKeys.text_right ctx
          val selected_item =
            case NkValue.combo { options = combo_items }
                   (#selected_item s) ctx of
              SOME i => i
            | NONE => #selected_item s
          val () = font media ctx (#font14 media)
          val () = NkWindow.end_ ctx
        in
          { text_float = text_float
          , text_hex = text_hex
          , text_binary = text_binary
          , text_name = text_name
          , check = check
          , selected_item = selected_item
          }
        end
  end

(* ------------------------------------------------------------------ *)
(* Overview — the other API widgets. *)
(* ------------------------------------------------------------------ *)

fun draw_overview media ctx (s : overview_state) =
  let
    val visible =
      NkWindow.begin
        { title = "Overview"
        , rect = NkRect.make { x = 590.0, y = 10.0, w = 420.0, h = 840.0 }
        , flags = NkKeys.window_border + NkKeys.window_movable
                  + NkKeys.window_title + NkKeys.window_scalable
                  + NkKeys.window_scroll_auto_hide
        }
        ctx
  in
    if not visible
      then ( NkWindow.end_ ctx; s )
      else
        let
          (* Style selector. *)
          val () = NkLayout.row_dynamic ctx 25.0 2
          val () = NkWidget.label "Style:" NkKeys.text_left ctx
          val theme =
            case NkValue.combo { options = theme_items } (#theme s) ctx of
              SOME i => i
            | NONE => #theme s

          (* Text. *)
          val () = heading media ctx "Text"
          val () = NkLayout.row_dynamic ctx 20.0 1
          val () = NkWidget.label "Label aligned left" NkKeys.text_left ctx
          val () = NkWidget.label "Label aligned centered"
                     NkKeys.text_centered ctx
          val () = NkWidget.label "Label aligned right" NkKeys.text_right ctx
          val () = NkWidget.label_colored "Blue text" NkKeys.text_left
                     { r = 80, g = 140, b = 255, a = 255 } ctx
          val () = NkWidget.label_colored "Yellow text" NkKeys.text_left
                     { r = 255, g = 255, b = 0, a = 255 } ctx
          val () = NkLayout.row_static ctx 50.0 250 1
          val () = NkWidget.label_wrap
                     ("This is a very long line to hopefully get this text "
                      ^ "to be wrapped into multiple lines to show line "
                      ^ "wrapping") ctx

          (* Symbols: symbol buttons in a row. *)
          val () = heading media ctx "Symbols"
          val () = NkLayout.row_static ctx 26.0 26 10
          val () = List.app
                     (fn sym => ignore (NkWidget.button_symbol sym ctx))
                     [ NkKeys.symbol_circle_solid, NkKeys.symbol_rect_solid
                     , NkKeys.symbol_circle_outline, NkKeys.symbol_rect_outline
                     , NkKeys.symbol_triangle_up, NkKeys.symbol_triangle_right
                     , NkKeys.symbol_triangle_down, NkKeys.symbol_triangle_left
                     , NkKeys.symbol_chevron_down, NkKeys.symbol_x ]

          (* Buttons. *)
          val () = heading media ctx "Buttons"
          val () = NkLayout.row_static ctx 30.0 80 3
          val () = ignore (NkWidget.button "Button" ctx)
          val () = ignore (NkWidget.button "Repeater" ctx)
          val () = ignore (NkWidget.button_color
                             { r = 0, g = 0, b = 255, a = 255 } ctx)
          val () = NkLayout.row_static ctx 30.0 100 2
          val () = ignore
                     (NkWidget.button_symbol_label
                        { symbol = NkKeys.symbol_triangle_left, text = "prev"
                        , align = NkKeys.text_right } ctx)
          val () = ignore
                     (NkWidget.button_symbol_label
                        { symbol = NkKeys.symbol_triangle_right, text = "next"
                        , align = NkKeys.text_left } ctx)

          (* Checkbox / radio / selectable. *)
          val () = heading media ctx "Basic"
          val () = NkLayout.row_dynamic ctx 22.0 1
          val check_left = NkWidget.checkbox "Check me" (#check_left s) ctx
          val () = NkLayout.row_static ctx 25.0 80 3
          val o0 = NkWidget.option "optionA" (#option_left s = 0) ctx
          val o1 = NkWidget.option "optionB" (#option_left s = 1) ctx
          val o2 = NkWidget.option "optionC" (#option_left s = 2) ctx
          val option_left =
            if o0 then 0 else if o1 then 1 else if o2 then 2 else #option_left s
          val () = NkLayout.row_static ctx 18.0 150 1
          val selected = NkWidget.selectable "Selectable" NkKeys.text_left
                           (#selected s) ctx

          (* Slider / progress / property. *)
          val () = NkLayout.row ctx 25.0 [ 120.0, 150.0 ]
          val () = NkWidget.label "Slider int" NkKeys.text_left ctx
          val int_slider =
            case NkValue.slider_int { min = 0, max = 10, step = 1 }
                   (#int_slider s) ctx of
              SOME v => v
            | NONE => #int_slider s
          val () = NkLayout.row ctx 25.0 [ 120.0, 150.0 ]
          val () = NkWidget.label "Slider float" NkKeys.text_left ctx
          val float_slider =
            case NkValue.slider_real { min = 0.0, max = 5.0, step = 0.5 }
                   (#float_slider s) ctx of
              SOME v => v
            | NONE => #float_slider s
          val () = NkLayout.row ctx 25.0 [ 120.0, 150.0 ]
          val () = NkWidget.label "Progressbar" NkKeys.text_left ctx
          val progress = NkWidget.progress (#progress s) 100 ctx
          val () = NkLayout.row ctx 25.0 [ 120.0, 150.0 ]
          val () = NkWidget.label "Property float" NkKeys.text_left ctx
          val prop_float =
            case NkValue.property_real
                   { name = "Float", min = 0.0, max = 64.0, step = 0.1 }
                   (#prop_float s) ctx of
              SOME v => v
            | NONE => #prop_float s
          val () = NkLayout.row ctx 25.0 [ 120.0, 150.0 ]
          val () = NkWidget.label "Property int" NkKeys.text_left ctx
          val prop_int =
            case NkValue.property_int
                   { name = "Int", min = 0, max = 100, step = 1 }
                   (#prop_int s) ctx of
              SOME v => v
            | NONE => #prop_int s

          (* Flex row. *)
          val () = heading media ctx "Flex row"
          val () = NkLayout.row_begin ctx NkKeys.layout_dynamic 24.0 3
          val () = NkLayout.row_push ctx 0.2
          val () = NkWidget.label "left" NkKeys.text_left ctx
          val () = NkLayout.row_push ctx 0.6
          val () = NkWidget.label "center" NkKeys.text_centered ctx
          val () = NkLayout.row_push ctx 0.2
          val () = NkWidget.label "right" NkKeys.text_right ctx
          val () = NkLayout.row_end ctx

          (* Color picker + swatch. *)
          val () = heading media ctx "Color picker"
          val () = NkLayout.row_dynamic ctx 110.0 1
          val color =
            case NkValue.color_picker { alpha = true } (#color s) ctx of
              SOME c => c
            | NONE => #color s
          val () = NkLayout.row_static ctx 22.0 120 1
          val () = ignore
                     (NkWidget.button_color
                        { r = byte_of_real (#r color)
                        , g = byte_of_real (#g color)
                        , b = byte_of_real (#b color)
                        , a = byte_of_real (#a color)
                        } ctx)

          (* Chart. *)
          val () = heading media ctx "Chart"
          val () = NkLayout.row_dynamic ctx 90.0 1
          val columns =
            List.tabulate
              (32, fn i => Real.abs (Math.sin (Real.fromInt i * 0.3)))
          val lines =
            List.tabulate
              (32, fn i =>
                0.5 + 0.5 * Real.abs (Math.cos (Real.fromInt i * 0.2)))
          val _ =
            NkValue.chart
              { min = 0.0
              , max = 1.0
              , channels =
                  [ { kind = NkKeys.chart_column, values = columns }
                  , { kind = NkKeys.chart_lines, values = lines }
                  ]
              }
              ctx

          (* Sparkline: a "moving" chart. Values shift every frame,
           * so the curve runs left — a visual indicator of flow. *)
          val () = heading media ctx cyr_spark_label
          val () = NkLayout.row_dynamic ctx 40.0 1
          val frame = #frame s
          val spark =
            List.tabulate
              ( 48
              , fn i =>
                  let
                    val t = Real.fromInt (frame + i)
                  in
                    0.5 + 0.45 * Math.sin (t * 0.25)
                  end )
          val _ =
            NkValue.plot
              { kind = NkKeys.chart_lines, values = spark, offset = 0 } ctx

          (* Tooltip. *)
          val () = heading media ctx "Tooltip"
          val () = NkLayout.row_static ctx 24.0 200 1
          val () =
            ( NkWidget.label "Hover for tooltip" NkKeys.text_left ctx
            ; NkWidget.tooltip "This is a default tooltip" ctx )

          (* Rule. *)
          val () = NkLayout.row_dynamic ctx 4.0 1
          val () = NkWidget.rule_horizontal
                     { r = 120, g = 140, b = 170, a = 255, rounding = true } ctx

          (* Group with scrolling. *)
          val () = heading media ctx "Group"
          val () = NkLayout.row_dynamic ctx 90.0 1
          val () =
            if NkWindow.group_begin
                 { title = "list", flags = NkKeys.window_border } ctx
              then
                let
                  fun rows i =
                    if i >= 12
                      then ()
                      else
                        ( NkLayout.row_dynamic ctx 18.0 1
                        ; NkWidget.label ("row " ^ Int.toString i)
                            NkKeys.text_left ctx
                        ; rows (i + 1) )
                  val () = rows 0
                in
                  NkWindow.group_end ctx
                end
              else ()

          val () = NkWindow.end_ ctx
        in
          { check_left = check_left
          , option_left = option_left
          , int_slider = int_slider
          , float_slider = float_slider
          , progress = progress
          , prop_float = prop_float
          , prop_int = prop_int
          , color = color
          , theme = theme
          , selected = selected
          , tooltip_demo = #tooltip_demo s
          , frame = #frame s + 1
          }
        end
  end

(* ------------------------------------------------------------------ *)
(* Frame loop. *)
(* ------------------------------------------------------------------ *)

fun run () =
  let
    val font_path = "vendor/font/FiraCode-Regular.ttf"
    val backend =
      NkBackend.create_with_fonts
        { width = 1040, height = 880, title = "sml-nuklear demo"
        , fonts =
            [ { path = SOME font_path, height = 11.0 }
            , { path = SOME font_path, height = 13.0 }
            , { path = SOME font_path, height = 15.0 }
            , { path = SOME font_path, height = 17.0 }
            ]
        }
    val ctx = NkBackend.context backend
    val media = load_media backend
    val style =
      { rounding = 4.0, padding_x = 8.0, padding_y = 6.0, spacing = 4.0 }
    val () = NkStyle.apply_theme NkKeys.theme_dark ctx
    val () = NkStyle.configure style ctx

    val applied = ref NkKeys.theme_dark
    fun restyle theme =
      if theme = ! applied
        then ()
        else
          ( NkStyle.apply_theme theme ctx
          ; NkStyle.configure style ctx
          ; applied := theme )

    fun step (s : app_state) alive =
      if not alive
        then ()
        else
          let
            val frame_start = AlSystem.time ()
            val () = NkContext.begin_input ctx
            val () = NkBackend.pump_input backend
            val () = NkContext.end_input ctx

            val () = restyle (#theme (#overview s))

            val button = draw_button_demo media ctx (#button s)
            val basic = draw_basic_demo media ctx (#basic s)
            val grid = draw_grid_demo media ctx (#grid s)
            val overview = draw_overview media ctx (#overview s)
            val s =
              { button = button, basic = basic, grid = grid
              , overview = overview }

            val () = NkBackend.clear { r = 51, g = 51, b = 51, a = 255 } backend
            val () = NkBackend.render backend
            val () = NkBackend.flip backend

            val elapsed = AlSystem.time () - frame_start
            val () =
              if elapsed < 0.016
                then AlSystem.rest (0.016 - elapsed)
                else ()

            val alive' =
              NkBackend.is_alive backend
              andalso not (NkWindow.is_closed "Button Demo" ctx)
          in
            step s alive'
          end

    val () = step initial true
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
