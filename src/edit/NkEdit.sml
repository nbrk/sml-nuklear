(*! NkEdit.sml — implementation of NK_EDIT. *)

structure NkEdit :> NK_EDIT = struct
  local
    val nkx_edit_string =
      _import "nkx_edit_string"
        : MLton.Pointer.t * string * Int32.int * Int32.int -> MLton.Pointer.t;
  in
    fun edit_string { flags, max_len } text ctx =
      NkContext.use ctx
        (fn ptr =>
          let
            val p = nkx_edit_string (ptr, text, Int32.fromInt max_len, Int32.fromInt flags)
          in
            if p = MLton.Pointer.null
              then NONE
              else
                let
                  val s = AlFfi.peek_string p
                  val () = AlFfi.free_string p
                in
                  if s = text then NONE else SOME s
                end
          end)
  end
end
