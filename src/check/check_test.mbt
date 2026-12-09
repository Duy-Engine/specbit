///|
fn spec_row(
  id : String,
  text : String,
  status : String,
  note : String,
) -> String {
  let hash = @fnv.hash_lock(text)
  "\{id}\t\{text}\t\{hash}\tv0\t\{status}\tsrc\t\{note}\n"
}

///|
fn spec_row_with_hash(
  id : String,
  text : String,
  hash : String,
  status : String,
  note : String,
) -> String {
  "\{id}\t\{text}\t\{hash}\tv0\t\{status}\tsrc\t\{note}\n"
}

///|
fn evidence_row(
  case_id : String,
  kind : String,
  statement_id : String,
  provenance : String,
  expected : String,
) -> String {
  "\{case_id}\t\{kind}\ttest::\{case_id}\t\{statement_id}\t\{provenance}\t\{expected}\t-\n"
}

///|
fn evidence_row_with_target(
  case_id : String,
  kind : String,
  target : String,
  statement_id : String,
  provenance : String,
  expected : String,
) -> String {
  "\{case_id}\t\{kind}\t\{target}\t\{statement_id}\t\{provenance}\t\{expected}\t-\n"
}

///|
fn run(spec_text : String, evidence_text : String) -> Array[@diag.Diagnostic] {
  let project = @check.from_text(
    spec_text, evidence_text, "spec/statements.tab", "evidence/expect.tsv",
  )
  @check.check(project)
}

///|
fn has_code(diagnostics : Array[@diag.Diagnostic], code : String) -> Bool {
  for diagnostic in diagnostics {
    if diagnostic.code == code {
      return true
    }
  }
  false
}

///|
test "valid project has no diagnostics" {
  let spec = spec_row("s1", "Statement one", "active", "-")
  let evidence = evidence_row("c1", "test", "s1", "hand", "pass")
  let diagnostics = run(spec, evidence)
  assert_eq(@check.error_count(diagnostics), 0)
  assert_eq(@check.warning_count(diagnostics), 0)
}

///|
test "duplicate statement id is rejected" {
  let spec = spec_row("s1", "Statement one", "active", "-") +
    spec_row("s1", "Statement two", "active", "-")
  let evidence = evidence_row("c1", "test", "s1", "hand", "pass")
  assert_true(has_code(run(spec, evidence), "SPEC001"))
}

///|
test "statement hash mismatch is rejected" {
  let spec = spec_row_with_hash(
    "s1", "Statement one", "0000000000000000", "active", "-",
  )
  let evidence = evidence_row("c1", "test", "s1", "hand", "pass")
  assert_true(has_code(run(spec, evidence), "SPEC005"))
}

///|
test "active statement without positive evidence is rejected" {
  let spec = spec_row("s1", "Statement one", "active", "-")
  assert_true(has_code(run(spec, ""), "SPEC006"))
}

///|
test "proposed statement needs a proposal" {
  let spec = spec_row("p1", "Proposed one", "proposed", "-")
  assert_true(has_code(run(spec, ""), "SPEC007"))
}

///|
test "proposed statement cannot carry test evidence" {
  let spec = spec_row("p1", "Proposed one", "proposed", "-")
  let evidence = evidence_row("pr1", "proposal", "p1", "ai-demo", "pass") +
    evidence_row("t1", "test", "p1", "hand", "pass")
  assert_true(has_code(run(spec, evidence), "SPEC008"))
}

///|
test "gap needs a note" {
  let spec = spec_row("g1", "Gap one", "gap", "-")
  assert_true(has_code(run(spec, ""), "SPEC009"))
}

///|
test "gap cannot carry test evidence" {
  let spec = spec_row("g1", "Gap one", "gap", "needs a test")
  let evidence = evidence_row("t1", "test", "g1", "hand", "pass")
  assert_true(has_code(run(spec, evidence), "SPEC010"))
}

///|
test "duplicate evidence case id is rejected" {
  let spec = spec_row("s1", "Statement one", "active", "-")
  let evidence = evidence_row("c1", "test", "s1", "hand", "pass") +
    evidence_row("c1", "test", "s1", "hand", "pass")
  assert_true(has_code(run(spec, evidence), "EVID001"))
}

///|
test "evidence pointing to an unknown statement is rejected" {
  let spec = spec_row("s1", "Statement one", "active", "-")
  let evidence = evidence_row("c1", "test", "missing", "hand", "pass")
  assert_true(has_code(run(spec, evidence), "EVID002"))
}

///|
test "empty evidence target is rejected" {
  let spec = spec_row("s1", "Statement one", "active", "-")
  let evidence = evidence_row_with_target(
    "c1", "test", "", "s1", "hand", "pass",
  )
  assert_true(has_code(run(spec, evidence), "EVID003"))
}

///|
test "empty provenance is rejected" {
  let spec = spec_row("s1", "Statement one", "active", "-")
  let evidence = evidence_row("c1", "test", "s1", "", "pass")
  assert_true(has_code(run(spec, evidence), "EVID004"))
}

///|
test "ai provenance cannot gate an active statement" {
  let spec = spec_row("s1", "Statement one", "active", "-")
  let evidence = evidence_row("c1", "test", "s1", "ai-demo", "pass")
  assert_true(has_code(run(spec, evidence), "EVID005"))
}

///|
test "claim without a negative control is rejected" {
  let spec = spec_row("s1", "Statement one", "active", "-")
  let evidence = evidence_row("c1", "claim", "s1", "hand", "pass")
  assert_true(has_code(run(spec, evidence), "EVID009"))
}

///|
test "claim with a negative control is accepted" {
  let spec = spec_row("s1", "Statement one", "active", "-")
  let evidence = evidence_row("c1", "claim", "s1", "hand", "pass") +
    evidence_row("n1", "negative", "s1", "hand", "fail")
  let diagnostics = run(spec, evidence)
  assert_false(has_code(diagnostics, "EVID009"))
  assert_eq(@check.error_count(diagnostics), 0)
}

///|
test "proposal evidence needs ai provenance" {
  let spec = spec_row("p1", "Proposed one", "proposed", "-")
  let evidence = evidence_row("pr1", "proposal", "p1", "hand", "pass")
  assert_true(has_code(run(spec, evidence), "EVID006"))
}

///|
test "unlinked evidence is a warning" {
  let spec = spec_row("s1", "Statement one", "active", "-")
  let evidence = evidence_row("c1", "test", "s1", "hand", "pass") +
    evidence_row("c2", "test", "-", "hand", "pass")
  let diagnostics = run(spec, evidence)
  assert_true(has_code(diagnostics, "EVID007"))
  assert_eq(@check.error_count(diagnostics), 0)
}

///|
test "expected=fail should use kind=negative" {
  let spec = spec_row("s1", "Statement one", "active", "-")
  let evidence = evidence_row("c1", "test", "s1", "hand", "pass") +
    evidence_row("c2", "test", "s1", "hand", "fail")
  let diagnostics = run(spec, evidence)
  assert_true(has_code(diagnostics, "EVID008"))
  assert_eq(@check.error_count(diagnostics), 0)
}

///|
test "malformed spec rows become PARSE001" {
  let diagnostics = run("s1\tonly two columns\n", "")
  assert_true(has_code(diagnostics, "PARSE001"))
}

///|
test "malformed evidence rows become PARSE002" {
  let spec = spec_row("s1", "Statement one", "active", "-")
  let diagnostics = run(spec, "c1\tonly two columns\n")
  assert_true(has_code(diagnostics, "PARSE002"))
}

///|
test "missing source is a warning" {
  // Rebuild the row with the source column set to "-".
  let hash = @fnv.hash_lock("Statement one")
  let spec_text = "s1\tStatement one\t\{hash}\tv0\tactive\t-\t-\n"
  let evidence = evidence_row("c1", "test", "s1", "hand", "pass")
  let diagnostics = run(spec_text, evidence)
  assert_true(has_code(diagnostics, "SPEC011"))
  assert_eq(@check.error_count(diagnostics), 0)
}
