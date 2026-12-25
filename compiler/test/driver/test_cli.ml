(* spec: TOOL-040, TOOL-042 — the egide executable: subcommands of spec/13, exit codes and the
   stream each message goes to (T-0019). The executable is run as a subprocess. *)

let exe = "../../bin/main.exe"

let read path = In_channel.with_open_bin path In_channel.input_all

let contains s sub =
  try
    ignore (Str.search_forward (Str.regexp_string sub) s 0);
    true
  with Not_found -> false

(* Runs egide with [args]; returns (exit code, stdout, stderr). *)
let egide args =
  let out = Filename.temp_file "egide-out" ".txt" in
  let err = Filename.temp_file "egide-err" ".txt" in
  let cmd =
    String.concat " " (List.map Filename.quote (exe :: args))
    ^ " > " ^ Filename.quote out ^ " 2> " ^ Filename.quote err
  in
  let code = Sys.command cmd in
  let r = (code, read out, read err) in
  Sys.remove out;
  Sys.remove err;
  r

let source text =
  let path = Filename.temp_file "egide-src" ".egd" in
  Out_channel.with_open_bin path (fun oc -> output_string oc text);
  path

let good = source "module demo\n\nfn main() -> Int:\n    let x = 1\n    x\n"
let bad = source "module demo\n\nfn main() -> Int:\n    let x = 1 + \n"
let missing = Filename.concat (Filename.get_temp_dir_name ()) "egide-no-such-file.egd"
let lines s = List.filter (fun l -> l <> "") (String.split_on_char '\n' s)

let%test "TOOL-040: --help lists every subcommand of spec/13" =
  let code, out, _ = egide [ "--help" ] in
  code = 0
  && List.for_all
       (fun c -> contains out c)
       [ "lex"; "parse"; "check"; "run"; "build"; "test"; "fmt"; "lock"; "vendor"; "audit";
         "expand"; "lsp"; "explain" ]

let%test "--version prints the seed version on stdout" =
  egide [ "--version" ] = (0, "egide 0.0.1-seed\n", "")

let%test "unimplemented subcommands print 'not implemented yet' on stderr and exit 2" =
  List.for_all
    (fun args ->
      let code, out, err = egide args in
      code = 2 && out = "" && contains err "not implemented yet")
    [
      [];
      [ "run"; good ];
      [ "run"; good; "--x" ];
      [ "build" ];
      [ "build"; "--backend"; "go" ];
      [ "test" ];
      [ "fmt"; "--check" ];
      [ "lock" ];
      [ "vendor" ];
      [ "audit" ];
      [ "expand" ];
      [ "lsp" ];
      [ "explain"; "E0123" ];
    ]

let%test "--help of an unimplemented subcommand still works" =
  let code, out, _ = egide [ "build"; "--help" ] in
  code = 0 && contains out "build"

let%test "TOOL-040: usage errors exit 2" =
  List.for_all
    (fun args -> let code, _, err = egide args in code = 2 && err <> "")
    [ [ "lex" ]; [ "lex"; "--error-format=xml"; good ]; [ "frobnicate" ] ]

let%test "TOOL-040: a file with syntax errors exits 1 and reports diagnostics on stderr" =
  let code, _, err = egide [ "parse"; bad ] in
  code = 1 && contains err "E0"

let%test "lex of a valid file exits 0 and prints tokens from the first to the last" =
  let code, out, err = egide [ "lex"; good ] in
  let ls = lines out in
  code = 0 && err = ""
  && (match ls with first :: _ -> first = "1:1 module" | [] -> false)
  && match List.rev ls with last :: _ -> last = "5:6 EOF" | [] -> false

let%test "TOOL-042: JSON diagnostics are one object per line on stderr" =
  let code, out, err = egide [ "parse"; "--error-format=json"; bad ] in
  let ls = lines err in
  code = 1 && out = "" && ls <> []
  && List.for_all (fun l -> String.starts_with ~prefix:"{" l && String.ends_with ~suffix:"}" l) ls

let%test "TOOL-042: an unreadable file is exit 1, as a JSON io_error line in JSON mode" =
  let code, _, err = egide [ "lex"; "--error-format=json"; missing ] in
  code = 1 && contains err {|{"kind":"io_error"|}

let%test "an unreadable file is exit 1 in human mode too" =
  let code, _, err = egide [ "lex"; missing ] in
  code = 1 && contains err "egide: "

let%test "check: syntax errors exit 1; a clean file is not reported as checked (exit 2)" =
  let c1, _, _ = egide [ "check"; bad ] in
  let c2, out, err = egide [ "check"; good ] in
  c1 = 1 && c2 = 2 && out = "" && contains err "not implemented yet"

let%test "multiple files: every file is processed and any failure makes the exit 1" =
  let code, out, err = egide [ "lex"; missing; good ] in
  code = 1
  && contains out "1:1 module"
  && contains err "egide: "

let%test "terminal escapes in argv are neutralised on stderr" =
  let code, _, err = egide [ "\027[31mboom" ] in
  code = 2 && not (String.contains err '\027')
