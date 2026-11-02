(*! NK_WINDOW.sig
 *  Nuklear windows.
 *
 *  A window is opened by a begin/end_ pair; while the window is open, widgets
 *  widgets from NkLayout/NkWidget/NkValue/NkEdit.
 *)

signature NK_WINDOW = sig
  (* Opens a window. Returns false if the window is collapsed and there is nothing to draw;
   * in this case end_ must still be called. *)
  val begin :
    { title : string, rect : NkRect.t, flags : int } -> NkContext.t -> bool

  (* Closes the current window. *)
  val end_ : NkContext.t -> unit

  (* Whether the window with the given name is closed. *)
  val is_closed : string -> NkContext.t -> bool

  (* Programmatic closing of a window by name. *)
  val close : string -> NkContext.t -> unit
end
