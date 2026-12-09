///|
/// Extract the name from a `test "name"` or `async test "name"` line.
/// A commented-out or quoted mention is not a declaration because the line
/// must start with one of the two test prefixes after trimming.
///
/// Escaped quotes and backslashes inside the name are decoded. A declaration
/// that does not close its string on the same line is rejected; multiline
/// test names are outside 0.3.
fn test_name_of_line(line : String) -> String? {
  let trimmed = line.trim().to_owned()
  let prefix_len = if trimmed.has_prefix("test \"") {
    6
  } else if trimmed.has_prefix("async test \"") {
    12
  } else {
    return None
  }
  let mut name = ""
  let mut escaped = false
  let mut closed = false
  let mut skip = prefix_len
  for ch in trimmed {
    if skip > 0 {
      skip -= 1
      continue
    }
    if escaped {
      match ch {
        'n' => name = name + "\n"
        't' => name = name + "\t"
        'r' => name = name + "\r"
        '"' => name = name + "\""
        '\\' => name = name + "\\"
        _ => name = name + ch.to_string()
      }
      escaped = false
    } else if ch == '\\' {
      escaped = true
    } else if ch == '"' {
      closed = true
      break
    } else {
      name = name + ch.to_string()
    }
  }
  if closed {
    Some(name)
  } else {
    None
  }
}

///|
/// Does the file declare a test with exactly this name?
fn has_test_declaration(text : String, name : String) -> Bool {
  for raw in text.split("\n") {
    match test_name_of_line(raw.to_owned()) {
      Some(actual) => if actual == name { return true }
      None => ()
    }
  }
  false
}

///|
/// Validate the `file::test_name` pointers in the evidence table.
///
/// 0.1 does not execute tests. It only checks that the file exists and that
/// the test name is declared in it; this catches stale links without running
/// the MoonBit test runner.
pub fn validate(project : @check.Project) -> Array[@diag.Diagnostic] {
  let diagnostics : Array[@diag.Diagnostic] = []
  for row in project.evidence {
    let parts : Array[String] = []
    for part in row.target.split("::") {
      parts.push(part.to_owned())
    }
    if parts.length() < 2 {
      // A path without `::` is a free-form target (docs, claim id, ...).
      continue
    }
    let path = parts[0].trim().to_owned()
    let test_name = parts[1].trim().to_owned()
    if path.length() == 0 || test_name.length() == 0 {
      diagnostics.push(
        @diag.error(
          "TARGET001",
          project.evidence_file,
          row.line,
          "evidence '\{row.case_id}' has an empty file or test name",
        ),
      )
      continue
    }
    if !@fs.path_exists(path) {
      diagnostics.push(
        @diag.error(
          "TARGET001",
          project.evidence_file,
          row.line,
          "evidence '\{row.case_id}' points to missing file '\{path}'",
        ),
      )
      continue
    }
    let text = Some(@fs.read_file_to_string(path)) catch {
      @fs.IOError(_) => None
    }
    match text {
      None =>
        diagnostics.push(
          @diag.error(
            "TARGET001",
            project.evidence_file,
            row.line,
            "evidence '\{row.case_id}' cannot read target file '\{path}'",
          ),
        )
      Some(text) =>
        if !has_test_declaration(text, test_name) {
          diagnostics.push(
            @diag.warning(
              "TARGET002",
              project.evidence_file,
              row.line,
              "evidence '\{row.case_id}' target '\{path}' does not declare test '\{test_name}'",
            ),
          )
        }
    }
  }
  diagnostics
}
