(*! NK_WINDOW.sig
 *  Windows, groups, tree, and menus of Nuklear.
 *
 *  A window is opened by a begin/end_ pair; while the window is open, widgets
 *  from NkLayout/NkWidget/NkValue/NkEdit are added to it. A group, tree branch, and menu
 *  are opened by a begin/end_ pair (or push/pop) and nest into the current window.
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

  (* Group with scrolling. Returns true if the content is visible; in this
   * case group_end is mandatory. *)
  val group_begin : { title : string, flags : int } -> NkContext.t -> bool
  val group_end : NkContext.t -> unit

  (* Collapsible tree branch. seed — unique branch identifier within
   * the frame. Returns true if the branch is expanded; in this case
   * tree_pop is mandatory. *)
  val tree :
    { kind : int, title : string, minimized : bool, seed : int }
      -> NkContext.t -> bool
  val tree_pop : NkContext.t -> unit

  (* Menu bar: a menubar_begin/menubar_end pair, inside — menu_begin/menu_end. *)
  val menubar_begin : NkContext.t -> unit
  val menubar_end : NkContext.t -> unit

  (* Dropdown menu. Returns true if the menu is open; in this case
   * menu_end is mandatory. *)
  val menu_begin :
    { title : string, align : int, width : real, height : real }
      -> NkContext.t -> bool
  val menu_item : { title : string, align : int } -> NkContext.t -> bool
  val menu_end : NkContext.t -> unit

  (* Menu with an image in the header. *)
  val menu_begin_image :
    { title : string, align : int, image : int, width : real, height : real }
      -> NkContext.t -> bool
  (* Menu item with an image. *)
  val menu_item_image :
    { image : int, title : string, align : int } -> NkContext.t -> bool

  (* Popup window (popup). type — NkKeys.popup_static/popup_dynamic;
   * when true, popup_end is mandatory. *)
  val popup_begin :
    { kind : int, title : string, flags : int, rect : NkRect.t }
      -> NkContext.t -> bool
  val popup_close : NkContext.t -> unit
  val popup_end : NkContext.t -> unit

  (* Context menu on right click in trigger. When true, mandatory
   * contextual_end. *)
  val contextual_begin :
    { flags : int, width : real, height : real, trigger : NkRect.t }
      -> NkContext.t -> bool
  val contextual_item : { title : string, align : int } -> NkContext.t -> bool
  val contextual_item_image :
    { image : int, title : string, align : int } -> NkContext.t -> bool
  val contextual_end : NkContext.t -> unit
end
