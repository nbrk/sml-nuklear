(*! NkEdit.sml — implementation of NK_EDIT. *)

structure NkEdit :> NK_EDIT = struct
  local
    val nkx_edit_string =
      _import "nkx_edit_string"
        : MLton.Pointer.t * string * Int32.int * Int32.int * Int32.int
          -> MLton.Pointer.t;
    val nkx_edit_focus =
      _import "nkx_edit_focus" : MLton.Pointer.t * Int32.int -> unit;
    val nkx_edit_unfocus = _import "nkx_edit_unfocus" : MLton.Pointer.t -> unit;

    (* MLton does not null-terminate strings at the FFI boundary. *)
    fun cstr s = s ^ "\000"

    fun run { flags, max_len, filter } text ctx =
      NkContext.use ctx
        (fn ptr =>
          let
            val p =
              nkx_edit_string
                ( ptr, cstr text, Int32.fromInt max_len, Int32.fromInt flags
                , Int32.fromInt filter )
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
  in
    fun edit_string { flags, max_len } text ctx =
      run { flags = flags, max_len = max_len, filter = NkKeys.filter_default }
        text ctx

    fun edit_string_filtered { flags, max_len, filter } text ctx =
      run { flags = flags, max_len = max_len, filter = filter } text ctx

    fun focus flags ctx =
      NkContext.use ctx
        (fn ptr => nkx_edit_focus (ptr, Int32.fromInt flags))

    fun unfocus ctx = NkContext.use ctx nkx_edit_unfocus
  end
end
