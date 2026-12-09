///|
test "whitebox: facade version matches CLI" {
  assert_eq(VERSION, @cli.VERSION)
}
