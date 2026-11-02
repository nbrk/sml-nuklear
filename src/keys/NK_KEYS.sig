(*! NK_KEYS.sig
 *  Nuklear constants: key codes, window flags, editing modes
 *  and text alignment.
 *
 *  Numeric values match vendored nuklear.h and are checked by
 *  _Static_assert in nkx_enum_assert.c.
 *)

signature NK_KEYS = sig
  (* Key codes of enum nk_keys. *)
  val key_none : int
  val key_shift : int
  val key_ctrl : int
  val key_del : int
  val key_enter : int
  val key_tab : int
  val key_backspace : int
  val key_copy : int
  val key_cut : int
  val key_paste : int
  val key_up : int
  val key_down : int
  val key_left : int
  val key_right : int

  (* Text alignment of enum nk_text_alignment. *)
  val text_left : int
  val text_centered : int
  val text_right : int

  (* Window flags of enum nk_panel_flags. *)
  val window_border : int
  val window_movable : int
  val window_scalable : int
  val window_closable : int
  val window_minimizable : int
  val window_no_scrollbar : int
  val window_title : int

  (* Editing modes of enum nk_edit_types and flags of nk_edit_flags. *)
  val edit_simple : int
  val edit_field : int
  val edit_box : int
  val edit_editor : int
  val edit_multiline : int
  val edit_selectable : int
  val edit_clipboard : int
end
