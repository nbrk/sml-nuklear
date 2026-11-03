(*! NK_LAYOUT.sig
 *  Widget layout inside a window.
 *)

signature NK_LAYOUT = sig
  (* Fixed-height row: item_width per element, cols elements. *)
  val row_static : NkContext.t -> real -> int -> int -> unit

  (* Row with even width division: height, cols. *)
  val row_dynamic : NkContext.t -> real -> int -> unit

  (* Row with specified width proportions (fractions of the sum). *)
  val row : NkContext.t -> real -> real list -> unit

  (* Flexible row: begin/push/end. *)
  val row_begin : NkContext.t -> int -> real -> int -> unit
  val row_push : NkContext.t -> real -> unit
  val row_end : NkContext.t -> unit

  (* Empty space the width of cols elements. *)
  val spacing : NkContext.t -> int -> unit

  (* Free layout: each position is specified by a rectangle.
   * begin/push/end; when fmt = NkKeys.layout_dynamic, coordinates are fractions. *)
  val space_begin : NkContext.t -> int -> real -> int -> unit
  val space_push : NkContext.t -> NkRect.t -> unit
  val space_end : NkContext.t -> unit
end
