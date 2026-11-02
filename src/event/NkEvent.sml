(*! NkEvent.sml — implementation of NK_EVENT. *)

structure NkEvent :> NK_EVENT = struct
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

  val button_left = 0
  val button_middle = 1
  val button_right = 2
end
