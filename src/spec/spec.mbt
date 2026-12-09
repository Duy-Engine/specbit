///|
/// Lifecycle state of a statement.
///
/// - `Active`: promoted to the gate; must have positive evidence.
/// - `Proposed`: candidate; must have a proposal and no active evidence.
/// - `Gap`: known but undefined; must carry a note and no active evidence.
#derive(Eq, Debug)
pub(all) enum Status {
  Active
  Proposed
  Gap
}

///|
/// One machine-readable semantic statement.
#derive(Debug)
pub(all) struct Statement {
  id : String
  statement : String
  statement_hash : String
  version : String
  status : Status
  source : String
  note : String
  line : Int32
}

///|
/// Result of parsing a statements table. Malformed rows are reported, not thrown.
#derive(Debug)
pub(all) struct ParsedSpec {
  statements : Array[Statement]
  issues : Array[@diag.Issue]
}

///|
/// Parse a `statements.tab` document.
///
/// Format: seven TAB-separated columns, comment lines start with `#`.
/// `id  statement  statement_hash  version  status  source  note`
pub fn parse(text : String) -> ParsedSpec {
  let statements : Array[Statement] = []
  let issues : Array[@diag.Issue] = []
  let mut line_no = 0
  for raw in text.split("\n") {
    line_no += 1
    let line = @tsv.strip_cr(raw.to_owned())
    if @tsv.is_skippable(line) {
      continue
    }
    let parts = @tsv.split_tabs(line)
    if parts.length() != 7 {
      issues.push(@diag.Issue::{
        line: line_no,
        message: "expected 7 TAB-separated columns, got \{parts.length()}",
      })
      continue
    }
    let status_text = @tsv.trim_owned(parts[4])
    let status = match status_text {
      "active" => Some(Status::Active)
      "proposed" => Some(Status::Proposed)
      "gap" => Some(Status::Gap)
      _ => None
    }
    match status {
      None =>
        issues.push(@diag.Issue::{
          line: line_no,
          message: "invalid status '\{status_text}' (expected active|proposed|gap)",
        })
      Some(status) =>
        statements.push({
          id: @tsv.trim_owned(parts[0]),
          statement: parts[1],
          statement_hash: @tsv.trim_owned(parts[2]).to_lower(),
          version: @tsv.trim_owned(parts[3]),
          status,
          source: @tsv.trim_owned(parts[5]),
          note: @tsv.trim_owned(parts[6]),
          line: line_no,
        })
    }
  }
  { statements, issues, }
}

///|
/// Find a statement by id.
pub fn find(statements : Array[Statement], id : String) -> Statement? {
  for statement in statements {
    if statement.id == id {
      return Some(statement)
    }
  }
  None
}

///|
/// Check whether the stored hash lock matches the current statement text.
pub fn hash_matches(statement : Statement) -> Bool {
  @fnv.hash_lock(statement.statement) == statement.statement_hash
}
