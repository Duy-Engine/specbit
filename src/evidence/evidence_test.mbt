///|
test "parse a valid evidence row" {
  let parsed = @evidence.parse(
    "c1\ttest\tsrc/a_test.mbt::a\ts1\thand\tpass\t-\n",
  )
  assert_eq(parsed.issues.length(), 0)
  assert_eq(parsed.evidence.length(), 1)
  let row = parsed.evidence[0]
  assert_eq(row.case_id, "c1")
  assert_eq(row.kind, @evidence.EvidenceKind::Test)
  assert_eq(row.expected, @evidence.Expected::Pass)
  assert_true(row.statement_id is Some("s1"))
}

///|
test "dash statement id becomes None" {
  let parsed = @evidence.parse(
    "c1\ttest\tsrc/a_test.mbt::a\t-\thand\tpass\t-\n",
  )
  assert_eq(parsed.issues.length(), 0)
  assert_true(parsed.evidence[0].statement_id is None)
}

///|
test "parse reports invalid evidence kind" {
  let parsed = @evidence.parse(
    "c1\tbogus\tsrc/a_test.mbt::a\ts1\thand\tpass\t-\n",
  )
  assert_eq(parsed.evidence.length(), 0)
  assert_eq(parsed.issues.length(), 1)
}

///|
test "parse reports invalid expected outcome" {
  let parsed = @evidence.parse(
    "c1\ttest\tsrc/a_test.mbt::a\ts1\thand\tmaybe\t-\n",
  )
  assert_eq(parsed.evidence.length(), 0)
  assert_eq(parsed.issues.length(), 1)
}

///|
test "parse reports both invalid kind and expected outcome" {
  let parsed = @evidence.parse(
    "c1\tbogus\tsrc/a_test.mbt::a\ts1\thand\tmaybe\t-\n",
  )
  assert_eq(parsed.evidence.length(), 0)
  assert_eq(parsed.issues.length(), 2)
}
