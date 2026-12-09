///|
/// Read a UTF-8 file, reporting the path on failure.
fn read_text(path : String) -> String? {
  Some(@fs.read_file_to_string(path)) catch {
    @fs.IOError(message) => {
      eprintln("specbit: cannot read \{path}: \{message}")
      None
    }
  }
}

///|
/// Read both documents and parse them once. The CLI and the runner share this
/// path so a file error is reported the same way in every command.
pub fn load(spec_path : String, evidence_path : String) -> @check.Project? {
  let spec_text = match read_text(spec_path) {
    Some(text) => text
    None => return None
  }
  let evidence_text = match read_text(evidence_path) {
    Some(text) => text
    None => return None
  }
  Some(@check.from_text(spec_text, evidence_text, spec_path, evidence_path))
}
