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

    val r32 = AlFfi.to_real32
  in
    fun begin { title, rect, flags } ctx =
      NkContext.use ctx
        (fn ptr =>
          Int32.toInt
            ( nkx_window_begin
                ( ptr, title, r32 (NkRect.x rect), r32 (NkRect.y rect)
                , r32 (NkRect.w rect), r32 (NkRect.h rect)
                , Int32.fromInt flags ) )
          <> 0)

    fun end_ ctx = NkContext.use ctx nkx_window_end

    fun is_closed name ctx =
      NkContext.use ctx
        (fn ptr => Int32.toInt (nkx_window_is_closed (ptr, name)) <> 0)

    fun close name ctx =
      NkContext.use ctx (fn ptr => nkx_window_close (ptr, name))
  end
end
