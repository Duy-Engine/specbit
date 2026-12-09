///|
/// Trim with the default whitespace set and return an owned String.
///
/// `String::trim` returns a view; parsers need owned fields, so this is the
/// one place that decides to allocate.
pub fn trim_owned(text : String) -> String {
  text.trim().to_owned()
}

///|
/// Strip a trailing carriage return so CRLF files parse the same as LF files.
pub fn strip_cr(line : String) -> String {
  line.replace(old="\r", new="")
}

///|
/// Split a TSV line into owned strings.
pub fn split_tabs(line : String) -> Array[String] {
  let parts : Array[String] = []
  for part in line.split("\t") {
    parts.push(part.to_owned())
  }
  parts
}

///|
/// Is this line a comment or blank? Used by both parsers to skip headers.
pub fn is_skippable(line : String) -> Bool {
  let trimmed = line.trim()
  trimmed.length() == 0 || trimmed.has_prefix("#")
}
