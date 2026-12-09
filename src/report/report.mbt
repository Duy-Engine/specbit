///|
/// Escape a value for a Markdown table cell.
fn md_escape(text : String) -> String {
  text
  .replace(old="|", new="\\|")
  .replace(old="\n", new=" ")
  .replace(old="\r", new=" ")
}

///|
/// Evidence kind label for the report.
fn kind_label(kind : @evidence.EvidenceKind) -> String {
  match kind {
    @evidence.EvidenceKind::Test => "test"
    @evidence.EvidenceKind::Claim => "claim"
    @evidence.EvidenceKind::Proposal => "proposal"
    @evidence.EvidenceKind::Negative => "negative"
  }
}

///|
/// Counts shared by the Markdown and JSON reports.
#derive(Debug)
pub(all) struct Summary {
  statements : Int32
  active : Int32
  proposed : Int32
  gaps : Int32
  evidence : Int32
  active_covered : Int32
}

///|
/// Compute the report counts once. Both renderers must use this function.
pub fn summary(project : @check.Project) -> Summary {
  let mut active = 0
  let mut proposed = 0
  let mut gaps = 0
  let mut active_covered = 0
  for statement in project.statements {
    match statement.status {
      @spec.Status::Active => {
        active += 1
        if @check.has_positive_evidence(project.evidence, statement.id) {
          active_covered += 1
        }
      }
      @spec.Status::Proposed => proposed += 1
      @spec.Status::Gap => gaps += 1
    }
  }
  {
    statements: project.statements.length(),
    active,
    proposed,
    gaps,
    evidence: project.evidence.length(),
    active_covered,
  }
}

///|
/// Escape a value for HTML text or an attribute.
fn html_escape(text : String) -> String {
  text
  .replace(old="&", new="&amp;")
  .replace(old="<", new="&lt;")
  .replace(old=">", new="&gt;")
  .replace(old="\"", new="&quot;")
  .replace(old="'", new="&#39;")
}

///|
/// Render a self-contained HTML report. No network, no JavaScript.
pub fn html(
  project : @check.Project,
  diagnostics : Array[@diag.Diagnostic],
) -> String {
  let stats = summary(project)
  let errors = @check.error_count(diagnostics)
  let warnings = @check.warning_count(diagnostics)
  let mut out = "<!doctype html>\n<html lang=\"zh\">\n<head>\n"
  out = out + "<meta charset=\"utf-8\">\n"
  out = out +
    "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n"
  out = out + "<title>specbit report</title>\n"
  out = out +
    "<style>\n" +
    "body{font-family:ui-sans-serif,system-ui,-apple-system,\"Segoe UI\",sans-serif;max-width:1100px;margin:2rem auto;padding:0 1rem;color:#1f2937;line-height:1.55}\n" +
    "h1{margin:0 0 .25rem;font-size:1.8rem}h2{margin-top:2rem;border-bottom:1px solid #e5e7eb;padding-bottom:.35rem}\n" +
    ".sub{color:#6b7280;margin:0 0 1.5rem}.cards{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:1rem}\n" +
    ".card{border:1px solid #e5e7eb;border-radius:.6rem;padding:.9rem 1rem;background:#fff}.num{font-size:1.6rem;font-weight:700}\n" +
    ".label{color:#6b7280;font-size:.85rem}table{width:100%;border-collapse:collapse;margin-top:.6rem;font-size:.92rem}\n" +
    "th,td{text-align:left;padding:.5rem .6rem;border-bottom:1px solid #e5e7eb;vertical-align:top}th{background:#f9fafb;font-weight:600}\n" +
    "tr:nth-child(even) td{background:#fcfcfd}.err{color:#b91c1c;font-weight:600}.warn{color:#b45309;font-weight:600}.ok{color:#047857;font-weight:600}\n" +
    "code{background:#f3f4f6;border-radius:.25rem;padding:.1rem .3rem;font-size:.88em}.empty{color:#6b7280;font-style:italic}\n" +
    "</style>\n</head>\n<body>\n"
  out = out + "<h1>specbit report</h1>\n"
  out = out +
    "<p class=\"sub\">Spec-as-code gate. Statements are the source; evidence is what keeps them honest.</p>\n"
  out = out + "<section class=\"cards\">\n"
  out = out + card("statements", stats.statements)
  out = out + card("active", stats.active)
  out = out + card("evidence", stats.evidence)
  out = out +
    card_text("active coverage", "\{stats.active_covered}/\{stats.active}")
  out = out + card("errors", errors)
  out = out + card("warnings", warnings)
  out = out + "</section>\n"
  out = out + "<h2>Active statements</h2>\n"
  if stats.active == 0 {
    out = out + "<p class=\"empty\">No active statements.</p>\n"
  } else {
    out = out +
      "<table><thead><tr><th>id</th><th>statement</th><th>evidence</th><th>covered</th></tr></thead><tbody>\n"
    for statement in project.statements {
      if statement.status is @spec.Status::Active {
        let count = @check.evidence_count(project.evidence, statement.id)
        let covered = if @check.has_positive_evidence(
            project.evidence,
            statement.id,
          ) {
          "<span class=\"ok\">yes</span>"
        } else {
          "<span class=\"err\">no</span>"
        }
        out = out +
          "<tr><td><code>\{html_escape(statement.id)}</code></td><td>\{html_escape(statement.statement)}</td><td>\{count}</td><td>\{covered}</td></tr>\n"
      }
    }
    out = out + "</tbody></table>\n"
  }
  out = out + "<h2>Gaps</h2>\n"
  if stats.gaps == 0 {
    out = out + "<p class=\"empty\">No gaps recorded.</p>\n"
  } else {
    out = out +
      "<table><thead><tr><th>id</th><th>statement</th><th>note</th></tr></thead><tbody>\n"
    for statement in project.statements {
      if statement.status is @spec.Status::Gap {
        out = out +
          "<tr><td><code>\{html_escape(statement.id)}</code></td><td>\{html_escape(statement.statement)}</td><td>\{html_escape(statement.note)}</td></tr>\n"
      }
    }
    out = out + "</tbody></table>\n"
  }
  out = out + "<h2>Diagnostics</h2>\n"
  if diagnostics.length() == 0 {
    out = out + "<p class=\"empty\">No diagnostics.</p>\n"
  } else {
    out = out +
      "<table><thead><tr><th>severity</th><th>code</th><th>location</th><th>message</th></tr></thead><tbody>\n"
    for diagnostic in diagnostics {
      let severity = @diag.severity_label(diagnostic.severity)
      let class = if diagnostic.severity is @diag.Severity::Error {
        "err"
      } else {
        "warn"
      }
      out = out +
        "<tr><td class=\"\{class}\">\{severity}</td><td><code>\{html_escape(diagnostic.code)}</code></td><td>\{html_escape(diagnostic.file)}:\{diagnostic.line}</td><td>\{html_escape(diagnostic.message)}</td></tr>\n"
    }
    out = out + "</tbody></table>\n"
  }
  out = out + "<h2>Evidence</h2>\n"
  if project.evidence.length() == 0 {
    out = out + "<p class=\"empty\">No evidence rows.</p>\n"
  } else {
    out = out +
      "<table><thead><tr><th>case</th><th>kind</th><th>statement</th><th>expected</th><th>provenance</th></tr></thead><tbody>\n"
    for row in project.evidence {
      let statement_id = match row.statement_id {
        Some(id) => id
        None => "-"
      }
      let expected = match row.expected {
        @evidence.Expected::Pass => "pass"
        @evidence.Expected::Fail => "fail"
      }
      out = out +
        "<tr><td><code>\{html_escape(row.case_id)}</code></td><td>\{kind_label(row.kind)}</td><td>\{html_escape(statement_id)}</td><td>\{expected}</td><td>\{html_escape(row.provenance)}</td></tr>\n"
    }
    out = out + "</tbody></table>\n"
  }
  out = out + "</body>\n</html>\n"
  out
}

///|
/// Render a card in the HTML summary.
fn card(label : String, value : Int32) -> String {
  "<div class=\"card\"><div class=\"num\">\{value}</div><div class=\"label\">\{label}</div></div>\n"
}

///|
/// Render a card with a string value (e.g. `10/10`).
fn card_text(label : String, value : String) -> String {
  "<div class=\"card\"><div class=\"num\">\{value}</div><div class=\"label\">\{label}</div></div>\n"
}

///|
/// Render a compact machine-readable summary. Intended for CI, not for humans.
pub fn json_summary(
  project : @check.Project,
  diagnostics : Array[@diag.Diagnostic],
) -> String {
  let stats = summary(project)
  let mut out = "{\"statements\":\{stats.statements}"
  out = out + ",\"active\":\{stats.active}"
  out = out + ",\"proposed\":\{stats.proposed}"
  out = out + ",\"gaps\":\{stats.gaps}"
  out = out + ",\"evidence\":\{stats.evidence}"
  out = out + ",\"active_covered\":\{stats.active_covered}"
  out = out + ",\"errors\":\{@check.error_count(diagnostics)}"
  out = out + ",\"warnings\":\{@check.warning_count(diagnostics)}"
  out = out + ",\"codes\":["
  for i in 0..<diagnostics.length() {
    if i > 0 {
      out = out + ","
    }
    out = out + "\"" + diagnostics[i].code + "\""
  }
  out = out + "]}"
  out
}

///|
/// Render a Markdown report for a project and its diagnostics.
pub fn markdown(
  project : @check.Project,
  diagnostics : Array[@diag.Diagnostic],
) -> String {
  let stats = summary(project)
  let errors = @check.error_count(diagnostics)
  let warnings = @check.warning_count(diagnostics)
  let mut out = "# specbit report\n\n"
  out = out +
    "> Spec-as-code gate. Statements are the source; evidence is what keeps them honest.\n\n"
  out = out + "## Summary\n\n"
  out = out + "| metric | value |\n"
  out = out + "|---|---:|\n"
  out = out + "| statements | \{stats.statements} |\n"
  out = out + "| active | \{stats.active} |\n"
  out = out + "| proposed | \{stats.proposed} |\n"
  out = out + "| gaps | \{stats.gaps} |\n"
  out = out + "| evidence rows | \{stats.evidence} |\n"
  out = out + "| active coverage | \{stats.active_covered}/\{stats.active} |\n"
  out = out + "| errors | \{errors} |\n"
  out = out + "| warnings | \{warnings} |\n\n"
  out = out + "## Active statements\n\n"
  if stats.active == 0 {
    out = out + "_No active statements._\n\n"
  } else {
    out = out + "| id | statement | evidence | covered |\n"
    out = out + "|---|---|---:|---|\n"
    for statement in project.statements {
      if statement.status is @spec.Status::Active {
        let count = @check.evidence_count(project.evidence, statement.id)
        let covered = if @check.has_positive_evidence(
            project.evidence,
            statement.id,
          ) {
          "yes"
        } else {
          "no"
        }
        out = out +
          "| \{statement.id} | \{md_escape(statement.statement)} | \{count} | \{covered} |\n"
      }
    }
    out = out + "\n"
  }
  out = out + "## Gaps\n\n"
  if stats.gaps == 0 {
    out = out + "_No gaps recorded._\n\n"
  } else {
    out = out + "| id | statement | note |\n"
    out = out + "|---|---|---|\n"
    for statement in project.statements {
      if statement.status is @spec.Status::Gap {
        out = out +
          "| \{statement.id} | \{md_escape(statement.statement)} | \{md_escape(statement.note)} |\n"
      }
    }
    out = out + "\n"
  }
  out = out + "## Diagnostics\n\n"
  if diagnostics.length() == 0 {
    out = out + "_No diagnostics._\n\n"
  } else {
    out = out + "| severity | code | location | message |\n"
    out = out + "|---|---|---|---|\n"
    for diagnostic in diagnostics {
      out = out +
        "| \{@diag.severity_label(diagnostic.severity)} | \{diagnostic.code} | \{diagnostic.file}:\{diagnostic.line} | \{md_escape(diagnostic.message)} |\n"
    }
    out = out + "\n"
  }
  out = out + "## Evidence\n\n"
  if project.evidence.length() == 0 {
    out = out + "_No evidence rows._\n\n"
  } else {
    out = out + "| case | kind | statement | expected | provenance |\n"
    out = out + "|---|---|---|---|---|\n"
    for row in project.evidence {
      let statement_id = match row.statement_id {
        Some(id) => id
        None => "-"
      }
      let expected = match row.expected {
        @evidence.Expected::Pass => "pass"
        @evidence.Expected::Fail => "fail"
      }
      out = out +
        "| \{row.case_id} | \{kind_label(row.kind)} | \{statement_id} | \{expected} | \{md_escape(row.provenance)} |\n"
    }
    out = out + "\n"
  }
  out
}
