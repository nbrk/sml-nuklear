(*! NkRect.sml — implementing NK_RECT. *)

structure NkRect :> NK_RECT = struct
  type t = { x : real, y : real, w : real, h : real }

  fun make { x, y, w, h } = { x = x, y = y, w = w, h = h }

  fun x (r : t) = #x r
  fun y (r : t) = #y r
  fun w (r : t) = #w r
  fun h (r : t) = #h r

  fun right (r : t) = #x r + #w r
  fun bottom (r : t) = #y r + #h r

  fun move { dx, dy } (r : t) =
    { x = #x r + dx, y = #y r + dy, w = #w r, h = #h r }

  fun contains { x, y } (r : t) =
    x >= #x r andalso x < right r andalso y >= #y r andalso y < bottom r

  fun equal (a : t, b : t) =
    Real.== (#x a, #x b) andalso Real.== (#y a, #y b)
    andalso Real.== (#w a, #w b) andalso Real.== (#h a, #h b)
end
