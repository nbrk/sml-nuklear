(*! NK_EDIT.sig
 *  String editing (value-in/value-out).
 *)

signature NK_EDIT = sig
  (* Edit field. Returns NONE if the string has not changed,
   * otherwise SOME of a new string. flags — bitmask of NkKeys.edit_*. *)
  val edit_string :
    { flags : int, max_len : int } -> string -> NkContext.t -> string option
end
