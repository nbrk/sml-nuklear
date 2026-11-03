(*! NkWindow.sml — implementation of NK_WINDOW. *)

structure NkWindow :> NK_WINDOW = struct
  local
    val nkx_window_begin =
      _import "nkx_window_begin"
        : MLton.Pointer.t * string * Real32.real * Real32.real * Real32.real
          * Real32.real * Int32.int -> Int32.int;
    val nkx_window_end = _import "nkx_window_end" : MLton.Pointer.t -> unit;
    val nkx_window_is_closed =
      _import "nkx_window_is_closed" : MLton.Pointer.t * string -> Int32.int;
    val nkx_window_close =
      _import "nkx_window_close" : MLton.Pointer.t * string -> unit;

    val nkx_widget_group_begin =
      _import "nkx_widget_group_begin"
        : MLton.Pointer.t * string * Int32.int -> Int32.int;
    val nkx_widget_group_end =
      _import "nkx_widget_group_end" : MLton.Pointer.t -> unit;

    val nkx_widget_tree =
      _import "nkx_widget_tree"
        : MLton.Pointer.t * Int32.int * string * Int32.int * Int32.int
          -> Int32.int;
    val nkx_widget_tree_pop =
      _import "nkx_widget_tree_pop" : MLton.Pointer.t -> unit;

    val nkx_widget_menubar_begin =
      _import "nkx_widget_menubar_begin" : MLton.Pointer.t -> unit;
    val nkx_widget_menubar_end =
      _import "nkx_widget_menubar_end" : MLton.Pointer.t -> unit;

    val nkx_widget_menu_begin =
      _import "nkx_widget_menu_begin"
        : MLton.Pointer.t * string * Int32.int * Real32.real * Real32.real
          -> Int32.int;
    val nkx_widget_menu_item =
      _import "nkx_widget_menu_item"
        : MLton.Pointer.t * string * Int32.int -> Int32.int;
    val nkx_widget_menu_end =
      _import "nkx_widget_menu_end" : MLton.Pointer.t -> unit;

    val nkx_widget_menu_begin_image_label =
      _import "nkx_widget_menu_begin_image_label"
        : MLton.Pointer.t * string * Int32.int * Int32.int * Real32.real
          * Real32.real -> Int32.int;
    val nkx_widget_menu_item_image_label =
      _import "nkx_widget_menu_item_image_label"
        : MLton.Pointer.t * Int32.int * string * Int32.int -> Int32.int;

    val nkx_popup_begin =
      _import "nkx_popup_begin"
        : MLton.Pointer.t * Int32.int * string * Int32.int * Real32.real
          * Real32.real * Real32.real * Real32.real -> Int32.int;
    val nkx_popup_close = _import "nkx_popup_close" : MLton.Pointer.t -> unit;
    val nkx_popup_end = _import "nkx_popup_end" : MLton.Pointer.t -> unit;

    val nkx_contextual_begin =
      _import "nkx_contextual_begin"
        : MLton.Pointer.t * Int32.int * Real32.real * Real32.real
          * Real32.real * Real32.real * Real32.real * Real32.real
          -> Int32.int;
    val nkx_contextual_item_label =
      _import "nkx_contextual_item_label"
        : MLton.Pointer.t * string * Int32.int -> Int32.int;
    val nkx_contextual_item_image_label =
      _import "nkx_contextual_item_image_label"
        : MLton.Pointer.t * Int32.int * string * Int32.int -> Int32.int;
    val nkx_contextual_end = _import "nkx_contextual_end" : MLton.Pointer.t -> unit;

    val r32 = AlFfi.to_real32
    fun bool_of x = Int32.toInt x <> 0

    (* MLton does not null-terminate string at the FFI boundary. An explicit null makes
     * any computed string a valid C string. *)
    fun cstr s = s ^ "\000"
  in
    fun begin { title, rect, flags } ctx =
      NkContext.use ctx
        (fn ptr =>
          bool_of
            ( nkx_window_begin
                ( ptr, cstr title, r32 (NkRect.x rect), r32 (NkRect.y rect)
                , r32 (NkRect.w rect), r32 (NkRect.h rect)
                , Int32.fromInt flags ) ))

    fun end_ ctx = NkContext.use ctx nkx_window_end

    fun is_closed name ctx =
      NkContext.use ctx
        (fn ptr => bool_of (nkx_window_is_closed (ptr, cstr name)))

    fun close name ctx =
      NkContext.use ctx (fn ptr => nkx_window_close (ptr, cstr name))

    fun group_begin { title, flags } ctx =
      NkContext.use ctx
        (fn ptr =>
          bool_of
            (nkx_widget_group_begin (ptr, cstr title, Int32.fromInt flags)))

    fun group_end ctx = NkContext.use ctx nkx_widget_group_end

    fun tree { kind, title, minimized, seed } ctx =
      NkContext.use ctx
        (fn ptr =>
          bool_of
            ( nkx_widget_tree
                ( ptr, Int32.fromInt kind, cstr title
                , Int32.fromInt (if minimized then 1 else 0)
                , Int32.fromInt seed ) ))

    fun tree_pop ctx = NkContext.use ctx nkx_widget_tree_pop

    fun menubar_begin ctx = NkContext.use ctx nkx_widget_menubar_begin
    fun menubar_end ctx = NkContext.use ctx nkx_widget_menubar_end

    fun menu_begin { title, align, width, height } ctx =
      NkContext.use ctx
        (fn ptr =>
          bool_of
            ( nkx_widget_menu_begin
                (ptr, cstr title, Int32.fromInt align, r32 width, r32 height) ))

    fun menu_item { title, align } ctx =
      NkContext.use ctx
        (fn ptr =>
          bool_of
            (nkx_widget_menu_item (ptr, cstr title, Int32.fromInt align)))

    fun menu_end ctx = NkContext.use ctx nkx_widget_menu_end

    fun menu_begin_image { title, align, image, width, height } ctx =
      NkContext.use ctx
        (fn ptr =>
          bool_of
            ( nkx_widget_menu_begin_image_label
                ( ptr, cstr title, Int32.fromInt align, Int32.fromInt image
                , r32 width, r32 height ) ))

    fun menu_item_image { image, title, align } ctx =
      NkContext.use ctx
        (fn ptr =>
          bool_of
            ( nkx_widget_menu_item_image_label
                (ptr, Int32.fromInt image, cstr title, Int32.fromInt align) ))

    fun popup_begin { kind, title, flags, rect } ctx =
      NkContext.use ctx
        (fn ptr =>
          bool_of
            ( nkx_popup_begin
                ( ptr, Int32.fromInt kind, cstr title, Int32.fromInt flags
                , r32 (NkRect.x rect), r32 (NkRect.y rect)
                , r32 (NkRect.w rect), r32 (NkRect.h rect) ) ))

    fun popup_close ctx = NkContext.use ctx nkx_popup_close
    fun popup_end ctx = NkContext.use ctx nkx_popup_end

    fun contextual_begin { flags, width, height, trigger } ctx =
      NkContext.use ctx
        (fn ptr =>
          bool_of
            ( nkx_contextual_begin
                ( ptr, Int32.fromInt flags, r32 width, r32 height
                , r32 (NkRect.x trigger), r32 (NkRect.y trigger)
                , r32 (NkRect.w trigger), r32 (NkRect.h trigger) ) ))

    fun contextual_item { title, align } ctx =
      NkContext.use ctx
        (fn ptr =>
          bool_of
            (nkx_contextual_item_label (ptr, cstr title, Int32.fromInt align)))

    fun contextual_item_image { image, title, align } ctx =
      NkContext.use ctx
        (fn ptr =>
          bool_of
            ( nkx_contextual_item_image_label
                (ptr, Int32.fromInt image, cstr title, Int32.fromInt align) ))

    fun contextual_end ctx = NkContext.use ctx nkx_contextual_end
  end
end
