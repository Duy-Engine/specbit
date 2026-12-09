///|
/// Version reported by the CLI and the library facade.
pub const VERSION : String = "0.3.0"

///|
/// Default statement table, relative to the project root.
pub const DEFAULT_SPEC : String = "spec/statements.tab"

///|
/// Default evidence table, relative to the project root.
pub const DEFAULT_EVIDENCE : String = "evidence/expect.tsv"

///|
/// CLI usage text.
pub fn usage() -> String {
  "specbit \{VERSION} — spec-as-code and evidence gate for MoonBit\n\n" +
  "Usage:\n" +
  "  specbit check  [--spec PATH] [--evidence PATH]\n" +
  "  specbit report [--spec PATH] [--evidence PATH] [--format md|json|html]\n" +
  "  specbit run    [--spec PATH] [--evidence PATH] [--target native|wasm-gc] [--differential] [--dry-run]\n" +
  "  specbit hash TEXT...\n" +
  "  specbit version\n\n" +
  "Defaults:\n" +
  "  --spec     \{DEFAULT_SPEC}\n" +
  "  --evidence \{DEFAULT_EVIDENCE}\n" +
  "  --format   md\n"
}

///|
/// Does the argument list ask for help? Handled once in `run`, so every
/// subcommand gets the same `-h` / `--help` behavior.
fn wants_help(args : Array[String]) -> Bool {
  for arg in args {
    if arg == "-h" || arg == "--help" {
      return true
    }
  }
  false
}

///|
/// Parse `--spec` and `--evidence` from args starting at `start`.
/// Returns `None` on a malformed option list.
fn parse_paths(args : Array[String], start : Int32) -> (String, String)? {
  let mut spec_path = DEFAULT_SPEC
  let mut evidence_path = DEFAULT_EVIDENCE
  let mut i = start
  while i < args.length() {
    match args[i] {
      "--spec" =>
        if i + 1 < args.length() {
          spec_path = args[i + 1]
          i += 2
        } else {
          eprintln("specbit: --spec needs a path")
          return None
        }
      "--evidence" =>
        if i + 1 < args.length() {
          evidence_path = args[i + 1]
          i += 2
        } else {
          eprintln("specbit: --evidence needs a path")
          return None
        }
      option => {
        eprintln("specbit: unknown option '\{option}'")
        eprintln(usage())
        return None
      }
    }
  }
  Some((spec_path, evidence_path))
}

///|
/// Run the pure spec/evidence gate and the target pointer check.
fn diagnostics_for(project : @check.Project) -> Array[@diag.Diagnostic] {
  let diagnostics = @check.check(project)
  for diagnostic in @target.validate(project) {
    diagnostics.push(diagnostic)
  }
  diagnostics
}

///|
/// `specbit check`: run the gate. Returns 1 when any error is reported.
fn run_check(args : Array[String]) -> Int32 {
  let paths = match parse_paths(args, 1) {
    Some(paths) => paths
    None => return 2
  }
  let (spec_path, evidence_path) = paths
  let project = match @project.load(spec_path, evidence_path) {
    Some(project) => project
    None => return 2
  }
  let diagnostics = diagnostics_for(project)
  println("specbit \{VERSION}")
  println("spec: \{spec_path} (\{project.statements.length()} statements)")
  println("evidence: \{evidence_path} (\{project.evidence.length()} rows)")
  for diagnostic in diagnostics {
    @diag.print(diagnostic)
  }
  let errors = @check.error_count(diagnostics)
  let warnings = @check.warning_count(diagnostics)
  println("")
  println(
    "\{project.statements.length()} statements, \{project.evidence.length()} evidence rows, \{errors} errors, \{warnings} warnings",
  )
  if errors > 0 {
    1
  } else {
    0
  }
}

///|
/// `specbit report`: render a Markdown or JSON report.
fn run_report(args : Array[String]) -> Int32 {
  let mut spec_path = DEFAULT_SPEC
  let mut evidence_path = DEFAULT_EVIDENCE
  let mut format = "md"
  let mut i = 1
  while i < args.length() {
    match args[i] {
      "--spec" =>
        if i + 1 < args.length() {
          spec_path = args[i + 1]
          i += 2
        } else {
          eprintln("specbit: --spec needs a path")
          return 2
        }
      "--evidence" =>
        if i + 1 < args.length() {
          evidence_path = args[i + 1]
          i += 2
        } else {
          eprintln("specbit: --evidence needs a path")
          return 2
        }
      "--format" =>
        if i + 1 < args.length() {
          format = args[i + 1]
          i += 2
        } else {
          eprintln("specbit: --format needs md, json or html")
          return 2
        }
      option => {
        eprintln("specbit: unknown option '\{option}'")
        eprintln(usage())
        return 2
      }
    }
  }
  let project = match @project.load(spec_path, evidence_path) {
    Some(project) => project
    None => return 2
  }
  let diagnostics = diagnostics_for(project)
  match format {
    "md" => println(@report.markdown(project, diagnostics))
    "json" => println(@report.json_summary(project, diagnostics))
    "html" => println(@report.html(project, diagnostics))
    _ => {
      eprintln("specbit: unknown format '\{format}' (expected md|json|html)")
      return 2
    }
  }
  0
}

///|
/// `specbit hash`: print the FNV-1a 64 lock for the joined arguments.
fn run_hash(args : Array[String]) -> Int32 {
  if args.length() < 2 {
    eprintln("specbit: hash needs text")
    return 2
  }
  let mut text = ""
  for i in 1..<args.length() {
    if i > 1 {
      text = text + " "
    }
    text = text + args[i]
  }
  println(@fnv.hash_lock(text))
  0
}

///|
/// Entry point used by the executable. `args` does not include the program name.
pub fn run(args : Array[String]) -> Int32 {
  if args.length() == 0 {
    eprintln(usage())
    return 2
  }
  if wants_help(args) {
    println(usage())
    return 0
  }
  match args[0] {
    "check" => run_check(args)
    "report" => run_report(args)
    "hash" => run_hash(args)
    "version" | "--version" | "-V" => {
      println("specbit \{VERSION}")
      0
    }
    "help" => {
      println(usage())
      0
    }
    command => {
      eprintln("specbit: unknown command '\{command}'")
      eprintln(usage())
      2
    }
  }
}
