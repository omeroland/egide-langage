open Cmdliner

type outcome = { stdout : string; stderr : string; code : int }

let internal_error detail =
  Printf.sprintf
    "egide: internal compiler error: %s\n\
     This is a bug in egide; please report it with the input that triggered it.\n"
    detail

(* cmdliner's default help format ("auto") picks a pager or ANSI output from the real TERM variable
   and writes straight to the terminal, bypassing the formatter. "plain" keeps the text in the
   buffer and makes it deterministic, so a bare --help is rewritten to --help=plain. *)
let plain_help argv =
  Array.mapi (fun i a -> if i > 0 && a = "--help" then "--help=plain" else a) argv

let eval ~argv cmd =
  let argv = plain_help argv in
  let out_buf = Buffer.create 256 and err_buf = Buffer.create 256 in
  let help = Format.formatter_of_buffer out_buf in
  let err = Format.formatter_of_buffer err_buf in
  let ice = ref "" in
  let code =
    try
      match Cmd.eval_value ~catch:false ~help ~err ~env:(fun _ -> None) ~argv cmd with
      | Ok (`Ok c) -> c
      | Ok (`Help | `Version) -> 0
      (* cmdliner reports a missing argument as a term error; both kinds are command-line errors. *)
      | Error (`Parse | `Term) -> 2
      | Error `Exn ->
          ice := internal_error "uncaught exception in a command term";
          70
    with exn ->
      ice := internal_error (Printexc.to_string exn);
      70
  in
  Format.pp_print_flush help ();
  Format.pp_print_flush err ();
  { stdout = Buffer.contents out_buf; stderr = Buffer.contents err_buf ^ !ice; code }
