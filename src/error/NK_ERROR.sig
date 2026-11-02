(*! NK_ERROR.sig
 *  Nuklear- and platform-level errors.
 *
 *  Nuklear has no errno: failures are related to memory allocation, context
 *  initialization, and font baking. All of them raise a single NUKLEAR exception.
 *)

signature NK_ERROR = sig
  (* Nuklear or platform error; message — human-readable description. *)
  exception NUKLEAR of string

  (* Converts a null/non-null pointer into an exception. *)
  val check_ptr : MLton.Pointer.t -> MLton.Pointer.t

  (* Checks the success flag: true — normal, false — exception with message. *)
  val check : bool -> string -> unit
end
