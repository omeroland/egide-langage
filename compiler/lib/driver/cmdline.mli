(** Runs a cmdliner command tree and maps its outcome to egide's exit codes (spec/13-toolchain.md,
    TOOL-040; task T-0019).

    Exit codes: [0] success, [1] user error, [2] usage error, [70] internal compiler error. The
    cmdliner defaults (123 to 125) are replaced.

    Text that cmdliner prints itself (help, version, usage errors) is returned rather than written,
    so the caller can pass it through {!Egide_diagnostics.Output}, which escapes control characters
    echoed from argv. Output written by a term directly through [Output] is not captured. *)

type outcome = {
  stdout : string;  (** cmdliner's stdout text (help, version); empty when there is none *)
  stderr : string;  (** cmdliner's stderr text (usage errors) and the internal-error report *)
  code : int;  (** the process exit code *)
}

val eval : argv:string array -> int Cmdliner.Cmd.t -> outcome
(** Evaluates the command on [argv] (program name first). An exception raised while evaluating a
    term is caught, reported in [stderr] and gives code [70]. *)
