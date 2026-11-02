(*! NkVec2.sml — implementing NK_VEC2. *)

structure NkVec2 :> NK_VEC2 = struct
  type t = { x : real, y : real }

  fun make { x, y } = { x = x, y = y }

  fun x (v : t) = #x v
  fun y (v : t) = #y v

  fun add (a : t) (b : t) = { x = #x a + #x b, y = #y a + #y b }

  fun sub (a : t) (b : t) = { x = #x a - #x b, y = #y a - #y b }

  fun scale k (v : t) = { x = k * #x v, y = k * #y v }

  fun equal (a : t, b : t) = Real.== (#x a, #x b) andalso Real.== (#y a, #y b)
end
