(*! NkKeys.sml — implementation of NK_KEYS. *)

structure NkKeys :> NK_KEYS = struct
  (* enum nk_keys (beginning). *)
  val key_none = 0
  val key_shift = 1
  val key_ctrl = 2
  val key_del = 3
  val key_enter = 4
  val key_tab = 5
  val key_backspace = 6
  val key_copy = 7
  val key_cut = 8
  val key_paste = 9
  val key_up = 10
  val key_down = 11
  val key_left = 12
  val key_right = 13
  val key_alt = 30

  (* NK_TEXT_* = NK_TEXT_ALIGN_MIDDLE(0x10) | direction. *)
  val text_left = 0x11
  val text_centered = 0x12
  val text_right = 0x14

  (* NK_WINDOW_* = 1 << n. *)
  val window_border = 1
  val window_movable = 2
  val window_scalable = 4
  val window_closable = 8
  val window_minimizable = 16
  val window_no_scrollbar = 32
  val window_title = 64
  val window_scroll_auto_hide = 128
  val window_background = 256
  val window_scale_left = 512
  val window_no_input = 1024

  (* NK_EDIT_*: basic modes. *)
  val edit_simple = 512
  val edit_field = 608
  val edit_box = 1640
  val edit_editor = 1128
  val edit_multiline = 1024
  val edit_selectable = 32
  val edit_clipboard = 64

  (* Individual NK_EDIT_* flags (enum nk_edit_flags, 1 << n). *)
  val edit_read_only = 1
  val edit_auto_select = 2
  val edit_sig_enter = 4
  val edit_allow_tab = 8
  val edit_no_cursor = 16
  val edit_no_horizontal_scroll = 256
  val edit_always_insert_mode = 512

  (* enum nk_layout_format (NK_DYNAMIC / NK_STATIC). *)
  val layout_dynamic = 0
  val layout_static = 1

  (* enum nk_tree_type. *)
  val tree_node = 0
  val tree_tab = 1

  (* enum nk_collapse_states. *)
  val minimized = 0
  val maximized = 1

  (* enum nk_chart_type. *)
  val chart_lines = 0
  val chart_column = 1

  (* enum nk_color_format. *)
  val color_rgb = 0
  val color_rgba = 1

  (* enum nk_symbol_type. *)
  val symbol_none = 0
  val symbol_x = 1
  val symbol_underscore = 2
  val symbol_circle_solid = 3
  val symbol_circle_outline = 4
  val symbol_rect_solid = 5
  val symbol_rect_outline = 6
  val symbol_triangle_up = 7
  val symbol_triangle_down = 8
  val symbol_triangle_left = 9
  val symbol_triangle_right = 10
  val symbol_plus = 11
  val symbol_minus = 12
  val symbol_triangle_up_outline = 13
  val symbol_triangle_down_outline = 14
  val symbol_triangle_left_outline = 15
  val symbol_triangle_right_outline = 16
  val symbol_chevron_up = 17
  val symbol_chevron_right = 18
  val symbol_chevron_down = 19
  val symbol_chevron_left = 20
  val symbol_hamburger = 21

  (* enum nk_popup_type. *)
  val popup_static = 0
  val popup_dynamic = 1

  (* enum nk_tooltip_pos. *)
  val tooltip_top_left = 0
  val tooltip_top_center = 1
  val tooltip_top_right = 2
  val tooltip_middle_left = 3
  val tooltip_middle_center = 4
  val tooltip_middle_right = 5
  val tooltip_bottom_left = 6
  val tooltip_bottom_center = 7
  val tooltip_bottom_right = 8

  (* enum nk_button_behavior. *)
  val button_behavior_default = 0
  val button_behavior_repeater = 1

  (* NkStyle themes. *)
  val theme_dark = 0
  val theme_light = 1
  val theme_amber = 2
end
