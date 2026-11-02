(*! test/main.sml — test entry point. *)

val () =
  let
    val failures = Tests.run_all ()
    val () = if failures = 0 then () else OS.Process.exit OS.Process.failure
  in
    ()
  end
