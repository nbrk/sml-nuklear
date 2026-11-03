(*! NkCanvas.sml — implementation of NK_CANVAS. *)

structure NkCanvas :> NK_CANVAS = struct
  local
    val nkx_canvas_fill_circle =
      _import "nkx_canvas_fill_circle"
        : MLton.Pointer.t * Real32.real * Real32.real * Real32.real
          * Real32.real * Int32.int * Int32.int * Int32.int * Int32.int -> unit;
    val nkx_canvas_fill_arc =
      _import "nkx_canvas_fill_arc"
        : MLton.Pointer.t * Real32.real * Real32.real * Real32.real
          * Real32.real * Real32.real * Int32.int * Int32.int * Int32.int
          * Int32.int -> unit;
    val nkx_canvas_stroke_line =
      _import "nkx_canvas_stroke_line"
        : MLton.Pointer.t * Real32.real * Real32.real * Real32.real
          * Real32.real * Real32.real * Int32.int * Int32.int * Int32.int
          * Int32.int -> unit;
    val nkx_canvas_draw_image =
      _import "nkx_canvas_draw_image"
        : MLton.Pointer.t * Int32.int * Real32.real * Real32.real
          * Real32.real * Real32.real * Int32.int * Int32.int * Int32.int
          * Int32.int -> unit;

    val r32 = AlFfi.to_real32
  in
    fun fill_circle { rect, color = { r, g, b, a } } ctx =
      NkContext.use ctx
        (fn ptr =>
          nkx_canvas_fill_circle
            ( ptr, r32 (NkRect.x rect), r32 (NkRect.y rect)
            , r32 (NkRect.w rect), r32 (NkRect.h rect)
            , Int32.fromInt r, Int32.fromInt g, Int32.fromInt b
            , Int32.fromInt a ))

    fun fill_arc { center, radius, a_min, a_max, color = { r, g, b, a } } ctx =
      NkContext.use ctx
        (fn ptr =>
          nkx_canvas_fill_arc
            ( ptr, r32 (NkVec2.x center), r32 (NkVec2.y center), r32 radius
            , r32 a_min, r32 a_max, Int32.fromInt r, Int32.fromInt g
            , Int32.fromInt b, Int32.fromInt a ))

    fun stroke_line { from, to_, thickness, color = { r, g, b, a } } ctx =
      NkContext.use ctx
        (fn ptr =>
          nkx_canvas_stroke_line
            ( ptr, r32 (NkVec2.x from), r32 (NkVec2.y from)
            , r32 (NkVec2.x to_), r32 (NkVec2.y to_), r32 thickness
            , Int32.fromInt r, Int32.fromInt g, Int32.fromInt b
            , Int32.fromInt a ))

    fun draw_image { image, rect, color = { r, g, b, a } } ctx =
      NkContext.use ctx
        (fn ptr =>
          nkx_canvas_draw_image
            ( ptr, Int32.fromInt image, r32 (NkRect.x rect)
            , r32 (NkRect.y rect), r32 (NkRect.w rect), r32 (NkRect.h rect)
            , Int32.fromInt r, Int32.fromInt g, Int32.fromInt b
            , Int32.fromInt a ))
  end
end
