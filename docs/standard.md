# specbit 标准

> 这是本项目执行的标准。`spec/statements.tab` 是语义陈述的源；本文解释它，不定义第二份语义。

本项目尝试把规范驱动开发落到可执行的文件上：机器可读的 statement 表、FNV-1a 64 文本锁、active/proposed/gap 三态、证据链接、检查器负向测试。  
当前实现支持 `test` / `claim` / `negative` 证据；proposal 仍不在范围。项目是实验性的，不是 MoonBit 官方规范。

---

## 一、三条总规则

1. **陈述是源，文档是说明。** 改语义先改 `spec/statements.tab`，再改测试和文档；不要让文档成为第二份定义。
2. **没有证据的陈述不能是 active。** 每条 active 至少有一条 `test` 或 `claim` 的 `pass` 证据。
3. **检查器必须能红。** 门禁的负向 fixture / 单元测试必须证明：坏 hash、坏状态、坏链接、坏 provenance 都会失败。

---

## 二、`spec/statements.tab` 格式

七列，TAB 分隔；`#` 开头是注释；空行忽略。

```text
id	statement	statement_hash	version	status	source	note
```

| 列 | 规则 |
|---|---|
| `id` | 稳定、唯一；建议 `domain.thing`，只用小写字母、数字、`_`、`.`、`-` |
| `statement` | 抽象语义；只写可观察值/行为，不写实现/ABI；不能含 TAB |
| `statement_hash` | statement 文本的 FNV-1a 64，UTF-8 字节，16 位小写 hex |
| `version` | 语义版本，如 `v0` / `v1`；表示变更不 bump |
| `status` | `active` / `proposed` / `gap` |
| `source` | 独立来源：文档章节、标准、设计记录；`-` 会触发 warning |
| `note` | `gap` 必须写原因；其它填 `-` |

### hash 怎么算

FNV-1a 64：

```text
offset basis = 14695981039346656037
prime        = 1099511628211
for each UTF-8 byte b:
  hash = (hash XOR b) * prime   // 64 位回绕
```

输出 16 位小写 hex。  
用 CLI 算：

```bash
moon run cmd/specbit -- hash "Integer division truncates toward zero."
```

**只锁 statement 文本**，不锁 id / version / source / note。改一个错别字也要更新 hash——这是故意的：文本变了，证据就必须重新对照。

---

## 三、`evidence/expect.tsv` 格式

七列，TAB 分隔；`#` 开头是注释；空行忽略。

```text
case_id	kind	target	statement_id	provenance	expected	note
```

| 列 | 规则 |
|---|---|
| `case_id` | 唯一；建议 `domain.case` |
| `kind` | `test` / `claim` / `proposal` / `negative` |
| `target` | 测试名、文件路径或 claim id；写成 `file::test_name` 时校验文件/测试名，不执行 |
| `statement_id` | 指向 statements 的 id；`-` 表示未链接（warning） |
| `provenance` | `hand` / `spec:...` / `ai-*`；不能为空 |
| `expected` | `pass` / `fail` |
| `note` | 可选说明；`-` 表示无 |

### kind 的含义

| kind | 用途 |
|---|---|
| `test` | 一个可执行测试，通常来自 `moon test` |
| `claim` | 一条关系/不变量，正向程序必须过，负向控制必须红 |
| `proposal` | AI 或人提出的候选，不进门禁；必须用 `ai-*` provenance |
| `negative` | 故意违反某条陈述的反例，期望失败 |

### provenance 的边界

- `test` / `claim` / `negative`：用 `hand` 或 `spec:...`；**不能**用 `ai-*` 当门禁。
- `proposal`：**必须**用 `ai-*`，表示它还在提案队列里。
- 这条规则不是为了禁止 AI，而是为了区分“AI 提的候选”和“人确认过的门禁”。

---

## 四、状态机

| 状态 | 必须有 | 不能有 | 去向 |
|---|---|---|---|
| `active` | ≥1 条 `test`/`claim` 的 `pass` | — | 门禁 |
| `proposed` | ≥1 条 `proposal` | `test`/`claim` 证据 | 提升为 active |
| `gap` | 非空 `note` | `test`/`claim` 证据（可以有 proposal） | 补语义/补证据后转 proposed/active |

提升 `proposed` → `active`：

1. 把 statement 的 status 改成 `active`；
2. 补一条独立来源（`source`）；
3. 把 proposal 证据换成 `hand` / `spec:...` 的 `test` 或 `claim`；
4. 跑 `specbit check`，确认 0 error。

`gap` 不是“我懒得写”，是“我知道这里没定义，并且写清楚了为什么”。  
没有 note 的 gap 会被 `SPEC009` 拒绝。

---

## 五、检查器检查什么、不检查什么

**检查：**

- 解析：列数、状态、kind、expected；
- 文本锁：hash 是否匹配；
- 结构：id 唯一、证据 id 唯一、statement_id 存在；
- 生命周期：active/proposed/gap 与证据类型的匹配；
- provenance：AI 提案与门禁的边界；
- 覆盖率：active 是否有正向证据；
- 未链接证据、expected=fail 但 kind 不是 negative（warning）；
- `target` 写成 `file::test_name` 时，文件是否存在、测试名是否以 `test "..."` / `async test "..."` 声明；
- `claim` 是否有同 statement 的 `negative` 控制。

**执行层（0.3 的 `specbit run`）：**

- 执行 `kind=test` / `kind=claim` / `kind=negative`，target 必须是 `file::test_name`；
- 每条调用 `moon test --target <target> -f "<test_name>" <file>`；
- 解析 `Total tests: ...`：`1 passed` → passed；`1 failed` → failed；`0` → no tests；多于 1 条 → multiple；没有计数 → unknown；
- `expected=pass` 只接受 passed；`expected=fail` 只接受 failed；no tests / multiple / unknown 都算失败（避免编译错误被当成“预期的失败”）；
- `negative` 会带 `--include-skipped`，所以负向控制可以用 `#skip` 保持默认 `moon test` 绿色；
- 每条 `claim` 必须有一个同 statement 的 `negative` 控制（`EVID009`），执行时两者都必须匹配；
- `--differential` 同时跑 `native` 和 `wasm-gc`，两边都必须匹配；
- `proposal` 在 0.3 仍跳过。

**不检查：**

- proposal 是否执行（0.3 执行 test / claim / negative）；
- 陈述是否“符合 MoonBit 官方语义”（这要由证据和评审保证）；
- 实现是否 refinement 规范（这要由测试/claim 保证）。

一句话（在本项目范围内）：specbit 尝试检查“规范和证据有没有指同一件事”；`run` 再检查 test/claim/negative 证据有没有真的跑对。  
proposal 的真值仍由后续执行层负责。

> 分层注意：`target` 的文件/测试名校验在 CLI 的 `check` 层（`src/target`）；纯 `@check.check` 只做规范/证据一致性。两者在 `specbit check` 里合并。  
> 当前 target 解析支持单行 `test "..."` / `async test "..."` 和转义引号；跨行字符串仍不在范围。

---

## 六、诊断码

| 码 | 级别 | 含义 |
|---|---|---|
| `PARSE001` | error | statement 行 malformed |
| `PARSE002` | error | evidence 行 malformed |
| `SPEC001` | error | 重复 statement id |
| `SPEC002` | error | 空 statement id |
| `SPEC003` | error | 空 statement 文本 |
| `SPEC004` | error | 空 version |
| `SPEC005` | error | hash 不匹配 |
| `SPEC006` | error | active 没有正向 test/claim |
| `SPEC007` | error | proposed 没有 proposal |
| `SPEC008` | error | proposed 带 test/claim |
| `SPEC009` | error | gap 没有 note |
| `SPEC010` | error | gap 带 test/claim |
| `SPEC011` | warning | source 为空或 `-` |
| `EVID001` | error | 空/重复 case id |
| `EVID002` | error | 证据指向不存在的 statement |
| `EVID003` | error | 空 target |
| `EVID004` | error | 空 provenance |
| `EVID005` | error | test/claim 使用 ai-* provenance |
| `EVID006` | error | proposal 使用非 ai-* provenance |
| `EVID007` | warning | 证据未链接 statement |
| `EVID008` | warning | expected=fail 但 kind 不是 negative |
| `EVID009` | error | claim 没有同 statement 的 negative 控制 |
| `TARGET001` | error | `file::test_name` 的文件不存在或读不了 |
| `TARGET002` | warning | 文件存在，但测试名没出现在文件里 |

---

## 七、加一条陈述的流程

1. 写一句**可观察**的陈述，不要写实现细节。
2. 算 hash：

   ```bash
   moon run cmd/specbit -- hash "你的陈述文本"
   ```

3. 在 `spec/statements.tab` 加一行。新陈述默认 `proposed` 或 `gap`，不要直接 `active`。
4. 在 `evidence/expect.tsv` 加证据：
   - proposed：`kind=proposal`，`provenance=ai-...`；
   - gap：先不写 test/claim，写清楚 note；
   - 提升 active 时：换成 `kind=test|claim`，`provenance=hand|spec:...`。
5. 跑：

   ```bash
   moon run cmd/specbit -- check
   moon run cmd/specbit -- report
   ```

6. 如果改了检查器规则，**必须**补一条负向测试，证明新规则能红。

---

## 八、为什么这套东西值得存在

大多数项目的测试回答的是“这个函数现在返回什么”。  
这套标准回答的是：

- 这条测试对应哪句语义？
- 这句话改了吗？改了就 hash 不匹配。
- 这句话现在算 active 还是 proposed？
- 它有没有被 AI 提案偷偷当成门禁？
- 它有没有被实现细节污染？

这不是“又一个测试框架”，而是**语义的可追溯性**。  
MoonBit 在快速演进，越早把“陈述—证据—状态”链起来，后面越不容易出现“文档说 A、测试测 B、实现做 C”的三份真相。
