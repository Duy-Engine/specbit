# Project Agents.md Guide

This is a [MoonBit](https://docs.moonbitlang.com) project.

## specbit 项目规则（优先）

1. `spec/statements.tab` 是语义陈述的源；`docs/standard.md` 解释它，不定义第二份语义。
2. 每条 `active` 陈述必须有至少一条 `test`/`claim` 的 `pass` 证据；没有证据就标 `proposed` 或 `gap`。
3. 改 statement 文本必须重算 hash；改 hash 必须同步改证据和来源。
4. 检查器规则变更必须补负向测试；`tests/fixtures/broken/` 必须保持红。
5. 提交前跑：`moon check --deny-warn && moon test && moon run cmd/specbit -- check && moon run cmd/specbit -- run`。`run` 需要 native。
6. 文档只解释规范，不引入第二份语义；改规则必须同步文档和负向测试。

You can browse and install extra skills here:
<https://github.com/moonbitlang/skills>

## Project Structure

- MoonBit packages are organized per directory; each directory contains a
  `moon.pkg` file listing its dependencies. Each package has its files and
  blackbox test files (ending in `_test.mbt`) and whitebox test files (ending in
  `_wbtest.mbt`).

- In the toplevel directory, there is a `moon.mod` file listing module
  metadata.

## Coding convention

- MoonBit code is organized in block style, each block is separated by `///|`,
  the order of each block is irrelevant. In some refactorings, you can process
  block by block independently.

- Try to keep deprecated blocks in file called `deprecated.mbt` in each
  directory.

## Tooling

- `moon fmt` is used to format your code properly.

- `moon ide` provides project navigation helpers like `peek-def`, `outline`, and
  `find-references`. See $moonbit-agent-guide for details.

- `moon info` is used to update the generated interface of the package, each
  package has a generated interface file `.mbti`, it is a brief formal
  description of the package. If nothing in `.mbti` changes, this means your
  change does not bring the visible changes to the external package users, it is
  typically a safe refactoring.

- In the last step, run `moon info && moon fmt` to update the interface and
  format the code. Check the diffs of `.mbti` file to see if the changes are
  expected.

- Run `moon test` to check tests pass. MoonBit supports snapshot testing; when
  changes affect outputs, run `moon test --update` to refresh snapshots.

- Prefer `assert_eq` or `assert_true(pattern is Pattern(...))` for results that
  are stable or very unlikely to change. For snapshot tests that record
  structured debugging output, derive `Debug` and use `debug_inspect`, rather
  than deriving `Show` for debugging. For solid, well-defined results (e.g.
  scientific computations), prefer assertion tests. You can use
  `moon coverage analyze > uncovered.log` to see which parts of your code are
  not covered by tests.
