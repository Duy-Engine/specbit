///|
/// Public facade for library users. The CLI lives in `src/cli`; this package
/// keeps the common one-call APIs small and stable.
pub const VERSION : String = @cli.VERSION

///|
/// Parse a spec/evidence pair and run the pure gate. This does not execute
/// tests; target file/test validation lives in the CLI's `check` command.
pub fn check_text(
  spec_text : String,
  evidence_text : String,
  spec_file : String,
  evidence_file : String,
) -> Array[@diag.Diagnostic] {
  let project = @check.from_text(
    spec_text, evidence_text, spec_file, evidence_file,
  )
  @check.check(project)
}

///|
/// Parse a spec/evidence pair and render a Markdown report.
pub fn report_text(
  spec_text : String,
  evidence_text : String,
  spec_file : String,
  evidence_file : String,
) -> String {
  let project = @check.from_text(
    spec_text, evidence_text, spec_file, evidence_file,
  )
  let diagnostics = @check.check(project)
  @report.markdown(project, diagnostics)
}
