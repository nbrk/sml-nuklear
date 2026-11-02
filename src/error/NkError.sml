(*! NkError.sml — implementation of NK_ERROR. *)

structure NkError :> NK_ERROR = struct
  exception NUKLEAR of string

  fun check_ptr p =
    if p = MLton.Pointer.null
      then raise NUKLEAR "Nuklear: null pointer"
      else p

  fun check ok message = if ok then () else raise NUKLEAR message
end
