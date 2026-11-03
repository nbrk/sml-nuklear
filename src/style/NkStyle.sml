(*! NkStyle.sml — implementing NK_STYLE. *)

structure NkStyle :> NK_STYLE = struct
  local
    val nkx_style_apply = _import "nkx_style_apply" : MLton.Pointer.t * Int32.int -> unit;
    val nkx_style_configure =
      _import "nkx_style_configure"
        : MLton.Pointer.t * Real32.real * Real32.real * Real32.real
          * Real32.real -> unit;
    val nkx_style_set_accent =
      _import "nkx_style_set_accent"
        : MLton.Pointer.t * Int32.int * Int32.int * Int32.int * Int32.int
          -> unit;

    val r32 = AlFfi.to_real32
  in
    fun apply_theme theme ctx =
      NkContext.use ctx
        (fn ptr => nkx_style_apply (ptr, Int32.fromInt theme))

    fun configure { rounding, padding_x, padding_y, spacing } ctx =
      NkContext.use ctx
        (fn ptr =>
          nkx_style_configure
            (ptr, r32 rounding, r32 padding_x, r32 padding_y, r32 spacing))

    fun set_accent { r, g, b = blue, a } ctx =
      NkContext.use ctx
        (fn ptr =>
          nkx_style_set_accent
            ( ptr, Int32.fromInt r, Int32.fromInt g, Int32.fromInt blue
            , Int32.fromInt a ))
  end
end
