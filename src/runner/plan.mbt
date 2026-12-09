///|
/// What `run` should do with one evidence row.
#derive(Eq, Debug)
pub(all) enum RunKind {
  Test
  Claim
  Negative
  Skip
}

///|
/// One planned execution. `path` and `test_name` are empty for skipped rows.
#derive(Debug)
pub(all) struct RunCase {
  case_id : String
  path : String
  test_name : String
  kind : RunKind
  expected_pass : Bool
  reason : String
}

///|
/// Split `file::test_name` into its two parts. A target without `::` is
/// free-form and cannot be executed as a test.
fn split_target(target : String) -> Array[String] {
  let parts : Array[String] = []
  for part in target.split("::") {
    parts.push(part.to_owned())
  }
  parts
}

///|
/// Turn the evidence table into an execution plan. Claims are executable;
/// proposals are not a gate and are skipped.
pub fn plan(project : @check.Project) -> Array[RunCase] {
  let cases : Array[RunCase] = []
  for row in project.evidence {
    let kind = match row.kind {
      @evidence.EvidenceKind::Test => RunKind::Test
      @evidence.EvidenceKind::Claim => RunKind::Claim
      @evidence.EvidenceKind::Negative => RunKind::Negative
      @evidence.EvidenceKind::Proposal => RunKind::Skip
    }
    let reason = match row.kind {
      @evidence.EvidenceKind::Proposal => "proposal is not a gate"
      _ => ""
    }
    let expected_pass = row.expected is @evidence.Expected::Pass
    let parts = split_target(row.target)
    if parts.length() < 2 {
      cases.push({
        case_id: row.case_id,
        path: "",
        test_name: "",
        kind: RunKind::Skip,
        expected_pass,
        reason: "target has no file::test_name",
      })
      continue
    }
    cases.push({
      case_id: row.case_id,
      path: parts[0].trim().to_owned(),
      test_name: parts[1].trim().to_owned(),
      kind,
      expected_pass,
      reason,
    })
  }
  cases
}
