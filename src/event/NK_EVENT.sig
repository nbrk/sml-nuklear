(*! NK_EVENT.sig
 *  Canonical input event independent of the platform.
 *
 *  The NK_PLATFORM implementation translates its events into this type. The Nuklear core
 *  translates NkEvent.t into nk_input_* calls.
 *)

signature NK_EVENT = sig
  (* A single type for all kinds of input. *)
  datatype t =
      MOUSE_MOVE of { x : int, y : int }
    | MOUSE_DOWN of { button : int, x : int, y : int }
    | MOUSE_UP of { button : int, x : int, y : int }
    | SCROLL of { dx : real, dy : real }
    | KEY_DOWN of int
    | KEY_UP of int
    | CHAR of int
    | RESIZE of { width : int, height : int }
    | CLOSE

  (* Mouse buttons in Nuklear's canonical numbering. *)
  val button_left : int
  val button_middle : int
  val button_right : int
end
