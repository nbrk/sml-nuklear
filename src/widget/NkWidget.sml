(*! NkWidget.sml — implementation of NK_WIDGET. *)

structure NkWidget :> NK_WIDGET = struct
  local
    val nkx_widget_label =
      _import "nkx_widget_label" : MLton.Pointer.t * string * Int32.int -> unit;
    val nkx_widget_label_wrap =
      _import "nkx_widget_label_wrap" : MLton.Pointer.t * string -> unit;
    val nkx_widget_label_colored =
      _import "nkx_widget_label_colored"
        : MLton.Pointer.t * string * Int32.int * Int32.int * Int32.int
          * Int32.int * Int32.int -> unit;
    val nkx_widget_button =
      _import "nkx_widget_button" : MLton.Pointer.t * string -> Int32.int;
    val nkx_widget_button_color =
      _import "nkx_widget_button_color"
        : MLton.Pointer.t * Int32.int * Int32.int * Int32.int * Int32.int
          -> Int32.int;
    val nkx_widget_checkbox =
      _import "nkx_widget_checkbox"
        : MLton.Pointer.t * string * Int32.int -> Int32.int;
    val nkx_widget_option =
      _import "nkx_widget_option"
        : MLton.Pointer.t * string * Int32.int -> Int32.int;
    val nkx_widget_selectable_label =
      _import "nkx_widget_selectable_label"
        : MLton.Pointer.t * string * Int32.int * Int32.int -> Int32.int;
    val nkx_widget_progress =
      _import "nkx_widget_progress"
        : MLton.Pointer.t * Int32.int * Int32.int -> Int32.int;

    fun b x = Int32.fromInt (if x then 1 else 0)
    fun bool_of x = Int32.toInt x <> 0

    (* MLton does not guarantee a terminating null after string bytes in FFI:
     * for computed strings (concatenations, Int.toString) C saw a "tail" of
     * foreign memory and drew garbage glyphs. An explicit null inside the value
     * makes the string a C string regardless of placement. *)
    fun cstr s = s ^ "\000"
  in
    fun label text align ctx =
      NkContext.use ctx
        (fn ptr => nkx_widget_label (ptr, cstr text, Int32.fromInt align))

    fun label_wrap text ctx =
      NkContext.use ctx (fn ptr => nkx_widget_label_wrap (ptr, cstr text))

    fun label_colored text align { r, g, b = blue, a } ctx =
      NkContext.use ctx
        (fn ptr =>
          nkx_widget_label_colored
            ( ptr, cstr text, Int32.fromInt align, Int32.fromInt r
            , Int32.fromInt g, Int32.fromInt blue, Int32.fromInt a ))

    fun button text ctx =
      NkContext.use ctx
        (fn ptr => bool_of (nkx_widget_button (ptr, cstr text)))

    fun button_color { r, g, b = blue, a } ctx =
      NkContext.use ctx
        (fn ptr =>
          bool_of
            ( nkx_widget_button_color
                ( ptr, Int32.fromInt r, Int32.fromInt g
                , Int32.fromInt blue, Int32.fromInt a ) ))

    fun checkbox text value ctx =
      NkContext.use ctx
        (fn ptr => bool_of (nkx_widget_checkbox (ptr, cstr text, b value)))

    fun option text selected ctx =
      NkContext.use ctx
        (fn ptr => bool_of (nkx_widget_option (ptr, cstr text, b selected)))

    fun selectable text align value ctx =
      NkContext.use ctx
        (fn ptr =>
          bool_of
            (nkx_widget_selectable_label
               (ptr, cstr text, Int32.fromInt align, b value)))

    fun progress value max ctx =
      NkContext.use ctx
        (fn ptr =>
          Int32.toInt
            (nkx_widget_progress (ptr, Int32.fromInt value, Int32.fromInt max)))
  end
end
