///|
fn report_spec(
  id : String,
  text : String,
  status : String,
  note : String,
) -> String {
  let hash = @fnv.hash_lock(text)
  "\{id}\t\{text}\t\{hash}\tv0\t\{status}\tsrc\t\{note}\n"
}

///|
fn report_evidence(
  case_id : String,
  kind : String,
  statement_id : String,
) -> String {
  "\{case_id}\t\{kind}\ttest::\{case_id}\t\{statement_id}\thand\tpass\t-\n"
}

///|
test "markdown report includes summary and coverage" {
  let spec = report_spec("s1", "Statement one", "active", "-")
  let evidence = report_evidence("c1", "test", "s1")
  let project = @check.from_text(
    spec, evidence, "spec/statements.tab", "evidence/expect.tsv",
  )
  let diagnostics = @check.check(project)
  let text = @report.markdown(project, diagnostics)
  assert_true(text.contains("# specbit report"))
  assert_true(text.contains("| active | 1 |"))
  assert_true(text.contains("| active coverage | 1/1 |"))
  assert_true(text.contains("| s1 | Statement one | 1 | yes |"))
}

///|
test "html report contains the summary and active row" {
  let spec = report_spec("s1", "Statement one", "active", "-")
  let evidence = report_evidence("c1", "test", "s1")
  let project = @check.from_text(
    spec, evidence, "spec/statements.tab", "evidence/expect.tsv",
  )
  let diagnostics = @check.check(project)
  let text = @report.html(project, diagnostics)
  assert_true(text.contains("<!doctype html>"))
  assert_true(text.contains("<code>s1</code>"))
  assert_true(text.contains("Statement one"))
  assert_true(text.contains("No diagnostics."))
}

///|
test "html report escapes script tags" {
  let spec = report_spec("s1", "<script>alert(1)</script>", "active", "-")
  let evidence = report_evidence("c1", "test", "s1")
  let project = @check.from_text(
    spec, evidence, "spec/statements.tab", "evidence/expect.tsv",
  )
  let diagnostics = @check.check(project)
  let text = @report.html(project, diagnostics)
  assert_true(text.contains("&lt;script&gt;"))
  assert_false(text.contains("<script>alert(1)</script>"))
}

///|
test "markdown report lists gaps and diagnostics" {
  let spec = report_spec("g1", "Gap one", "gap", "needs a test")
  let project = @check.from_text(
    spec, "", "spec/statements.tab", "evidence/expect.tsv",
  )
  let diagnostics = @check.check(project)
  let text = @report.markdown(project, diagnostics)
  assert_true(text.contains("| g1 | Gap one | needs a test |"))
  assert_true(text.contains("| gaps | 1 |"))
  assert_true(text.contains("_No diagnostics._"))
}
