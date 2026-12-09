///|
/// `specbit run`: execute the tests named by evidence rows.
#cfg(target="native")
pub async fn run(args : Array[String]) -> Int32 {
  let mut spec_path = @cli.DEFAULT_SPEC
  let mut evidence_path = @cli.DEFAULT_EVIDENCE
  let mut target = "native"
  let mut differential = false
  let mut dry_run = false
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
      "--target" =>
        if i + 1 < args.length() {
          target = args[i + 1]
          i += 2
        } else {
          eprintln("specbit: --target needs a value")
          return 2
        }
      "--differential" => {
        differential = true
        i += 1
      }
      "--dry-run" => {
        dry_run = true
        i += 1
      }
      "-h" | "--help" => {
        println(@cli.usage())
        return 0
      }
      option => {
        eprintln("specbit: unknown option '\{option}'")
        eprintln(@cli.usage())
        return 2
      }
    }
  }
  let project = match @project.load(spec_path, evidence_path) {
    Some(project) => project
    None => return 2
  }
  let diagnostics = @check.check(project)
  for diagnostic in @target.validate(project) {
    diagnostics.push(diagnostic)
  }
  for diagnostic in diagnostics {
    @diag.print(diagnostic)
  }
  if @check.error_count(diagnostics) > 0 {
    println("")
    println("specbit run: gate has errors; nothing executed")
    return 1
  }
  let cases = plan(project)
  println("specbit run \{@cli.VERSION}")
  println("spec: \{spec_path}")
  println("evidence: \{evidence_path}")
  if differential {
    println("targets: native + wasm-gc")
  } else {
    println("target: \{target}")
  }
  println("")
  println("case\ttarget\texpected\tactual\tverdict")
  let mut passed = 0
  let mut failed = 0
  let mut skipped = 0
  let mut planned = 0
  for run_case in cases {
    if run_case.kind is RunKind::Skip {
      println("\{run_case.case_id}\t-\t-\t-\tskip (\{run_case.reason})")
      skipped += 1
      continue
    }
    let targets : Array[String] = if differential {
      ["native", "wasm-gc"]
    } else {
      [target]
    }
    let mut case_ok = true
    for current_target in targets {
      let command_args : Array[String] = ["test", "--target", current_target]
      if run_case.kind is RunKind::Negative {
        command_args.push("--include-skipped")
      }
      command_args.push("-f")
      command_args.push(run_case.test_name)
      command_args.push(run_case.path)
      let mut command = "moon"
      for arg in command_args {
        command = command + " " + arg
      }
      if dry_run {
        println(
          "\{run_case.case_id}\t\{current_target}\t-\t-\t[dry-run] \{command}",
        )
        planned += 1
        continue
      }
      let result = Some(
        @process.run("moon", command_args, stdout=Collect, stderr=Collect),
      ) catch {
        error => {
          eprintln("specbit: cannot run \{command}: \{error.to_string()}")
          case_ok = false
          None
        }
      }
      match result {
        None => ()
        Some(result) => {
          let stdout = result.stdout_text() catch { _ => "" }
          let stderr = result.stderr_text() catch { _ => "" }
          let outcome = classify(stdout)
          let ok = matches(run_case.expected_pass, outcome)
          if !ok {
            case_ok = false
          }
          let expected = if run_case.expected_pass { "pass" } else { "fail" }
          let verdict = if ok { "ok" } else { "FAIL" }
          println(
            "\{run_case.case_id}\t\{current_target}\t\{expected}\t\{label(outcome)}\t\{verdict}",
          )
          if !ok {
            println("  stdout: \{stdout}")
            println("  stderr: \{stderr}")
          }
        }
      }
    }
    if dry_run {
      continue
    }
    if case_ok {
      passed += 1
    } else {
      failed += 1
    }
  }
  println("")
  if dry_run {
    println("\{planned} commands planned, \{skipped} skipped")
    0
  } else {
    println("\{passed} passed, \{failed} failed, \{skipped} skipped")
    if failed > 0 {
      1
    } else {
      0
    }
  }
}
