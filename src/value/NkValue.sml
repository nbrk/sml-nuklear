(*! NkValue.sml — implementing NK_VALUE. *)

structure NkValue :> NK_VALUE = struct
  local
    val nkx_value_slider_real =
      _import "nkx_value_slider_real"
        : MLton.Pointer.t * Real32.real * Real32.real * Real32.real
          * Real32.real -> Real32.real;

    val r32 = AlFfi.to_real32
    val from32 = AlFfi.from_real32
  in
    fun slider_real { min, max, step } value ctx =
      let
        val result =
          NkContext.use ctx
            (fn ptr =>
              nkx_value_slider_real
                (ptr, r32 min, r32 max, r32 step, r32 value))
        val next = from32 result
      in
        if Real.== (next, value) then NONE else SOME next
      end
  end
end
