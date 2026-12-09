///|
/// FNV-1a 64-bit offset basis.
const FNV_OFFSET_BASIS : UInt64 = 14695981039346656037UL

///|
/// FNV-1a 64-bit prime.
const FNV_PRIME : UInt64 = 1099511628211UL

///|
/// FNV-1a 64-bit hash over raw bytes.
pub fn fnv1a64_bytes(bytes : Bytes) -> UInt64 {
  let mut hash = FNV_OFFSET_BASIS
  for byte in bytes {
    hash = (hash ^ byte.to_uint64()) * FNV_PRIME
  }
  hash
}

///|
/// FNV-1a 64-bit hash over the UTF-8 bytes of a string.
///
/// MoonBit strings are UTF-16LE internally, so this must go through the
/// UTF-8 encoder. `String::to_bytes` would hash UTF-16LE bytes instead.
pub fn fnv1a64_string(text : String) -> UInt64 {
  fnv1a64_bytes(@utf8.encode(text))
}

///|
/// Lowercase hexadecimal form, padded to 16 digits.
pub fn hex16(value : UInt64) -> String {
  let mut text = value.to_string(radix=16)
  while text.length() < 16 {
    text = "0" + text
  }
  text
}

///|
/// Convenience wrapper: hash a string and return the 16-digit lowercase hex lock.
pub fn hash_lock(text : String) -> String {
  hex16(fnv1a64_string(text))
}
