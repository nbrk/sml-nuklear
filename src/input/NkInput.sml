(*! NkInput.sml — implementation of NK_INPUT. *)

structure NkInput :> NK_INPUT = struct
  local
    val nkx_input_mouse_pos =
      _import "nkx_input_mouse_pos"
        : MLton.Pointer.t * Real32Array.array -> unit;
    val nkx_input_mouse_down =
      _import "nkx_input_mouse_down" : MLton.Pointer.t * Int32.int -> Int32.int;
    val nkx_input_mouse_hovering_rect =
      _import "nkx_input_mouse_hovering_rect"
        : MLton.Pointer.t * Real32.real * Real32.real * Real32.real
          * Real32.real -> Int32.int;

    val r32 = AlFfi.to_real32
  in
    fun mouse_pos ctx =
      let
        val out = Real32Array.array (2, 0.0)
        val () = NkContext.use ctx (fn ptr => nkx_input_mouse_pos (ptr, out))
      in
        NkVec2.make
          { x = AlFfi.from_real32 (Real32Array.sub (out, 0))
          , y = AlFfi.from_real32 (Real32Array.sub (out, 1))
          }
      end

    fun mouse_down button ctx =
      NkContext.use ctx
        (fn ptr =>
          Int32.toInt (nkx_input_mouse_down (ptr, Int32.fromInt button)) <> 0)

    fun mouse_hovering_rect rect ctx =
      NkContext.use ctx
        (fn ptr =>
          Int32.toInt
            ( nkx_input_mouse_hovering_rect
                ( ptr, r32 (NkRect.x rect), r32 (NkRect.y rect)
                , r32 (NkRect.w rect), r32 (NkRect.h rect) ) )
          <> 0)
  end
end
