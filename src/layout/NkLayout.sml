(*! NkLayout.sml — implementation of NK_LAYOUT. *)

structure NkLayout :> NK_LAYOUT = struct
  local
    val nkx_layout_row_static =
      _import "nkx_layout_row_static"
        : MLton.Pointer.t * Real32.real * Int32.int * Int32.int -> unit;
    val nkx_layout_row_dynamic =
      _import "nkx_layout_row_dynamic"
        : MLton.Pointer.t * Real32.real * Int32.int -> unit;
    val nkx_layout_row_begin =
      _import "nkx_layout_row_begin"
        : MLton.Pointer.t * Int32.int * Real32.real * Int32.int -> unit;
    val nkx_layout_row_push =
      _import "nkx_layout_row_push" : MLton.Pointer.t * Real32.real -> unit;
    val nkx_layout_row =
      _import "nkx_layout_row"
        : MLton.Pointer.t * Int32.int * Real32.real * Int32.int
          * Real32Array.array -> unit;
    val nkx_layout_row_end =
      _import "nkx_layout_row_end" : MLton.Pointer.t -> unit;
    val nkx_layout_spacing =
      _import "nkx_layout_spacing" : MLton.Pointer.t * Int32.int -> unit;
    val nkx_layout_space_begin =
      _import "nkx_layout_space_begin"
        : MLton.Pointer.t * Int32.int * Real32.real * Int32.int -> unit;
    val nkx_layout_space_push =
      _import "nkx_layout_space_push"
        : MLton.Pointer.t * Real32.real * Real32.real * Real32.real
          * Real32.real -> unit;
    val nkx_layout_space_end =
      _import "nkx_layout_space_end" : MLton.Pointer.t -> unit;

    val r32 = AlFfi.to_real32
  in
    fun row_static ctx height item_width cols =
      NkContext.use ctx
        (fn ptr =>
          nkx_layout_row_static
            (ptr, r32 height, Int32.fromInt item_width, Int32.fromInt cols))

    fun row_dynamic ctx height cols =
      NkContext.use ctx
        (fn ptr => nkx_layout_row_dynamic (ptr, r32 height, Int32.fromInt cols))

    fun row ctx height ratios =
      let
        val arr = Real32Array.fromList (List.map r32 ratios)
        val n = Real32Array.length arr
      in
        if n = 0
          then ()
          else
            NkContext.use ctx
              (fn ptr =>
                nkx_layout_row
                  ( ptr, Int32.fromInt NkKeys.layout_dynamic, r32 height
                  , Int32.fromInt n, arr ))
      end

    fun row_begin ctx fmt row_height cols =
      NkContext.use ctx
        (fn ptr =>
          nkx_layout_row_begin
            (ptr, Int32.fromInt fmt, r32 row_height, Int32.fromInt cols))

    fun row_push ctx value =
      NkContext.use ctx (fn ptr => nkx_layout_row_push (ptr, r32 value))

    fun row_end ctx = NkContext.use ctx nkx_layout_row_end

    fun spacing ctx cols =
      NkContext.use ctx (fn ptr => nkx_layout_spacing (ptr, Int32.fromInt cols))

    fun space_begin ctx fmt height count =
      NkContext.use ctx
        (fn ptr =>
          nkx_layout_space_begin
            (ptr, Int32.fromInt fmt, r32 height, Int32.fromInt count))

    fun space_push ctx rect =
      NkContext.use ctx
        (fn ptr =>
          nkx_layout_space_push
            ( ptr, r32 (NkRect.x rect), r32 (NkRect.y rect)
            , r32 (NkRect.w rect), r32 (NkRect.h rect) ))

    fun space_end ctx = NkContext.use ctx nkx_layout_space_end
  end
end
