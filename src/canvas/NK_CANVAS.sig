(*! NK_CANVAS.sig
 *  Manual drawing on the canvas of the current window.
 *
 *  Low-level Nuklear primitives (fill_circle/fill_arc/stroke_line/
 *  draw_image) for custom widgets like the pie menu. Call between
 *  NkWindow.begin and end_, after allocating space via layout.
 *)

signature NK_CANVAS = sig
  (* Filled circle in a rectangle. Color — components 0..255. *)
  val fill_circle :
    { rect : NkRect.t, color : { r : int, g : int, b : int, a : int } }
      -> NkContext.t -> unit

  (* Filled arc: center, radius, and angles a_min..a_max in radians. *)
  val fill_arc :
    { center : NkVec2.t
    , radius : real
    , a_min : real
    , a_max : real
    , color : { r : int, g : int, b : int, a : int }
    } -> NkContext.t -> unit

  (* Line from (x0,y0) to (x1,y1) of the given thickness. *)
  val stroke_line :
    { from : NkVec2.t
    , to_ : NkVec2.t
    , thickness : real
    , color : { r : int, g : int, b : int, a : int }
    } -> NkContext.t -> unit

  (* Image by texture identifier in the given rectangle. *)
  val draw_image :
    { image : int
    , rect : NkRect.t
    , color : { r : int, g : int, b : int, a : int }
    } -> NkContext.t -> unit
end
