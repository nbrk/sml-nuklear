(*! NK_VEC2.sig
 *  2D vector as a pure immutable value.
 *)

signature NK_VEC2 = sig
  (* Vector with coordinates x, y. *)
  type t

  (* Creation. *)
  val make : { x : real, y : real } -> t

  (* Observation. *)
  val x : t -> real
  val y : t -> real

  (* Component-wise arithmetic. *)
  val add : t -> t -> t
  val sub : t -> t -> t
  val scale : real -> t -> t

  (* Comparison. *)
  val equal : t * t -> bool
end
