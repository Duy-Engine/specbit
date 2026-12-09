///|
/// The observable outcome of one `moon test` invocation.
#derive(Eq, Debug)
pub(all) enum Outcome {
  Passed
  Failed
  NoTests
  Many
  Unknown
}

///|
/// Classify the stdout of `moon test`. The counts are the stable part of the
/// output; ANSI decoration is not part of the match.
pub fn classify(stdout : String) -> Outcome {
  if stdout.contains("Total tests: 0") {
    Outcome::NoTests
  } else if stdout.contains("Total tests: 1, passed: 1, failed: 0") {
    Outcome::Passed
  } else if stdout.contains("Total tests: 1") && stdout.contains("failed: 1") {
    Outcome::Failed
  } else if stdout.contains("Total tests: ") {
    Outcome::Many
  } else {
    Outcome::Unknown
  }
}

///|
/// Does the outcome match the evidence row's expected result?
pub fn matches(expected_pass : Bool, outcome : Outcome) -> Bool {
  if expected_pass {
    outcome is Outcome::Passed
  } else {
    outcome is Outcome::Failed
  }
}

///|
/// Human-readable outcome label.
pub fn label(outcome : Outcome) -> String {
  match outcome {
    Outcome::Passed => "passed"
    Outcome::Failed => "failed"
    Outcome::NoTests => "no tests"
    Outcome::Many => "multiple tests"
    Outcome::Unknown => "unknown"
  }
}
