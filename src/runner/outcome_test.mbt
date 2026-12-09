///|
test "classify moon test output" {
  assert_eq(
    @runner.classify("Total tests: 1, passed: 1, failed: 0.\n"),
    @runner.Outcome::Passed,
  )
  assert_eq(
    @runner.classify("Total tests: 1, passed: 0, failed: 1.\n"),
    @runner.Outcome::Failed,
  )
  assert_eq(
    @runner.classify("Total tests: 0, passed: 0, failed: 0.\n"),
    @runner.Outcome::NoTests,
  )
  assert_eq(
    @runner.classify("Total tests: 3, passed: 3, failed: 0.\n"),
    @runner.Outcome::Many,
  )
  assert_eq(@runner.classify("compile error"), @runner.Outcome::Unknown)
}

///|
test "matches expected result" {
  assert_true(@runner.matches(true, @runner.Outcome::Passed))
  assert_false(@runner.matches(true, @runner.Outcome::Failed))
  assert_true(@runner.matches(false, @runner.Outcome::Failed))
  assert_false(@runner.matches(false, @runner.Outcome::Passed))
}
