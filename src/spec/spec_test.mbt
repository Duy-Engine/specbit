///|
test "parse a valid statement row" {
  let hash = @fnv.hash_lock("Statement one")
  let text = "# comment\n\ns1\tStatement one\t\{hash}\tv0\tactive\tsrc\t-\r\n"
  let parsed = @spec.parse(text)
  assert_eq(parsed.issues.length(), 0)
  assert_eq(parsed.statements.length(), 1)
  let statement = parsed.statements[0]
  assert_eq(statement.id, "s1")
  assert_eq(statement.status, @spec.Status::Active)
  assert_true(@spec.hash_matches(statement))
}

///|
test "parse reports malformed statement rows" {
  let parsed = @spec.parse("s1\tonly two columns\n")
  assert_eq(parsed.statements.length(), 0)
  assert_eq(parsed.issues.length(), 1)
  assert_eq(parsed.issues[0].line, 1)
}

///|
test "parse reports invalid status" {
  let parsed = @spec.parse(
    "s1\tStatement\t0000000000000000\tv0\tbogus\tsrc\t-\n",
  )
  assert_eq(parsed.statements.length(), 0)
  assert_eq(parsed.issues.length(), 1)
}

///|
test "parse keeps a gap note" {
  let hash = @fnv.hash_lock("Known gap")
  let parsed = @spec.parse(
    "g1\tKnown gap\t\{hash}\tv0\tgap\tsrc\tneeds a test\n",
  )
  assert_eq(parsed.issues.length(), 0)
  assert_eq(parsed.statements[0].note, "needs a test")
}
