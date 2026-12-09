# specbit

> 一个实验性的 MoonBit 规范/证据工具：用文本锁和证据表记录语义陈述。

**Experimental spec/evidence tool for MoonBit.**  
个人实验项目，不是 MoonBit 官方项目；格式和 API 可能变化，不保证生产可用。

---

## 为什么做这个

MoonBit 的文档和测试在快速变化。这个项目尝试把“一条陈述对应哪些证据”写成可检查的文件；它不试图替代文档、测试或官方规范。

`specbit` 目前包含这些文件和命令：

| 文件 | 作用 |
|---|---|
| `spec/statements.tab` | 可机读的语义陈述登记表：`id / statement / hash / version / status / source / note` |
| `evidence/expect.tsv` | 证据表：`case / kind / target / statement_id / provenance / expected / note` |
| `specbit check` | 校验 hash、状态、证据链接、AI 提案边界；有 error 就退出 1 |
| `specbit report` | 输出 Markdown / JSON / HTML 报告 |
| `specbit hash` | 计算一条陈述的 FNV-1a 64 文本锁 |

它不判断“实现对不对”——那是测试/claim 的职责。  
它尝试检查的是：规范和证据有没有指同一件事，状态和证据类型有没有混层，改动有没有绕过锁。

---

## 30 秒上手

```bash
moon test
moon run cmd/specbit -- check
moon run cmd/specbit -- report
moon run cmd/specbit -- report --format html
moon run cmd/specbit -- run
moon run cmd/specbit -- run --differential
moon run cmd/specbit -- run --dry-run
moon run cmd/specbit -- hash "String::length() returns UTF-16 code units."
```

`check` 的示例输出（以实际运行为准）：

```text
specbit 0.3.0
spec: spec/statements.tab (15 statements)
evidence: evidence/expect.tsv (15 rows)

15 statements, 15 evidence rows, 0 errors, 0 warnings
```

`report` 会生成 Markdown / JSON / 自包含 HTML；HTML 是 statement × evidence 矩阵、gap 列表和失败高亮。  
`run` 会按证据调用 `moon test`，逐条打印 passed / failed；`--differential` 同时跑 `native` 和 `wasm-gc`，`--dry-run` 只打印命令不执行。  
仓库里还带一个**故意坏掉**的 fixture：

```bash
moon run cmd/specbit -- check \
  --spec tests/fixtures/broken/statements.tab \
  --evidence tests/fixtures/broken/expect.tsv
# exit 1，报 SPEC005 / SPEC006
```

这个负向 fixture 是门禁的一部分：**检查器必须能红**，否则绿色没有意义。

---

## 它检查什么

- 陈述 id 唯一、非空；statement/version 非空。
- `statement_hash` 必须等于 statement 文本的 FNV-1a 64（UTF-8 bytes，16 位小写 hex）。
- `status` 只能是 `active` / `proposed` / `gap`。
- `active` 必须有至少一条 `test` 或 `claim` 的 `pass` 证据。
- `proposed` 必须有 `proposal` 证据，且不能有 `test`/`claim` 证据。
- `gap` 必须写 `note`，且不能有 `test`/`claim` 证据。
- 证据的 `statement_id` 必须存在；`-` 表示未链接（warning）。
- `proposal` 证据必须用 `ai-*` provenance；`test`/`claim` 不能用 `ai-*` 当门禁。
- `expected=fail` 建议配 `kind=negative`（warning）。
- `claim` 必须有同 statement 的 `negative` 控制，否则报 `EVID009`。
- 解析错误不会静默丢行：每一行 malformed TSV 都会变成 `PARSE001` / `PARSE002`。
- `target` 写成 `file::test_name` 时，检查文件存在、测试名以 `test "..."` / `async test "..."` 声明在文件里；缺文件报 `TARGET001`，缺测试名报 `TARGET002`（warning）。
- `run` 执行 `kind=test` / `kind=claim` / `kind=negative` 的证据：用 `moon test -f <test_name> <path>`，解析 `Total tests / passed / failed`；`claim` 必须有 `negative` 控制，`negative` 会带 `--include-skipped`；`proposal` 仍跳过。

状态与证据的完整矩阵见 [`docs/standard.md`](docs/standard.md)。

---

## 种子规范

`spec/statements.tab` 里是 **14 条 active + 1 条 gap**，每条 active 都链到真实 `moon test`：

- 整数除法向零截断、余数符号跟被除数；
- `String::length()` 数的是 UTF-16 code unit（`"月"` 是 1，`"😀"` 是 2）；
- `String::to_bytes()` 是 UTF-16LE；UTF-8 要走 `@encoding/utf8.encode`；
- 数组长度/`push`、短路求值、`Int::to_string`、字符串拼接、`Option::map`；
- `String::contains`、`Option::unwrap_or`、`Char::to_int`；
- `int.divmod_roundtrip` 带一个 claim 正向程序和一个 `#skip` 的负向控制。

这不是“MoonBit 语言规范”，而是一个小型微规范，用来演示这套门禁的用法。  
`float.nan_compare` 以 `gap` 存在，暂不标成 active；它需要一个跨后端的专门测试才能转正。

---

## 当前边界（0.3.0，实验性）

- **`run` 需要 native**：进程执行依赖 native 后端；`check` / `report` / `hash` 仍可在其他后端编译。
- **proposal 不执行**：`run` 执行 `test` / `claim` / `negative`；AI 提案仍不进门禁。
- **target 支持转义引号，不支持多行**：`test "escaped \"quote\""` 能识别；跨行字符串仍不在 0.3 范围。
- **模块名/仓库名**：`Duy-Engine/specbit`，仓库 `https://github.com/Duy-Engine/specbit`。发布前确认 mooncakes 用户名与 GitHub 一致。
- **没有 proposed 种子**：生命周期规则由 21 条 check 单元测试覆盖；种子只放 active + gap，避免为了展示状态而伪造 AI 提案。

路线图见 [`docs/status.md`](docs/status.md)。

---

## 文档

- [`docs/standard.md`](docs/standard.md)：格式、状态机、诊断码、加陈述的流程；
- [`docs/status.md`](docs/status.md)：当前能力、边界、路线图。

---

## 开发

```bash
moon check --deny-warn
moon test
moon fmt
moon run cmd/specbit -- check
moon run cmd/specbit -- run
```

测试和 CI 配置见仓库；项目仍处于实验阶段，覆盖有限，不保证生产可用。  
许可证：Apache-2.0。
