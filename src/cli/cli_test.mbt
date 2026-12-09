///|
test "version command returns 0" {
  assert_eq(@cli.run(["version"]), 0)
}

///|
test "check --help returns 0" {
  assert_eq(@cli.run(["check", "--help"]), 0)
}

///|
test "CLI version matches moon.mod" {
  let manifest = @fs.read_file_to_string("moon.mod")
  assert_true(manifest.contains("version = \"\{@cli.VERSION}\""))
}

///|
test "unknown command returns 2" {
  assert_eq(@cli.run(["bogus"]), 2)
}

///|
test "seed spec passes the gate" {
  assert_eq(@cli.run(["check"]), 0)
}

///|
test "broken fixture fails the gate" {
  let code = @cli.run([
    "check", "--spec", "tests/fixtures/broken/statements.tab", "--evidence", "tests/fixtures/broken/expect.tsv",
  ])
  assert_eq(code, 1)
}
