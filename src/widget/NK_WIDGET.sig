(*! NK_WIDGET.sig
 *  Base Nuklear widgets.
 *
 *  Widgets without user state have ordinary signatures.
 *  Stateful widgets return the new value (value-in/value-out),
 *  so that the application stores state functionally.
 *)

signature NK_WIDGET = sig
  (* Text. align — one of NkKeys.text_*. *)
  val label : string -> int -> NkContext.t -> unit

  (* Text with line wrapping. *)
  val label_wrap : string -> NkContext.t -> unit

  (* Colored text. r,g,b,a — 0..255. *)
  val label_colored :
    string -> int -> { r : int, g : int, b : int, a : int } -> NkContext.t -> unit

  (* Button; true — pressed. *)
  val button : string -> NkContext.t -> bool

  (* Color swatch button; true — pressed. *)
  val button_color : { r : int, g : int, b : int, a : int } -> NkContext.t -> bool

  (* Checkbox; returns the new value. *)
  val checkbox : string -> bool -> NkContext.t -> bool

  (* Radio button (radio); true — selected. *)
  val option : string -> bool -> NkContext.t -> bool

  (* Selectable row (tab/list item). Returns the new state. *)
  val selectable : string -> int -> bool -> NkContext.t -> bool

  (* Progress indicator; returns the updated value 0..max. *)
  val progress : int -> int -> NkContext.t -> int

  (* Static image by texture identifier. *)
  val image : int -> NkContext.t -> unit

  (* Image button; true — pressed. *)
  val button_image : int -> NkContext.t -> bool

  (* Image button with a label. *)
  val button_image_label :
    { image : int, text : string, align : int } -> NkContext.t -> bool

  (* Symbol button (NkKeys.symbol_xxx constants); true — pressed. *)
  val button_symbol : int -> NkContext.t -> bool

  (* Symbol button with a label. *)
  val button_symbol_label :
    { symbol : int, text : string, align : int } -> NkContext.t -> bool

  (* Selectable row with an image; returns the new state. *)
  val selectable_image :
    { image : int, text : string, align : int, value : bool }
      -> NkContext.t -> bool

  (* Horizontal separator line. *)
  val rule_horizontal :
    { r : int, g : int, b : int, a : int, rounding : bool }
      -> NkContext.t -> unit

  (* Tooltip under the cursor. *)
  val tooltip : string -> NkContext.t -> unit

  (* Tooltip with an offset. position — NkKeys.tooltip_*. *)
  val tooltip_offset :
    { text : string, position : int, offset : NkVec2.t } -> NkContext.t -> unit

  (* Bounds of the last widget (for manual hover checking). *)
  val widget_bounds : NkContext.t -> NkRect.t
end
