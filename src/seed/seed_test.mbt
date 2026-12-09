///|
test "int division truncates" {
  assert_eq(-7 / 2, -3)
  assert_eq(7 / -2, -3)
}

///|
test "int remainder sign follows dividend" {
  assert_eq(-7 % 2, -1)
  assert_eq(7 % -2, 1)
}

///|
test "string length counts UTF-16 code units" {
  assert_eq("月".length(), 1)
  assert_eq("😀".length(), 2)
}

///|
#warnings("-deprecated")
test "string to_bytes is UTF-16LE" {
  assert_eq("hello".to_bytes().length(), 10)
  assert_eq(@utf8.encode("月").length(), 3)
}

///|
test "array length" {
  assert_eq([1, 2, 3].length(), 3)
}

///|
test "short circuit avoids right operand" {
  let hits = Ref::Ref(0)
  let bump = fn() {
    hits.val = hits.val + 1
    true
  }
  ignore(false && bump())
  assert_eq(hits.val, 0)
  ignore(true || bump())
  assert_eq(hits.val, 0)
}

///|
test "int to_string uses base 10" {
  assert_eq((-42).to_string(), "-42")
  assert_eq((42).to_string(), "42")
}

///|
test "string concatenation preserves order" {
  assert_eq("a" + "b", "ab")
}

///|
test "array push grows length by one" {
  let values = [1]
  values.push(2)
  assert_eq(values.length(), 2)
  assert_eq(values[1], 2)
}

///|
test "option map preserves none" {
  assert_eq(Some(1).map(fn(value) { value + 1 }), Some(2))
  let none : Int32? = None
  assert_eq(none.map(fn(value) { value + 1 }), None)
}

///|
test "string contains" {
  assert_true("abc".contains("b"))
  assert_false("abc".contains("z"))
}

///|
test "option unwrap_or" {
  let none : Int32? = None
  assert_eq(none.unwrap_or(5), 5)
  assert_eq(Some(2).unwrap_or(5), 2)
}

///|
test "char to int" {
  assert_eq('A'.to_int(), 65)
}
