///|
fn check_divmod(a : Int32, b : Int32) -> Unit raise {
  assert_eq(a / b * b + a % b, a)
}

///|
test "divmod roundtrip" {
  check_divmod(7, 2)
  check_divmod(9, 3)
  check_divmod(13, 4)
  check_divmod(100, 7)
}

///|
#skip("negative control: expected to fail")
test "divmod roundtrip negative control" {
  check_divmod(7, 2)
  assert_eq(7 / 2 * 2 + 7 % 2, 8)
}
