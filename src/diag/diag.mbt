///|
/// Severity of a diagnostic. Errors fail the gate; warnings do not.
#derive(Eq, Debug)
pub(all) enum Severity {
  Error
  Warning
}

///|
/// A parse-level issue. Parsing never throws: it records issues with the
/// source line so the gate can report every malformed row in one run.
#derive(Debug)
pub(all) struct Issue {
  line : Int32
  message : String
}

///|
/// A gate diagnostic with a stable code, file and line.
#derive(Debug)
pub(all) struct Diagnostic {
  code : String
  severity : Severity
  file : String
  line : Int32
  message : String
}

///|
/// Build an error diagnostic.
pub fn error(
  code : String,
  file : String,
  line : Int32,
  message : String,
) -> Diagnostic {
  { code, severity: Severity::Error, file, line, message, }
}

///|
/// Build a warning diagnostic.
pub fn warning(
  code : String,
  file : String,
  line : Int32,
  message : String,
) -> Diagnostic {
  { code, severity: Severity::Warning, file, line, message, }
}

///|
/// Human-readable severity label.
pub fn severity_label(severity : Severity) -> String {
  match severity {
    Severity::Error => "error"
    Severity::Warning => "warning"
  }
}

///|
/// Print one diagnostic in the shape shared by `check` and `run`.
pub fn print(diagnostic : Diagnostic) -> Unit {
  println(
    "\{severity_label(diagnostic.severity)}[\{diagnostic.code}] \{diagnostic.file}:\{diagnostic.line}: \{diagnostic.message}",
  )
}
