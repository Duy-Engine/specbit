///|
test "facade version matches the CLI" {
  assert_eq(@specbit.VERSION, @cli.VERSION)
}

///|
test "facade check_text accepts a valid pair" {
  let hash = @fnv.hash_lock("Statement one")
  let spec = "s1\tStatement one\t\{hash}\tv0\tactive\tsrc\t-\n"
  let evidence = "c1\ttest\ttest::c1\ts1\thand\tpass\t-\n"
  let diagnostics = @specbit.check_text(
    spec, evidence, "spec/statements.tab", "evidence/expect.tsv",
  )
  assert_eq(diagnostics.length(), 0)
}

///|
test "facade report_text renders a summary" {
  let hash = @fnv.hash_lock("Statement one")
  let spec = "s1\tStatement one\t\{hash}\tv0\tactive\tsrc\t-\n"
  let evidence = "c1\ttest\ttest::c1\ts1\thand\tpass\t-\n"
  let text = @specbit.report_text(
    spec, evidence, "spec/statements.tab", "evidence/expect.tsv",
  )
  assert_true(text.contains("# specbit report"))
}
