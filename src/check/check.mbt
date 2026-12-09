///|
/// A parsed spec + evidence pair, ready for the gate.
#derive(Debug)
pub(all) struct Project {
  spec_file : String
  evidence_file : String
  statements : Array[@spec.Statement]
  evidence : Array[@evidence.Evidence]
  spec_issues : Array[@diag.Issue]
  evidence_issues : Array[@diag.Issue]
}

///|
/// Parse both documents without throwing. Malformed rows become diagnostics.
pub fn from_text(
  spec_text : String,
  evidence_text : String,
  spec_file : String,
  evidence_file : String,
) -> Project {
  let parsed_spec = @spec.parse(spec_text)
  let parsed_evidence = @evidence.parse(evidence_text)
  {
    spec_file,
    evidence_file,
    statements: parsed_spec.statements,
    evidence: parsed_evidence.evidence,
    spec_issues: parsed_spec.issues,
    evidence_issues: parsed_evidence.issues,
  }
}

///|
/// A statement is "active evidence" when it is a test or claim.
fn is_active_kind(kind : @evidence.EvidenceKind) -> Bool {
  match kind {
    @evidence.EvidenceKind::Test | @evidence.EvidenceKind::Claim => true
    @evidence.EvidenceKind::Proposal | @evidence.EvidenceKind::Negative => false
  }
}

///|
/// Number of evidence rows linked to a statement.
pub fn evidence_count(
  evidence : Array[@evidence.Evidence],
  statement_id : String,
) -> Int32 {
  let mut count = 0
  for row in evidence {
    if row.statement_id is Some(id) && id == statement_id {
      count += 1
    }
  }
  count
}

///|
/// Does the statement have at least one passing test/claim?
pub fn has_positive_evidence(
  evidence : Array[@evidence.Evidence],
  statement_id : String,
) -> Bool {
  for row in evidence {
    if row.statement_id is Some(id) &&
      id == statement_id &&
      is_active_kind(row.kind) &&
      row.expected is @evidence.Expected::Pass {
      return true
    }
  }
  false
}

///|
/// Does the statement have at least one proposal?
pub fn has_proposal(
  evidence : Array[@evidence.Evidence],
  statement_id : String,
) -> Bool {
  for row in evidence {
    if row.statement_id is Some(id) &&
      id == statement_id &&
      row.kind is @evidence.EvidenceKind::Proposal {
      return true
    }
  }
  false
}

///|
/// Does the statement have any test/claim evidence (positive or negative)?
pub fn has_active_evidence(
  evidence : Array[@evidence.Evidence],
  statement_id : String,
) -> Bool {
  for row in evidence {
    if row.statement_id is Some(id) &&
      id == statement_id &&
      is_active_kind(row.kind) {
      return true
    }
  }
  false
}

///|
/// Does the statement have a negative control?
pub fn has_negative_control(
  evidence : Array[@evidence.Evidence],
  statement_id : String,
) -> Bool {
  for row in evidence {
    if row.statement_id is Some(id) &&
      id == statement_id &&
      row.kind is @evidence.EvidenceKind::Negative {
      return true
    }
  }
  false
}

///|
/// Check a project against the specbit standard. Returns diagnostics only;
/// it does not run the tests named by the evidence rows.
pub fn check(project : Project) -> Array[@diag.Diagnostic] {
  let diagnostics : Array[@diag.Diagnostic] = []
  // Parse issues first: a malformed row is not silently dropped.
  for issue in project.spec_issues {
    diagnostics.push(
      @diag.error(
        "PARSE001",
        project.spec_file,
        issue.line,
        "malformed statement row: \{issue.message}",
      ),
    )
  }
  for issue in project.evidence_issues {
    diagnostics.push(
      @diag.error(
        "PARSE002",
        project.evidence_file,
        issue.line,
        "malformed evidence row: \{issue.message}",
      ),
    )
  }
  // Statement-level checks.
  for i in 0..<project.statements.length() {
    let statement = project.statements[i]
    if statement.id.length() == 0 {
      diagnostics.push(
        @diag.error(
          "SPEC002",
          project.spec_file,
          statement.line,
          "statement id is empty",
        ),
      )
    }
    if statement.statement.length() == 0 {
      diagnostics.push(
        @diag.error(
          "SPEC003",
          project.spec_file,
          statement.line,
          "statement '\{statement.id}' has empty text",
        ),
      )
    }
    if statement.version.length() == 0 {
      diagnostics.push(
        @diag.error(
          "SPEC004",
          project.spec_file,
          statement.line,
          "statement '\{statement.id}' has empty version",
        ),
      )
    }
    if !@spec.hash_matches(statement) {
      diagnostics.push(
        @diag.error(
          "SPEC005",
          project.spec_file,
          statement.line,
          "statement '\{statement.id}' hash mismatch: expected \{@fnv.hash_lock(statement.statement)}, got \{statement.statement_hash}",
        ),
      )
    }
    if statement.source.length() == 0 || statement.source == "-" {
      diagnostics.push(
        @diag.warning(
          "SPEC011",
          project.spec_file,
          statement.line,
          "statement '\{statement.id}' has no source",
        ),
      )
    }
    // Duplicate ids: report every occurrence after the first.
    let mut first_occurrence = true
    for j in 0..<i {
      if project.statements[j].id == statement.id {
        first_occurrence = false
      }
    }
    if !first_occurrence {
      diagnostics.push(
        @diag.error(
          "SPEC001",
          project.spec_file,
          statement.line,
          "duplicate statement id '\{statement.id}'",
        ),
      )
    }
    match statement.status {
      @spec.Status::Active =>
        if !has_positive_evidence(project.evidence, statement.id) {
          diagnostics.push(
            @diag.error(
              "SPEC006",
              project.spec_file,
              statement.line,
              "active statement '\{statement.id}' has no passing test/claim evidence",
            ),
          )
        }
      @spec.Status::Proposed => {
        if !has_proposal(project.evidence, statement.id) {
          diagnostics.push(
            @diag.error(
              "SPEC007",
              project.spec_file,
              statement.line,
              "proposed statement '\{statement.id}' has no proposal evidence",
            ),
          )
        }
        if has_active_evidence(project.evidence, statement.id) {
          diagnostics.push(
            @diag.error(
              "SPEC008",
              project.spec_file,
              statement.line,
              "proposed statement '\{statement.id}' must not have test/claim evidence",
            ),
          )
        }
      }
      @spec.Status::Gap => {
        if statement.note.length() == 0 || statement.note == "-" {
          diagnostics.push(
            @diag.error(
              "SPEC009",
              project.spec_file,
              statement.line,
              "gap '\{statement.id}' must carry a note explaining the gap",
            ),
          )
        }
        if has_active_evidence(project.evidence, statement.id) {
          diagnostics.push(
            @diag.error(
              "SPEC010",
              project.spec_file,
              statement.line,
              "gap '\{statement.id}' must not have test/claim evidence",
            ),
          )
        }
      }
    }
  }
  // Evidence-level checks.
  for i in 0..<project.evidence.length() {
    let row = project.evidence[i]
    if row.case_id.length() == 0 {
      diagnostics.push(
        @diag.error(
          "EVID001",
          project.evidence_file,
          row.line,
          "evidence case id is empty",
        ),
      )
    }
    // Duplicate case ids: report every occurrence after the first.
    let mut first_occurrence = true
    for j in 0..<i {
      if project.evidence[j].case_id == row.case_id {
        first_occurrence = false
      }
    }
    if !first_occurrence {
      diagnostics.push(
        @diag.error(
          "EVID001",
          project.evidence_file,
          row.line,
          "duplicate evidence case id '\{row.case_id}'",
        ),
      )
    }
    if row.target.length() == 0 {
      diagnostics.push(
        @diag.error(
          "EVID003",
          project.evidence_file,
          row.line,
          "evidence '\{row.case_id}' has an empty target",
        ),
      )
    }
    if row.provenance.length() == 0 {
      diagnostics.push(
        @diag.error(
          "EVID004",
          project.evidence_file,
          row.line,
          "evidence '\{row.case_id}' has an empty provenance",
        ),
      )
    }
    match row.statement_id {
      None =>
        diagnostics.push(
          @diag.warning(
            "EVID007",
            project.evidence_file,
            row.line,
            "evidence '\{row.case_id}' is not linked to a statement",
          ),
        )
      Some(id) =>
        match @spec.find(project.statements, id) {
          None =>
            diagnostics.push(
              @diag.error(
                "EVID002",
                project.evidence_file,
                row.line,
                "evidence '\{row.case_id}' points to unknown statement '\{id}'",
              ),
            )
          Some(_) => ()
        }
    }
    if is_active_kind(row.kind) && row.provenance.has_prefix("ai-") {
      diagnostics.push(
        @diag.error(
          "EVID005",
          project.evidence_file,
          row.line,
          "evidence '\{row.case_id}': ai-* provenance cannot gate an active statement",
        ),
      )
    }
    if row.kind is @evidence.EvidenceKind::Claim {
      match row.statement_id {
        Some(id) =>
          if !has_negative_control(project.evidence, id) {
            diagnostics.push(
              @diag.error(
                "EVID009",
                project.evidence_file,
                row.line,
                "claim '\{row.case_id}' has no negative control for statement '\{id}'",
              ),
            )
          }
        None => ()
      }
    }
    if row.kind is @evidence.EvidenceKind::Proposal &&
      !row.provenance.has_prefix("ai-") {
      diagnostics.push(
        @diag.error(
          "EVID006",
          project.evidence_file,
          row.line,
          "evidence '\{row.case_id}': proposal evidence must use ai-* provenance",
        ),
      )
    }
    if row.expected is @evidence.Expected::Fail &&
      !(row.kind is @evidence.EvidenceKind::Negative) {
      diagnostics.push(
        @diag.warning(
          "EVID008",
          project.evidence_file,
          row.line,
          "evidence '\{row.case_id}': expected=fail should use kind=negative",
        ),
      )
    }
  }
  diagnostics
}

///|
/// Count diagnostics of one severity. The two public counters share this.
fn count_severity(
  diagnostics : Array[@diag.Diagnostic],
  severity : @diag.Severity,
) -> Int32 {
  let mut count = 0
  for diagnostic in diagnostics {
    if diagnostic.severity == severity {
      count += 1
    }
  }
  count
}

///|
/// Count errors in a diagnostic list.
pub fn error_count(diagnostics : Array[@diag.Diagnostic]) -> Int32 {
  count_severity(diagnostics, @diag.Severity::Error)
}

///|
/// Count warnings in a diagnostic list.
pub fn warning_count(diagnostics : Array[@diag.Diagnostic]) -> Int32 {
  count_severity(diagnostics, @diag.Severity::Warning)
}
