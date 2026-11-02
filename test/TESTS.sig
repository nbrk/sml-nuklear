(*! TESTS.sig — contract of the test suite. *)

signature TESTS = sig
  (* Runs all tests; returns the number of failures. *)
  val run_all : unit -> int
end
