(*! NK_VALUE.sig
 *  Widgets with a value: slider and edit field.
 *)

signature NK_VALUE = sig
  (* Slider for a real value. Returns NONE if unchanged,
   * otherwise SOME of the new value. *)
  val slider_real :
    { min : real, max : real, step : real } -> real -> NkContext.t -> real option
end
