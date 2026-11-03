(*! NK_STYLE.sig
 *  Nuklear styling: color theme and geometry.
 *
 *  A theme is expressed by rebuilding the NK_COLOR_* table (a theme is a color). Themes
 *  are set by the constants NkKeys.theme_dark / theme_light / theme_amber;
 *  customizable geometry (rounding, padding) is applied separately and
 *  survives theme changes.
 *)

signature NK_STYLE = sig
  (* Applies a built-in theme (NkKeys.theme_dark/theme_light/theme_amber). *)
  val apply_theme : int -> NkContext.t -> unit

  (* Sets rounding and padding. Call after apply_theme, otherwise the theme
   * table will reset part of the geometry to default values. *)
  val configure :
    { rounding : real, padding_x : real, padding_y : real, spacing : real }
      -> NkContext.t -> unit

  (* Recolors active elements (cursors of toggles and sliders,
   * selection, chart line) to color 0..255. Apply after apply_theme. *)
  val set_accent :
    { r : int, g : int, b : int, a : int } -> NkContext.t -> unit
end
