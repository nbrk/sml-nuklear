(*! NK_RECT.sig
 *  Rectangle as a pure immutable value.
 *)

signature NK_RECT = sig
  (* Rectangle with top-left corner (x, y) and dimensions (w, h). *)
  type t

  val make : { x : real, y : real, w : real, h : real } -> t

  val x : t -> real
  val y : t -> real
  val w : t -> real
  val h : t -> real

  (* Right and bottom edges. *)
  val right : t -> real
  val bottom : t -> real

  (* Shifting the rectangle. *)
  val move : { dx : real, dy : real } -> t -> t

  (* Whether a point is inside. *)
  val contains : { x : real, y : real } -> t -> bool

  val equal : t * t -> bool
end
