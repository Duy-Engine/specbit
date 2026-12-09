# 状态

> 只写现在是什么。要做什么见文末路线图。

## 版本

`0.3.0`，2026-12-10。

个人实验项目，不是 MoonBit 官方项目；不保证生产可用。

## 当前实现（实验性）

| 能力 | 状态 | 证据 |
|---|---|---|
| `statements.tab` 解析 | ✅ | `src/spec/spec_test.mbt` |
| `expect.tsv` 解析 | ✅ | `src/evidence/evidence_test.mbt` |
| FNV-1a 64 文本锁（UTF-8） | ✅ | `src/fnv/fnv_test.mbt` |
| 状态机 / 证据链接 / provenance 规则 | ✅ | `src/check/check_test.mbt` 21 条 |
| Markdown 报告 | ✅ | `src/report/report_test.mbt` |
| JSON 摘要 | ✅ | `specbit report --format json` |
| 自包含 HTML 报告 | ✅ | `specbit report --format html` |
| CLI（check / report / hash / version） | ✅ | `src/cli/cli_test.mbt` |
| `specbit run`（native） | ✅ | `src/runner/run_native.mbt` |
| `run --differential`（native + wasm-gc） | ✅ | `src/runner/plan.mbt` / `outcome.mbt` |
| `run --dry-run` | ✅ | `specbit run --dry-run` |
| claim + negative control 执行 | ✅ | `src/seed/claim_test.mbt` |
| 种子微规范 | ✅ | 14 active + 1 gap，15 条 evidence |
| 负向 fixture | ✅ | `tests/fixtures/broken/`，`check` 必须退出 1 |
| target 指针校验 + 转义引号 | ✅ | `src/target/target_test.mbt` |

测试见 `moon test`；覆盖有限，不作为质量保证。CI 配置在 `.github/workflows`，是否通过以仓库 Actions 页面为准。

## 边界

这些是**明确不做**的 0.3 范围，不是坏掉：

- **`run` 需要 native。** 进程执行依赖 native 后端；`check` / `report` / `hash` 仍可在其他后端编译。
- **proposal 不执行。** `run` 执行 `test` / `claim` / `negative`；AI 提案仍不进门禁。
- **target 只支持单行声明。** 转义引号已支持；跨行字符串仍不在 0.3 范围。
- **不校验 MoonBit 官方语义。** 种子只是演示门禁的微规范。
- **没有 proposed 种子。** 状态机由 21 条 check 测试覆盖；种子不伪造 AI 提案。
- **模块名/仓库名**：`Duy-Engine/specbit`；发布前确认 mooncakes 用户名与 GitHub 一致。

## 已知缺口

| 缺口 | 说明 | 下一步 |
|---|---|---|
| `float.nan_compare` | 种子里的 gap：需要 native / wasm-gc / js 的专门测试 | 补跨后端测试后转 active |
| target 多行声明 | 只识别单行 `test "..."` / `async test "..."`；转义引号已支持 | 0.4 |
| proposal 执行 | `run` 跳过 `proposal`；AI 提案仍只做候选 | 0.4 |
| 更大种子 | 14 条 active 只是演示 | 逐步扩到 50–100 条 MoonBit 语义陈述 |

## 路线图

### 0.3 — 报告、claim、转义引号（当前版本包含）

- `report --format html`：自包含页面，statement × evidence 矩阵、gap、diagnostics；
- claim 执行：`claim` 正向程序 + `negative` 负向控制，`negative` 用 `--include-skipped`；
- target 支持转义引号；
- 种子从 10 条 active 扩到 14 条 active + 1 gap。

### 0.4 — 扩大覆盖

- target 支持多行声明；
- proposal 执行/晋升流程；
- 种子扩到 50–100 条 MoonBit 语义，标跨后端差异；
- 可选：HTML 报告的趋势/历史对比。

## 怎么跑

```bash
moon check --target all --deny-warn
moon test --target native
moon run cmd/specbit -- check
moon run cmd/specbit -- report
moon run cmd/specbit -- report --format json
moon run cmd/specbit -- report --format html
moon run cmd/specbit -- run
moon run cmd/specbit -- run --differential
moon run cmd/specbit -- run --dry-run
moon run cmd/specbit -- hash "some statement"
```

负向门禁：

```bash
moon run cmd/specbit -- check \
  --spec tests/fixtures/broken/statements.tab \
  --evidence tests/fixtures/broken/expect.tsv
# 期望 exit 1，报 SPEC005 / SPEC006
```
