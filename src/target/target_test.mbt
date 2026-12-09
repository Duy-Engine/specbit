///|
fn target_project(target : String) -> @check.Project {
  let hash = @fnv.hash_lock("Statement one")
  let spec = "s1\tStatement one\t\{hash}\tv0\tactive\tsrc\t-\n"
  let evidence = "c1\ttest\t\{target}\ts1\thand\tpass\t-\n"
  @check.from_text(spec, evidence, "spec/statements.tab", "evidence/expect.tsv")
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
test "valid target file and test name" {
  let project = target_project(
    "tests/fixtures/target/decls.mbt::exact target test",
  )
  let diagnostics = @target.validate(project)
  assert_eq(diagnostics.length(), 0)
}

///|
test "escaped quote in a test name is decoded" {
  let project = target_project(
    "tests/fixtures/target/escaped.mbt::escaped \"quote\" name",
  )
  let diagnostics = @target.validate(project)
  assert_eq(diagnostics.length(), 0)
}

///|
test "async test declaration is found" {
  let project = target_project(
    "tests/fixtures/target/decls.mbt::async target test",
  )
  let diagnostics = @target.validate(project)
  assert_eq(diagnostics.length(), 0)
}

///|
test "commented test is not a declaration" {
  let project = target_project(
    "tests/fixtures/target/decls.mbt::commented target",
  )
  let diagnostics = @target.validate(project)
  assert_true(has_code(diagnostics, "TARGET002"))
}

///|
test "missing target file is an error" {
  let project = target_project("src/does_not_exist.mbt::some test")
  let diagnostics = @target.validate(project)
  assert_true(has_code(diagnostics, "TARGET001"))
}

///|
test "missing test name is a warning" {
  let project = target_project("tests/fixtures/target/decls.mbt::not declared")
  let diagnostics = @target.validate(project)
  assert_true(has_code(diagnostics, "TARGET002"))
}

///|
test "free-form target without :: is skipped" {
  let project = target_project("docs/standard.md")
  let diagnostics = @target.validate(project)
  assert_eq(diagnostics.length(), 0)
}
