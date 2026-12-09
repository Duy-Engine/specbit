///|
fn project_with(evidence_text : String) -> @check.Project {
  let hash = @fnv.hash_lock("Statement one")
  let spec = "s1\tStatement one\t\{hash}\tv0\tactive\tsrc\t-\n"
  @check.from_text(
    spec, evidence_text, "spec/statements.tab", "evidence/expect.tsv",
  )
}

///|
fn row(
  case_id : String,
  kind : String,
  target : String,
  expected : String,
) -> String {
  "\{case_id}\t\{kind}\t\{target}\ts1\thand\t\{expected}\t-\n"
}

///|
test "plan maps a test row to an executable case" {
  let project = project_with(
    row("c1", "test", "src/seed/seed_test.mbt::int division truncates", "pass"),
  )
  let cases = @runner.plan(project)
  assert_eq(cases.length(), 1)
  assert_eq(cases[0].kind, @runner.RunKind::Test)
  assert_true(cases[0].expected_pass)
  assert_eq(cases[0].path, "src/seed/seed_test.mbt")
  assert_eq(cases[0].test_name, "int division truncates")
}

///|
test "plan maps a negative row to expected failure" {
  let project = project_with(
    row(
      "c1", "negative", "src/seed/seed_test.mbt::int division truncates", "fail",
    ),
  )
  let cases = @runner.plan(project)
  assert_eq(cases.length(), 1)
  assert_eq(cases[0].kind, @runner.RunKind::Negative)
  assert_false(cases[0].expected_pass)
}

///|
test "plan skips a proposal" {
  let project = project_with(
    row(
      "p1", "proposal", "src/seed/seed_test.mbt::int division truncates", "pass",
    ),
  )
  let cases = @runner.plan(project)
  assert_eq(cases[0].kind, @runner.RunKind::Skip)
  assert_true(cases[0].reason.contains("proposal"))
}

///|
test "plan maps a claim to an executable case" {
  let project = project_with(
    row("c1", "claim", "src/seed/seed_test.mbt::int division truncates", "pass"),
  )
  let cases = @runner.plan(project)
  assert_eq(cases[0].kind, @runner.RunKind::Claim)
  assert_true(cases[0].expected_pass)
}

///|
test "plan skips a free-form target" {
  let project = project_with(row("c1", "test", "docs/standard.md", "pass"))
  let cases = @runner.plan(project)
  assert_eq(cases[0].kind, @runner.RunKind::Skip)
  assert_true(cases[0].reason.contains("file::test_name"))
}
