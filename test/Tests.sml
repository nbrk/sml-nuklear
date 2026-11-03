(*! Tests.sml — unit tests of pure modules.
 *
 * They cover NkVec2, NkRect, NkEvent, and NkKeys. The tests do not require a window.
 *)

structure Tests :> TESTS = struct
  val failures = ref 0

  fun check name condition =
    if condition
      then ()
      else
        ( failures := ! failures + 1
        ; print ("FAIL: " ^ name ^ "\n") )

  fun test_vec2 () =
    let
      val a = NkVec2.make { x = 1.0, y = 2.0 }
      val b = NkVec2.make { x = 3.0, y = 5.0 }
      val sum = NkVec2.add a b
      val diff = NkVec2.sub b a
      val scaled = NkVec2.scale 2.0 a
    in
      check "vec2.x" (Real.== (NkVec2.x a, 1.0));
      check "vec2.y" (Real.== (NkVec2.y a, 2.0));
      check "vec2.add.x" (Real.== (NkVec2.x sum, 4.0));
      check "vec2.add.y" (Real.== (NkVec2.y sum, 7.0));
      check "vec2.sub.x" (Real.== (NkVec2.x diff, 2.0));
      check "vec2.scale.y" (Real.== (NkVec2.y scaled, 4.0));
      check "vec2.equal" (NkVec2.equal (a, a))
    end

  fun test_rect () =
    let
      val r = NkRect.make { x = 10.0, y = 20.0, w = 100.0, h = 50.0 }
      val moved = NkRect.move { dx = 5.0, dy = ~5.0 } r
    in
      check "rect.right" (Real.== (NkRect.right r, 110.0));
      check "rect.bottom" (Real.== (NkRect.bottom r, 70.0));
      check "rect.contains" (NkRect.contains { x = 50.0, y = 40.0 } r);
      check "rect.not_contains"
        (not (NkRect.contains { x = 0.0, y = 0.0 } r));
      check "rect.move.x" (Real.== (NkRect.x moved, 15.0));
      check "rect.move.y" (Real.== (NkRect.y moved, 15.0))
    end

  fun test_event () =
    let
      val left = NkEvent.button_left
      val right = NkEvent.button_right
      val move = NkEvent.MOUSE_MOVE { x = 3, y = 4 }
    in
      check "event.left" (left = 0);
      check "event.right" (right = 2);
      check "event.move"
        (case move of
           NkEvent.MOUSE_MOVE { x, y } => x = 3 andalso y = 4
         | _ => false)
    end

  fun test_keys () =
    let
      val all_positive =
        List.all (fn k => k >= 0)
          [ NkKeys.key_none, NkKeys.key_shift, NkKeys.key_ctrl
          , NkKeys.text_left, NkKeys.text_centered, NkKeys.text_right
          , NkKeys.window_border, NkKeys.window_movable
          , NkKeys.edit_simple, NkKeys.edit_field ]
    in
      check "keys.non_negative" all_positive;
      check "keys.window_flag" (NkKeys.window_border = 1);
      check "keys.text_left" (NkKeys.text_left = 0x11);
      check "keys.window_no_input" (NkKeys.window_no_input = 1024);
      check "keys.edit_read_only" (NkKeys.edit_read_only = 1);
      check "keys.tree_tab" (NkKeys.tree_tab = 1);
      check "keys.chart_column" (NkKeys.chart_column = 1);
      check "keys.symbol_none" (NkKeys.symbol_none = 0);
      check "keys.symbol_circle_solid" (NkKeys.symbol_circle_solid = 3);
      check "keys.symbol_triangle_right" (NkKeys.symbol_triangle_right = 10);
      check "keys.symbol_hamburger" (NkKeys.symbol_hamburger = 21);
      check "keys.popup_static" (NkKeys.popup_static = 0);
      check "keys.popup_dynamic" (NkKeys.popup_dynamic = 1);
      check "keys.tooltip_bottom_right" (NkKeys.tooltip_bottom_right = 8);
      check "keys.button_repeater" (NkKeys.button_behavior_repeater = 1);
      check "keys.theme_count"
        (NkKeys.theme_dark <> NkKeys.theme_light
         andalso NkKeys.theme_light <> NkKeys.theme_amber)
    end

  (* One frame of a window without a platform: begin/end and input. *)
  fun frame ctx name =
    let
      val () = NkContext.begin_input ctx
      val () = NkContext.end_input ctx
      val rect = NkRect.make { x = 0.0, y = 0.0, w = 100.0, h = 100.0 }
      val _ =
        NkWindow.begin
          { title = name
          , rect = rect
          , flags = NkKeys.window_border + NkKeys.window_closable }
          ctx
    in
      NkWindow.end_ ctx
    end

  (* Smoke test of the kernel without a window: context, atlas, frame, close, destroy. *)
  fun test_context () =
    let
      val ctx = NkContext.create { font_path = NONE, font_height = 13.0 }
      val size = NkContext.atlas_size ctx
      val () = check "context.atlas.width" (#width size > 0)
      val () = check "context.atlas.height" (#height size > 0)
      val () = frame ctx "test"
      val () = check "context.not_closed" (not (NkWindow.is_closed "test" ctx))
      (* Programmatic closing of a window by name. *)
      val () = NkWindow.close "test" ctx
      val () = check "window.closed" (NkWindow.is_closed "test" ctx)
      val () = NkContext.destroy ctx
      val () = check "context.destroy" (NkContext.is_closed ctx)
      val () = NkContext.destroy ctx
    in
      ()
    end

  fun run_all () =
    let
      val () = failures := 0
      val () = test_vec2 ()
      val () = test_rect ()
      val () = test_event ()
      val () = test_keys ()
      val () = test_context ()
      val n = ! failures
    in
      print ("tests: " ^ Int.toString n ^ " failure(s)\n");
      n
    end
end
