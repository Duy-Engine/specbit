///|
test "fnv1a64 empty string" {
  assert_eq(@fnv.fnv1a64_string(""), 14695981039346656037UL)
}

///|
test "fnv1a64 known value" {
  // FNV-1a 64 of the UTF-8 bytes for "hello" is 0xa430d84680aabd0b.
  assert_eq(@fnv.hash_lock("hello"), "a430d84680aabd0b")
}

///|
test "hex16 pads to 16 digits" {
  assert_eq(@fnv.hex16(0UL), "0000000000000000")
  assert_eq(@fnv.hex16(255UL), "00000000000000ff")
}

///|
test "hash lock is stable for UTF-8 text" {
  let a = @fnv.hash_lock("整数除法向零截断")
  let b = @fnv.hash_lock("整数除法向零截断")
  assert_eq(a, b)
  assert_eq(a.length(), 16)
}
