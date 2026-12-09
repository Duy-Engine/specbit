///|
test "split_tabs keeps empty trailing fields" {
  let parts = @tsv.split_tabs("a\tb\t\t")
  assert_eq(parts.length(), 4)
  assert_eq(parts[0], "a")
  assert_eq(parts[3], "")
}

///|
test "strip_cr removes CR from CRLF" {
  assert_eq(@tsv.strip_cr("a\tb\r"), "a\tb")
}

///|
test "is_skippable handles comments and blanks" {
  assert_true(@tsv.is_skippable("# comment"))
  assert_true(@tsv.is_skippable(""))
  assert_true(@tsv.is_skippable("   "))
  assert_false(@tsv.is_skippable("s1\tstatement"))
}

///|
test "trim_owned returns an owned value" {
  assert_eq(@tsv.trim_owned("  value  "), "value")
}
