(*! bench/main.sml — frame cost benchmark.
 *
 * Opens a window, draws a heavy UI (many widgets and commands), and
 * measures CPU time per frame: input, UI drawing, conversion, and
 * drawing call. flip is called separately and is not included in "render-only", so that
 * vsync does not distort the result.
 *
 * Run: make bench
 *)

val iterations = 400

fun heavy_ui ctx frame =
  let
    val rect = NkRect.make { x = 8.0, y = 8.0, w = 600.0, h = 700.0 }
    val visible =
      NkWindow.begin
        { title = "bench"
        , rect = rect
        , flags = NkKeys.window_border + NkKeys.window_title
        }
        ctx
    val () =
      if not visible
        then ()
        else
          let
            fun rows i =
              if i >= 60
                then ()
                else
                  ( NkLayout.row ctx 22.0 [ 0.25, 0.25, 0.25, 0.25 ]
                  ; NkWidget.label ("row " ^ Int.toString i) NkKeys.text_left ctx
                  ; ignore (NkWidget.checkbox "a" (i mod 2 = 0) ctx)
                  ; ignore (NkWidget.button "b" ctx)
                  ; NkWidget.label ("f=" ^ Int.toString frame) NkKeys.text_left ctx
                  ; rows (i + 1) )
            val () = rows 0
            val () = NkLayout.row_dynamic ctx 40.0 1
            val () = NkValue.plot
                       { kind = NkKeys.chart_lines
                       , values =
                           List.tabulate
                             (64, fn i => Real.fromInt ((i + frame) mod 17))
                       , offset = 0
                       } ctx
          in
            NkWindow.end_ ctx
          end
  in
    ()
  end

fun run () =
  let
    val backend =
      NkBackend.create
        { width = 620, height = 720, title = "sml-nuklear bench"
        , font_path = NONE, font_height = 14.0
        }
    val ctx = NkBackend.context backend
    val () = NkStyle.apply_theme NkKeys.theme_dark ctx
    val t0 = AlSystem.time ()

    fun loop i =
      if i >= iterations
        then ()
        else
          let
            val () = NkContext.begin_input ctx
            val () = NkBackend.pump_input backend
            val () = NkContext.end_input ctx
            val () = heavy_ui ctx i
            val () = NkBackend.clear { r = 18, g = 22, b = 30, a = 255 } backend
            val () = NkBackend.render backend
          in
            loop (i + 1)
          end

    (* Warm-up: the first frame is more expensive due to buffer growth. *)
    val () = loop 0
    val t1 = AlSystem.time ()
    val () = loop 0
    val t2 = AlSystem.time ()

    val () = NkBackend.flip backend
    val () = NkBackend.destroy backend
    val total = t2 - t1
    val per = total / Real.fromInt iterations * 1000.0
    val () = print ("bench: warmup " ^ Real.fmt (StringCvt.FIX (SOME 1)) ((t1 - t0) * 1000.0)
                    ^ " ms\n")
    val () = print ("bench: " ^ Int.toString iterations ^ " frames render-only in "
                    ^ Real.fmt (StringCvt.FIX (SOME 1)) (total * 1000.0) ^ " ms\n")
    val () = print ("bench: " ^ Real.fmt (StringCvt.FIX (SOME 2)) per
                    ^ " ms/frame, ~"
                    ^ Real.fmt (StringCvt.FIX (SOME 0)) (1000.0 / per)
                    ^ " fps CPU-only\n")
  in
    ()
  end

val () = run ()
