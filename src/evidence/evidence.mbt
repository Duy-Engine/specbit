///|
/// How an evidence row establishes, proposes or challenges a statement.
#derive(Eq, Debug)
pub(all) enum EvidenceKind {
  Test
  Claim
  Proposal
  Negative
}

///|
/// Expected outcome of the evidence case.
#derive(Eq, Debug)
pub(all) enum Expected {
  Pass
  Fail
}

///|
/// One row of `evidence/expect.tsv`.
#derive(Debug)
pub(all) struct Evidence {
  case_id : String
  kind : EvidenceKind
  target : String
  statement_id : String?
  provenance : String
  expected : Expected
  note : String
  line : Int32
}

///|
/// Result of parsing an evidence table.
#derive(Debug)
pub(all) struct ParsedEvidence {
  evidence : Array[Evidence]
  issues : Array[@diag.Issue]
}

///|
/// Parse an evidence table.
///
/// Format: seven TAB-separated columns, comment lines start with `#`.
/// `case_id  kind  target  statement_id  provenance  expected  note`
pub fn parse(text : String) -> ParsedEvidence {
  let evidence : Array[Evidence] = []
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
    let kind_text = @tsv.trim_owned(parts[1])
    let kind = match kind_text {
      "test" => Some(EvidenceKind::Test)
      "claim" => Some(EvidenceKind::Claim)
      "proposal" => Some(EvidenceKind::Proposal)
      "negative" => Some(EvidenceKind::Negative)
      _ => None
    }
    let expected_text = @tsv.trim_owned(parts[5])
    let expected = match expected_text {
      "pass" => Some(Expected::Pass)
      "fail" => Some(Expected::Fail)
      _ => None
    }
    let mut valid = true
    if kind is None {
      issues.push(@diag.Issue::{
        line: line_no,
        message: "invalid evidence kind '\{kind_text}' (expected test|claim|proposal|negative)",
      })
      valid = false
    }
    if expected is None {
      issues.push(@diag.Issue::{
        line: line_no,
        message: "invalid expected outcome '\{expected_text}' (expected pass|fail)",
      })
      valid = false
    }
    if valid {
      match (kind, expected) {
        (Some(kind), Some(expected)) => {
          let raw_id = @tsv.trim_owned(parts[3])
          let statement_id = if raw_id == "-" { None } else { Some(raw_id) }
          evidence.push({
            case_id: @tsv.trim_owned(parts[0]),
            kind,
            target: @tsv.trim_owned(parts[2]),
            statement_id,
            provenance: @tsv.trim_owned(parts[4]),
            expected,
            note: @tsv.trim_owned(parts[6]),
            line: line_no,
          })
        }
        _ => ()
      }
    }
  }
  { evidence, issues, }
}
