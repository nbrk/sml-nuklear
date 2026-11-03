(*! NK_VALUE.sig
 *  Value widgets: slider, property, combo, color picker, chart.
 *
 *  All stateful widgets work value-in/value-out: they return SOME
 *  of the new value on change and NONE if the value has not changed.
 *)

signature NK_VALUE = sig
  (* Multi-channel chart: the first channel is slot 0, the rest — add_slot.
   * channels — series; kind — NkKeys.chart_lines / chart_column. min/max —
   * shared range. Returns the bit mask NkKeys.chart_hovering and
   * NkKeys.chart_clicked. *)
  val chart :
    { min : real
    , max : real
    , channels : { kind : int, values : real list } list
    } -> NkContext.t -> int

  (* Real value slider. *)
  val slider_real :
    { min : real, max : real, step : real } -> real -> NkContext.t -> real option

  (* Integer value slider. *)
  val slider_int :
    { min : int, max : int, step : int } -> int -> NkContext.t -> int option

  (* Integer property with increment buttons. *)
  val property_int :
    { name : string, min : int, max : int, step : int }
      -> int -> NkContext.t -> int option

  (* Real number property. *)
  val property_real :
    { name : string, min : real, max : real, step : real }
      -> real -> NkContext.t -> real option

  (* Color picker. Input and result are RGBA components in 0..1; alpha
   * determines whether to show the opacity slider. *)
  val color_picker :
    { alpha : bool }
      -> { r : real, g : real, b : real, a : real }
      -> NkContext.t
      -> { r : real, g : real, b : real, a : real } option

  (* Chart. kind — NkKeys.chart_*. values — points, offset — shift. *)
  val plot : { kind : int, values : real list, offset : int } -> NkContext.t -> unit

  (* Dropdown list. Returns SOME of the new index on selection. *)
  val combo : { options : string list } -> int -> NkContext.t -> int option
end
