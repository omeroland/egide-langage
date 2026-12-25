(* spec: TOOL-040 — exit codes of the egide command line: 0 success, 1 user error, 2 usage error,
   70 internal compiler error (T-0019). Driver tests: the terms are small fakes, not the CLI. *)

open Cmdliner
module Cmdline = Egide_driver.Cmdline

let contains s sub =
  try
    ignore (Str.search_forward (Str.regexp_string sub) s 0);
    true
  with Not_found -> false

let fake_cmd term = Cmd.v (Cmd.info "fake") term

let%test "exit code of a term is the code it returns" =
  let cmd = fake_cmd Term.(const (fun () -> 7) $ const ()) in
  let r = Cmdline.eval ~argv:[| "fake" |] cmd in
  r.code = 7 && r.stderr = ""

let%test "an exception raised while evaluating a term is an internal error: 70" =
  let cmd = fake_cmd Term.(const (fun () -> failwith "boom") $ const ()) in
  let r = Cmdline.eval ~argv:[| "fake" |] cmd in
  r.code = 70 && contains r.stderr "internal compiler error" && contains r.stderr "boom"

let%test "a missing required argument is a usage error: 2" =
  let pos = Arg.(required & pos 0 (some string) None & info []) in
  let cmd = fake_cmd Term.(const (fun _ -> 0) $ pos) in
  let r = Cmdline.eval ~argv:[| "fake" |] cmd in
  r.code = 2 && r.stderr <> ""

let%test "an unknown option is a usage error: 2" =
  let cmd = fake_cmd Term.(const (fun () -> 0) $ const ()) in
  let r = Cmdline.eval ~argv:[| "fake"; "--no-such-option" |] cmd in
  r.code = 2 && contains r.stderr "no-such-option"

let%test "--help and --version are successes whose text is returned, not printed" =
  let cmd = Cmd.v (Cmd.info "fake" ~version:"v9") Term.(const (fun () -> 1) $ const ()) in
  let h = Cmdline.eval ~argv:[| "fake"; "--help" |] cmd in
  let v = Cmdline.eval ~argv:[| "fake"; "--version" |] cmd in
  h.code = 0 && contains h.stdout "fake" && v.code = 0 && contains v.stdout "v9"
