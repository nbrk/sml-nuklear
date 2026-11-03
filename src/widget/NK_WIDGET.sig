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
end
