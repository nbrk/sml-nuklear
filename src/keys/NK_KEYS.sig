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
  val key_alt : int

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
  val window_scroll_auto_hide : int
  val window_background : int
  val window_scale_left : int
  val window_no_input : int

  (* Editing modes of enum nk_edit_types and flags of nk_edit_flags. *)
  val edit_simple : int
  val edit_field : int
  val edit_box : int
  val edit_editor : int
  val edit_multiline : int
  val edit_selectable : int
  val edit_clipboard : int
  val edit_read_only : int
  val edit_auto_select : int
  val edit_sig_enter : int
  val edit_allow_tab : int
  val edit_no_cursor : int
  val edit_no_horizontal_scroll : int
  val edit_always_insert_mode : int

  (* Layout format of enum nk_layout_format. *)
  val layout_dynamic : int
  val layout_static : int

  (* Tree type of enum nk_tree_type. *)
  val tree_node : int
  val tree_tab : int

  (* Collapse state of enum nk_collapse_states. *)
  val minimized : int
  val maximized : int

  (* Chart type of enum nk_chart_type. *)
  val chart_lines : int
  val chart_column : int

  (* Color picker format of enum nk_color_format. *)
  val color_rgb : int
  val color_rgba : int

  (* Symbols of enum nk_symbol_type (for symbol buttons). *)
  val symbol_none : int
  val symbol_x : int
  val symbol_underscore : int
  val symbol_circle_solid : int
  val symbol_circle_outline : int
  val symbol_rect_solid : int
  val symbol_rect_outline : int
  val symbol_triangle_up : int
  val symbol_triangle_down : int
  val symbol_triangle_left : int
  val symbol_triangle_right : int
  val symbol_plus : int
  val symbol_minus : int
  val symbol_triangle_up_outline : int
  val symbol_triangle_down_outline : int
  val symbol_triangle_left_outline : int
  val symbol_triangle_right_outline : int
  val symbol_chevron_up : int
  val symbol_chevron_right : int
  val symbol_chevron_down : int
  val symbol_chevron_left : int
  val symbol_hamburger : int

  (* Popup type of enum nk_popup_type. *)
  val popup_static : int
  val popup_dynamic : int

  (* Tooltip position of enum nk_tooltip_pos. *)
  val tooltip_top_left : int
  val tooltip_top_center : int
  val tooltip_top_right : int
  val tooltip_middle_left : int
  val tooltip_middle_center : int
  val tooltip_middle_right : int
  val tooltip_bottom_left : int
  val tooltip_bottom_center : int
  val tooltip_bottom_right : int

  (* Button behavior of enum nk_button_behavior. *)
  val button_behavior_default : int
  val button_behavior_repeater : int

  (* NkStyle themes. *)
  val theme_dark : int
  val theme_light : int
  val theme_amber : int
end
