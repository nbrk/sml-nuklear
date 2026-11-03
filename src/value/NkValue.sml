(*! NkValue.sml — implementing NK_VALUE. *)

structure NkValue :> NK_VALUE = struct
  local
    val nkx_value_slider_real =
      _import "nkx_value_slider_real"
        : MLton.Pointer.t * Real32.real * Real32.real * Real32.real
          * Real32.real -> Real32.real;
    val nkx_value_slider_int =
      _import "nkx_value_slider_int"
        : MLton.Pointer.t * Int32.int * Int32.int * Int32.int * Int32.int
          -> Int32.int;
    val nkx_value_property_int =
      _import "nkx_value_property_int"
        : MLton.Pointer.t * string * Int32.int * Int32.int * Int32.int
          * Int32.int -> Int32.int;
    val nkx_value_property_real =
      _import "nkx_value_property_real"
        : MLton.Pointer.t * string * Real32.real * Real32.real * Real32.real
          * Real32.real -> Real32.real;
    val nkx_value_color_picker =
      _import "nkx_value_color_picker"
        : MLton.Pointer.t * Real32Array.array * Int32.int * Real32Array.array
          -> unit;
    val nkx_value_plot =
      _import "nkx_value_plot"
        : MLton.Pointer.t * Int32.int * Real32Array.array * Int32.int
          * Int32.int -> unit;

    val nkx_value_chart_begin =
      _import "nkx_value_chart_begin"
        : MLton.Pointer.t * Int32.int * Int32.int * Real32.real * Real32.real
          -> Int32.int;
    val nkx_value_chart_add_slot =
      _import "nkx_value_chart_add_slot"
        : MLton.Pointer.t * Int32.int * Int32.int * Real32.real * Real32.real
          -> unit;
    val nkx_value_chart_push_slot =
      _import "nkx_value_chart_push_slot"
        : MLton.Pointer.t * Real32.real * Int32.int -> Int32.int;
    val nkx_value_chart_end =
      _import "nkx_value_chart_end" : MLton.Pointer.t -> unit;

    val nkx_widget_combo_begin =
      _import "nkx_widget_combo_begin"
        : MLton.Pointer.t * string * Real32.real * Real32.real -> Int32.int;
    val nkx_widget_combo_item =
      _import "nkx_widget_combo_item"
        : MLton.Pointer.t * string -> Int32.int;
    val nkx_widget_combo_end =
      _import "nkx_widget_combo_end" : MLton.Pointer.t -> unit;

    val r32 = AlFfi.to_real32
    val from32 = AlFfi.from_real32

    (* MLton does not null-terminate strings at the FFI boundary. *)
    fun cstr s = s ^ "\000"
  in
    fun slider_real { min, max, step } value ctx =
      let
        val result =
          NkContext.use ctx
            (fn ptr =>
              nkx_value_slider_real
                (ptr, r32 min, r32 max, r32 step, r32 value))
        val next = from32 result
      in
        if Real.== (next, value) then NONE else SOME next
      end

    fun property_int { name, min, max, step } value ctx =
      let
        val result =
          NkContext.use ctx
            (fn ptr =>
              nkx_value_property_int
                ( ptr, cstr name, Int32.fromInt min, Int32.fromInt value
                , Int32.fromInt max, Int32.fromInt step ))
        val next = Int32.toInt result
      in
        if next = value then NONE else SOME next
      end

    fun slider_int { min, max, step } value ctx =
      let
        val result =
          NkContext.use ctx
            (fn ptr =>
              nkx_value_slider_int
                ( ptr, Int32.fromInt min, Int32.fromInt max
                , Int32.fromInt step, Int32.fromInt value ))
        val next = Int32.toInt result
      in
        if next = value then NONE else SOME next
      end

    fun property_real { name, min, max, step } value ctx =
      let
        val result =
          NkContext.use ctx
            (fn ptr =>
              nkx_value_property_real
                (ptr, cstr name, r32 min, r32 value, r32 max, r32 step))
        val next = from32 result
      in
        if Real.== (next, value) then NONE else SOME next
      end

    fun color_picker { alpha } color ctx =
      let
        val { r = cr, g = cg, b = cb, a = ca } = color
        val input = Real32Array.fromList [ r32 cr, r32 cg, r32 cb, r32 ca ]
        val output = Real32Array.array (4, 0.0)
        val () =
          NkContext.use ctx
            (fn ptr =>
              nkx_value_color_picker
                (ptr, input, Int32.fromInt (if alpha then 1 else 0), output))
        val ur = from32 (Real32Array.sub (output, 0))
        val ug = from32 (Real32Array.sub (output, 1))
        val ub = from32 (Real32Array.sub (output, 2))
        val ua = from32 (Real32Array.sub (output, 3))
        val result = { r = ur, g = ug, b = ub, a = ua }
        val changed =
          not (Real.== (ur, cr)) orelse not (Real.== (ug, cg))
          orelse not (Real.== (ub, cb)) orelse not (Real.== (ua, ca))
      in
        if changed then SOME result else NONE
      end

    fun chart
          { min = lo, max = hi
          , channels = chans : { kind : int, values : real list } list
          } ctx =
      case chans of
        [] => 0
      | first :: rest =>
          let
            val count = List.length (#values first)
            val opened =
              count > 0
              andalso
              NkContext.use ctx
                (fn ptr =>
                  Int32.toInt
                    (nkx_value_chart_begin
                       ( ptr, Int32.fromInt (#kind first), Int32.fromInt count
                       , r32 lo, r32 hi ))
                  <> 0)
            val () =
              if not opened
                then ()
                else
                  List.app
                    (fn ch =>
                       NkContext.use ctx
                         (fn ptr =>
                           nkx_value_chart_add_slot
                             ( ptr, Int32.fromInt (#kind ch)
                             , Int32.fromInt count, r32 lo, r32 hi )))
                    rest

            (* Feeds the channel's points and ORs this channel's event flags. *)
            fun push_slot slot values acc0 =
              List.foldl
                (fn (v, acc) =>
                   let
                     val f =
                       Int32.toInt
                         (NkContext.use ctx
                            (fn ptr =>
                              nkx_value_chart_push_slot
                                (ptr, r32 v, Int32.fromInt slot)))
                   in
                     Word32.toInt
                       (Word32.orb (Word32.fromInt acc, Word32.fromInt f))
                   end)
                acc0 values

            fun loop i acc args =
              case args of
                [] => acc
                | ch :: tl =>
                    loop (i + 1) (push_slot i (#values ch) acc) tl

            val flags =
              if not opened
                then 0
                else
                  let
                    val bits = loop 0 0 chans
                  in
                    ( NkContext.use ctx nkx_value_chart_end
                    ; bits )
                  end
          in
            flags
          end

    and plot { kind, values, offset } ctx =
      let
        val arr = Real32Array.fromList (List.map r32 values)
        val count = Real32Array.length arr
      in
        if count = 0
          then ()
          else
            NkContext.use ctx
              (fn ptr =>
                nkx_value_plot
                  (ptr, Int32.fromInt kind, arr, Int32.fromInt count
                  , Int32.fromInt offset))
      end

    fun nth_or default (xs, i) =
      if i < 0
        then default
        else
          (case List.drop (xs, i) of
             x :: _ => x
           | [] => default)

    fun combo { options } selected ctx =
      let
        val current = nth_or "" (options, selected)
        val opened =
          NkContext.use ctx
            (fn ptr =>
              Int32.toInt
                (nkx_widget_combo_begin
                   (ptr, cstr current, r32 160.0, r32 200.0))
              <> 0)
        val picked =
          if not opened
            then NONE
            else
              let
                fun loop i acc =
                  if i >= List.length options
                    then acc
                    else
                      let
                        val clicked =
                          NkContext.use ctx
                            (fn ptr =>
                              Int32.toInt
                                (nkx_widget_combo_item
                                   (ptr, cstr (nth_or "" (options, i))))
                              <> 0)
                      in
                        loop (i + 1) (if clicked then SOME i else acc)
                      end
                val result = loop 0 NONE
              in
                ( NkContext.use ctx nkx_widget_combo_end
                ; result )
              end
      in
        case picked of
          SOME i => if i = selected then NONE else SOME i
        | NONE => NONE
      end
  end
end
