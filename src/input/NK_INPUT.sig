(*! NK_INPUT.sig
 *  Input state queries from the context (for custom widgets).
 *
 *  Unlike NkEvent (the event stream from the platform), here it is the current
 *  state accumulated by Nuklear. Call between begin_input and end_input
 *  or in the drawing phase.
 *)

signature NK_INPUT = sig
  (* Current cursor position. *)
  val mouse_pos : NkContext.t -> NkVec2.t

  (* Whether a mouse button is held (constants NkEvent.button_left, etc.). *)
  val mouse_down : int -> NkContext.t -> bool

  (* Whether the cursor is inside the rectangle. *)
  val mouse_hovering_rect : NkRect.t -> NkContext.t -> bool
end
