(*! NK_EDIT.sig
 *  String editing (value-in/value-out).
 *)

signature NK_EDIT = sig
  (* Edit field. Returns NONE if the string has not changed,
   * otherwise SOME of the new string. flags — bitmask NkKeys.edit_*.
   * The default filter is used (any printable character). *)
  val edit_string :
    { flags : int, max_len : int } -> string -> NkContext.t -> string option

  (* Same with a choice of input filter: filter — NkKeys.filter_*
   * (default/ascii/float/decimal/hex/oct/binary). *)
  val edit_string_filtered :
    { flags : int, max_len : int, filter : int }
      -> string -> NkContext.t -> string option

  (* Moves focus to the last edit widget. *)
  val focus : int -> NkContext.t -> unit

  (* Removes focus from the active field. *)
  val unfocus : NkContext.t -> unit
end
