(*! NkWidget.sml — implementation of NK_WIDGET. *)

structure NkWidget :> NK_WIDGET = struct
  local
    val nkx_widget_label =
      _import "nkx_widget_label" : MLton.Pointer.t * string * Int32.int -> unit;
    val nkx_widget_label_wrap =
      _import "nkx_widget_label_wrap" : MLton.Pointer.t * string -> unit;
    val nkx_widget_button =
      _import "nkx_widget_button" : MLton.Pointer.t * string -> Int32.int;
    val nkx_widget_checkbox =
      _import "nkx_widget_checkbox"
        : MLton.Pointer.t * string * Int32.int -> Int32.int;
    val nkx_widget_option =
      _import "nkx_widget_option"
        : MLton.Pointer.t * string * Int32.int -> Int32.int;
    val nkx_widget_progress =
      _import "nkx_widget_progress"
        : MLton.Pointer.t * Int32.int * Int32.int -> Int32.int;
  in
    fun label text align ctx =
      NkContext.use ctx
        (fn ptr => nkx_widget_label (ptr, text, Int32.fromInt align))

    fun label_wrap text ctx =
      NkContext.use ctx (fn ptr => nkx_widget_label_wrap (ptr, text))

    fun button text ctx =
      NkContext.use ctx
        (fn ptr => Int32.toInt (nkx_widget_button (ptr, text)) <> 0)

    fun checkbox text value ctx =
      NkContext.use ctx
        (fn ptr =>
          Int32.toInt
            (nkx_widget_checkbox (ptr, text, if value then 1 else 0))
          <> 0)

    fun option text selected ctx =
      NkContext.use ctx
        (fn ptr =>
          Int32.toInt
            (nkx_widget_option (ptr, text, if selected then 1 else 0))
          <> 0)

    fun progress value max ctx =
      NkContext.use ctx
        (fn ptr =>
          Int32.toInt (nkx_widget_progress (ptr, Int32.fromInt value, Int32.fromInt max)))
  end
end
