# 《九州罪证簿》Codex skills Token Diet Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把《九州罪证簿》`.codex/skills/` 的固定 token 开销压下来，方法是（1）抽 review schema、（2）精简 context-baseline §六§七、（3）瘦身 runner prompt、（4）把 planning 三大长文件按段落拆目录并引入 `chapter-segment-map.md` 做按章读取。

**Architecture:** 纯 markdown / shell 改动，分 3 个 PR 推进。PR1（schema + baseline 精简）零风险。PR2（prompt 瘦身）改 runner 脚本，先补齐下沉目的地再删原规则。PR3（planning 拆文件 + segment-map）最大，附回退兜底：segment-map 未登记当前 `ch_id` 时 skill 自动全量回退读并输出 warn。

**Tech Stack:** Markdown skill specs, bash runner (`scripts/run_chapters_core.sh`), 验证用 `rg` / `sed` / `git diff --check` / `bash -n`

**Spec reference:** `docs/superpowers/specs/2026-04-15-codex-skills-token-diet-design.md`

**Working directory assumption:** 所有路径相对 `/Users/qingbin.zhuang/Personal/NovelProject/`。每个 Task 独立 commit；PR1/PR2/PR3 分别为 3 个提交（或更多）。

---

## PR1：Review schema 抽离 + context-baseline 精简（低风险）

### Task 1: 抽出 Review Schema 到 `_shared/review-schema.md`

**Files:**
- Create: `九州罪证簿/.codex/skills/_shared/review-schema.md`
- Modify: `九州罪证簿/.codex/skills/chapter-review/SKILL.md:251-342`

- [ ] **Step 1: 验证抽离目标段落边界**

```bash
rg -n '^### Machine Readable|^### Stable JSON Schema|^## 评分原则' \
  九州罪证簿/.codex/skills/chapter-review/SKILL.md
```

Expected: 看到三个锚点，分别对应当前 SKILL.md 中 `### Machine Readable`（~L250）、`### Stable JSON Schema`（~L301）、`## 评分原则`（~L344）。抽离范围 = `### Machine Readable` 起 → `## 评分原则` 前一行止。

- [ ] **Step 2: 创建 `_shared/review-schema.md`，把 Machine Readable + Stable JSON Schema 两节搬入**

内容（完整 verbatim）：

````markdown
# Review 产物 Schema

> 本文件定义 `chapter-review` 输出的 `versionX-review.md` 中 Machine Readable JSON 块的字段结构、口径与示例。`chapter-review/SKILL.md` 按本文件产生，下游（`chapter-summary`、runner）按本文件读取，不重定义。

## Machine Readable 示例

```json
{
  "schema_version": 4,
  "skill": "chapter-review",
  "metadata": {
    "chapter_id": "ch005",
    "volume": "第一卷·河妖卷",
    "volume_index": 1,
    "draft_version": "v2",
    "body_word_count": 4268,
    "outline_function": "宁无咎第一次在案场使用校痕能力，拆出假案破口",
    "scene_types_detected": ["案场", "暗场"],
    "chapter_function": "案场推进章",
    "breakthrough_chapter": false,
    "volume_boundary": false
  },
  "threshold": 86,
  "article_score": 88,
  "decision": "pass",
  "previous_review_delta": {
    "fixed": [],
    "unresolved": [],
    "new": []
  },
  "hard_blockers_total": 0,
  "major_risks_total": 0,
  "minor_risks_total": 0,
  "hard_blockers": [],
  "major_risks": [],
  "minor_risks": [],
  "dimension_scores": {
    "institution_and_canon_consistency": { "weight": 18, "anchor_score": 4.5, "weighted_score": 16 },
    "power_system_and_boundary": { "weight": 13, "anchor_score": 4, "weighted_score": 10 },
    "knowledge_state_and_reveal_control": { "weight": 13, "anchor_score": 4.5, "weighted_score": 12 },
    "character_voice_and_relationship_logic": { "weight": 14, "anchor_score": 4, "weighted_score": 11 },
    "casefeel_and_substantive_progress": { "weight": 10, "anchor_score": 4.5, "weighted_score": 9 },
    "chapter_structure_and_hook": { "weight": 8, "anchor_score": 4.5, "weighted_score": 7 },
    "longline_and_dossier_progress": { "weight": 10, "anchor_score": 4.5, "weighted_score": 9 },
    "pacing_and_growth_signal": { "weight": 6, "anchor_score": 5, "weighted_score": 6 },
    "language_and_genre_fit": { "weight": 8, "anchor_score": 5, "weighted_score": 8 }
  },
  "top_actions": [
    "动作1",
    "动作2",
    "动作3"
  ]
}
```

## Stable JSON Schema

字段由 `chapter-review` 生产；下游只读取，不重定义。

公共字段（均为必填）：

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `schema_version` | int | JSON 结构版本号；字段变化时递增 |
| `skill` | string | 固定 `chapter-review` |
| `metadata.chapter_id` | string | 如 `ch005`；优先从路径提取 |
| `metadata.volume` | string | 如 `第一卷·河妖卷`；从大纲锚定 |
| `metadata.volume_index` | int | 卷序号 |
| `metadata.draft_version` | string | 如 `v2`；从文件名提取 |
| `metadata.body_word_count` | int | 正文本体 Unicode 字符数；不含正文内部换行，不含标题行/附录/分隔线/说明文字 |
| `metadata.outline_function` | string | 大纲预定功能 |
| `metadata.scene_types_detected` | string[] | 中文标签数组 |
| `metadata.chapter_function` | string | 功能短标签 |
| `metadata.volume_boundary` | bool | 是否卷边界 |
| `threshold` | int | 通过阈值 |
| `article_score` | int | 总分 |
| `decision` | string | `pass`/`revise` |
| `previous_review_delta` | object | `fixed`/`unresolved`/`new` 数组；无上一版输出空数组 |
| `hard_blockers_total` | int | 真实总数（数组可截短，total 不可少） |
| `major_risks_total` | int | 同上 |
| `minor_risks_total` | int | 同上 |
| `hard_blockers` | array | 问题列表；可只保留前 2 条 |
| `major_risks` | array | 可只保留前 3 条 |
| `minor_risks` | array | 可只保留前 3 条 |
| `dimension_scores` | object | 键名稳定、结构稳定 |
| `top_actions` | string[] | 最多 3 条 |

本书特有：`metadata.breakthrough_chapter`（bool，可选）— 破境或摸境章节标记

## 字段口径与要求

- v4 起 `*_total` 记录真实总数，数组允许截短；`*_total >= 数组长度`
- `body_word_count` 口径固定；人读版同步显示；去掉所有换行后按 Unicode 字符计数；字数不参与文章分换算，但会决定是否命中 `length_out_of_range` 过稿 blocker
- 若使用脚本统计 `body_word_count`，默认使用 `python3` 按 UTF-8 读取后计数字符；不要使用 `awk length()`、`wc -c` 或其他字节口径命令
- 若当前 `draft_version` 不是首轮且同章上一轮评审存在，`previous_review_delta` 必须基于上一轮真实评审填写；人读版 `上一版变化` 不得写 `无上一版可对照`
- 证据落到具体句子/段落，不写空泛判断
- 人读版与 JSON 核心结论（`article_score`/`decision`/`threshold`）必须一致
- 键名保持英文稳定
````

- [ ] **Step 3: 修改 `chapter-review/SKILL.md`，把原 `### Machine Readable` + `### Stable JSON Schema` 两节替换为引用**

找到 `### Machine Readable` 的起始行到 `## 评分原则` 前的所有内容，用下面一段替换：

```markdown
### Machine Readable

先输出短版人读结论（前五区块），最后输出 JSON 块；JSON 结构、字段定义、口径与示例统一见 `_shared/review-schema.md`。本 skill 只按该文件产出，不重定义。

JSON 块外层形式固定为：

\`\`\`json
{
  "schema_version": 4,
  "skill": "chapter-review",
  ...
}
\`\`\`

（字段细节不在本文件重复，见 `_shared/review-schema.md`。）
```

- [ ] **Step 4: 验证**

```bash
# schema 文件存在且不为空
test -s 九州罪证簿/.codex/skills/_shared/review-schema.md && echo OK

# SKILL.md 不再内嵌 dimension_scores 示例键
rg -n 'institution_and_canon_consistency.*weight.*18' \
  九州罪证簿/.codex/skills/chapter-review/SKILL.md \
  && echo "FAIL: 仍有内嵌 schema" || echo "OK: schema 已抽离"

# SKILL.md 出现新引用
rg -n '_shared/review-schema.md' 九州罪证簿/.codex/skills/chapter-review/SKILL.md
```

Expected：
- `test -s` 输出 `OK`
- `rg` 第二条输出 `OK: schema 已抽离`
- `rg` 第三条至少 1 条匹配

- [ ] **Step 5: Commit**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git add 九州罪证簿/.codex/skills/_shared/review-schema.md \
        九州罪证簿/.codex/skills/chapter-review/SKILL.md
git commit -m "refactor(jiuzhou/review): extract JSON schema to _shared/review-schema.md"
```

---

### Task 2: 精简 `context-baseline.md` §六§七

**Files:**
- Modify: `九州罪证簿/.codex/skills/_shared/context-baseline.md:37-52`

- [ ] **Step 1: 确认当前 §六§七 结构**

```bash
rg -n '^## ' 九州罪证簿/.codex/skills/_shared/context-baseline.md
```

Expected：看到 `## 六、章节硬规则`（L37）和 `## 七、风格红线`（L46）。

- [ ] **Step 2: 用下面内容替换 §六§七 两节**

把从 `## 六、章节硬规则` 开始到 `## 八、共享 Guardrails` 之前（不含）的所有行，替换为：

```markdown
## 六、执行层硬约束

> 本节只保留可量化的执行硬数字；题材定位、叙事规则、风格红线见 `CLAUDE.md` §一~§七。

- 字数区间：3000-5000（review 统一按 `metadata.body_word_count` 裁决）
- 场景节拍：3-5 个
- 每章至少推进下列三条中的一条以上：①证据线 ②卷宗状态线（待核/已定/附妖/可焚/留底/移总库等）③人物关系或立场线
- 活跃配角修行场面须体现"成长/代价/认知变化"之一，避免连续多章静态展示
- 章尾钩子至少一种：新证物 / 名字异常 / 副卷 / 批印 / 旧契回响 / 程序门槛变化
```

（§七 整节删除。§八 不动。）

- [ ] **Step 3: 验证**

```bash
# §六 已改名为执行层硬约束
rg -n '^## 六、执行层硬约束' 九州罪证簿/.codex/skills/_shared/context-baseline.md

# §七 已消失
rg -n '^## 七、风格红线' 九州罪证簿/.codex/skills/_shared/context-baseline.md \
  && echo "FAIL: §七 still present" || echo "OK: §七 removed"

# §八 仍在
rg -n '^## 八、共享 Guardrails' 九州罪证簿/.codex/skills/_shared/context-baseline.md

# 硬数字齐全
rg -n '3000-5000|3-5 个|新证物 / 名字异常' \
  九州罪证簿/.codex/skills/_shared/context-baseline.md
```

Expected: §六 新标题 1 条、§七 输出 "OK: §七 removed"、§八 1 条、硬数字 3 条以上。

- [ ] **Step 4: Commit**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git add 九州罪证簿/.codex/skills/_shared/context-baseline.md
git commit -m "refactor(jiuzhou/baseline): tighten §六 to executor hard numbers, drop §七 (style duplicated in CLAUDE.md)"
```

---

### Task 3: PR1 人工验证钩

**Files:** 无（仅文档说明）

- [ ] **Step 1: 把下列验证备注追加到本 plan 末尾的"PR1 冒烟验证"区**

本 PR 合并到 main 前，用户需手工跑一次单章 review（任意已有章或新 ch），确认：

1. 产出的 `versionX-review.md` 中 Machine Readable JSON 块字段与 `_shared/review-schema.md` 完全一致
2. 人读版结论中 `language_and_genre_fit` 维度评分未异常下降（因为 §七 删除后，风格判断退回 `CLAUDE.md` 来源；评分稳定性 ≥ 上一轮的 ±1 分）
3. JSON 中 `schema_version: 4`、`dimension_scores` 九个键完整

（PR1 不包含自动化冒烟测试。runner 层没改动，`scripts/test/run_chapters_test.sh` 不受影响。）

---

## PR2：Runner Prompt 模板瘦身（中风险）

### Task 4: 核验被删规则的下沉目的地（硬 gate）

**Files:**
- Read only (verification)

- [ ] **Step 1: 核验 guardrails 已覆盖"禁止字节统计"和"不反复试写"**

```bash
# 应匹配：禁 wc/awk（对应原 prompt rule 12）
rg -n '不运行 `wc`|`awk`.*字数|awk length' 九州罪证簿/.codex/skills/_shared/guardrails.md

# 应匹配：不反复试写 canonical（对应原 rule 14）
rg -n '一次整稿写入.*一次定点 patch|不做整文件' 九州罪证簿/.codex/skills/_shared/guardrails.md

# 应匹配：apply_patch 失败重试（对应原 rule 15）
rg -n 'apply_patch.*校验失败|定点重试' 九州罪证簿/.codex/skills/_shared/guardrails.md
```

Expected: 前两条至少 1 条匹配。第三条（apply_patch）在当前 guardrails 里**可能缺失**；若缺，进入 Step 2 补。

- [ ] **Step 2: 若 guardrails 缺 "apply_patch 失败重试" 条款，追加到 `二、Canonical 写入纪律` 节末**

```markdown
- `apply_patch` 或其他 canonical 写入校验失败时，只允许重读目标文件并**定点**重试一次；不得顺势扩散成整组文件重写
```

若已有此条或语义等价表达，跳过。

- [ ] **Step 3: 核验 `chapter-review/SKILL.md` 已覆盖 `body_word_count` 统一计数口径（原 rule 13）**

```bash
rg -n 'body_word_count.*Unicode|python3.*UTF-8' \
  九州罪证簿/.codex/skills/chapter-review/SKILL.md \
  九州罪证簿/.codex/skills/_shared/review-schema.md
```

Expected: 至少 1 条匹配（PR1 抽离后落在 review-schema.md）。

- [ ] **Step 4: 核验 `chapter-draft/SKILL.md` 已覆盖"字数目标不在 draft 自判 failed"（原 rule 8 前半）**

```bash
rg -n '不得.*judged? as failed|不得因长度|字数.*裁决.*review' \
  九州罪证簿/.codex/skills/chapter-draft/SKILL.md
```

Expected: 至少 1 条匹配；若无，在 `chapter-draft/SKILL.md` 合适位置追加一条：

```markdown
- 写 raw 时主动守住本书目标字数区间，但**不得**因估算偏长/偏短在 draft 自判 failed 或开启写后循环；正式计数与长度过稿裁决一律归 `chapter-review`
```

- [ ] **Step 5: 核验 `chapter-humanize/SKILL.md` 已覆盖"humanize 阶段 raw 冻结"**

```bash
rg -n 'versionX-raw.md.*冻结|进入.*humanize.*不改写.*raw' \
  九州罪证簿/.codex/skills/chapter-humanize/SKILL.md
```

Expected: 至少 1 条匹配。若无，在该 SKILL.md 起始"边界"节追加：

```markdown
- 一旦进入 `humanize`，当前版 `versionX-raw.md` 立即冻结；若评审要求修改，只能进入下一版 `versionX+1-raw.md`
```

- [ ] **Step 6: 向 `context-baseline.md` §三 追加"不读未来章节"条款（覆盖原 rule 22/16）**

在 §三"共享读取规则"最后一条（当前第 12 条）之后追加为第 13 条：

```markdown
13. 不得主动读取未来章节的 outline、raw、anti、review、正文定稿或摘要条目；不得沿用其他章节的临时记忆、评审意见或草稿措辞。
```

（注意：PR3 还会继续向 §三 追加 14、15 条，本 PR 只加 13。）

- [ ] **Step 7: 向 `chapter-pipeline/SKILL.md` 追加"顶层 skills 字段写实际调用链"（覆盖原 rule 23/17）**

在 `chapter-pipeline/SKILL.md` 的 "顶层 JSON 输出" 相关节追加：

```markdown
- 顶层 `skills` 字段必须填写本次 invocation 实际调用到的 skill，按实际调用顺序列出；至少包含 `chapter-pipeline`，并补上本次真正执行到的 stage skill；不得写死成固定数组；若某后续 stage 因提前 stop / fail 未真正执行，不得写入 `skills`
```

- [ ] **Step 8: Commit gate-filling changes**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git add 九州罪证簿/.codex/skills/_shared/guardrails.md \
        九州罪证簿/.codex/skills/_shared/context-baseline.md \
        九州罪证簿/.codex/skills/chapter-draft/SKILL.md \
        九州罪证簿/.codex/skills/chapter-humanize/SKILL.md \
        九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md
git commit -m "refactor(jiuzhou/skills): ensure prompt-downstream rules exist in guardrails/stage skills before trimming runner"
```

（如本次没有新增改动，跳过 commit。）

---

### Task 5: 重写 `build_prompt` review 分支（6 条规则）

**Files:**
- Modify: `scripts/run_chapters_core.sh:464-501`

- [ ] **Step 1: 备份当前 build_prompt 实现到日志便于比对**

```bash
sed -n '424,534p' /Users/qingbin.zhuang/Personal/NovelProject/scripts/run_chapters_core.sh \
  > /tmp/build_prompt.before.txt
wc -l /tmp/build_prompt.before.txt
```

Expected: ~110 行。

- [ ] **Step 2: 替换 review 分支的 heredoc（`if [[ "$invocation_kind" == "review" ]]; then` 下的 cat <<EOF...EOF）为精简版**

把 `scripts/run_chapters_core.sh` 第 464-501 行（含 `if [[ "$invocation_kind" == "review" ]]; then` 到对应 `EOF` 的整段 heredoc）替换为：

```bash
  if [[ "$invocation_kind" == "review" ]]; then
  cat <<EOF
开始自动执行第 ${display_num} 章。

执行规则：
1. 本次只处理 \`$chapter\`，完成后立即停止，不要继续下一章，不要写其他章的 canonical 产物。
2. 只使用 \`chapter-pipeline\` 作为整章自动化入口，并把 \`.codex/skills/chapter-pipeline/SKILL.md\` 当作当前会话内的唯一编排规范；pipeline 参数固定：
   - \`preset = deep-review\`
   - \`from_stage = $from_stage\`
$stop_after_line
   - \`auto_approve_stages = $auto_approve_stages\`
   - \`auto_retry_on_revise = $auto_retry_on_revise\`
   - \`max_review_retries = $max_review_retries\`
3. 顶层安全：禁止再起 agent 子进程；禁止运行 \`codex --help\`、\`codex exec --help\`、\`strings \$(which codex)\`、\`find ~/.codex\`、\`rg ~/.codex\`、\`CODEX_HOME=... codex exec\`；禁止调用其他模型 CLI 或再次启动新的 Codex/Claude/Gemini agent；当前这次批处理调用已经是唯一允许的顶层 Codex 进程。
4. 本 invocation 只跑到 \`review\` 为止：若 \`review\` 给出 \`revise\`，只落当前 \`versionX-review.md\` 并返回 \`{"status":"stopped","reason":"review_revise"}\`；若 \`review\` 给出 \`pass\`，只落当前批准版 \`versionX-review.md\` 并返回 \`{"status":"stopped","reason":"review_pass"}\`；不要在同一会话内继续写 \`manuscript/chapters/chXXX.md\`、\`summaries/*\` 或其他归档文件；不要在同一会话内自动进入下一版。
5. 若本次 \`from_stage = draft\` 且同章已存在上一轮 \`versionX-review.md\`，必须先读取该上一轮评审稿，并以其中中文评审正文为本轮改稿主输入；其中 \`Hard Blockers\`、\`Major Risks\`、\`Minor Risks\`、\`优先修改建议\` 与 stable JSON \`top_actions\` 必须落实到新一版 \`versionX+1-raw.md\`，不得把 \`review_revise\` 当成自由重写。
6. 只有在缺少必需文件、canonical 产物不满足前置门禁，或按 \`chapter-pipeline\` 规则在当前会话内确实无法继续时，才输出失败 JSON；不要因为 review 给出 revise 就判定 failed。

最终只输出一行 JSON, 不要输出额外解释:
{"chapter":"$chapter","status":"stopped|failed","rounds":1,"skills":$expected_skills_json,"reason":"review_pass|review_revise|null or stop/fail reason"}
EOF
  else
```

注意：
- 保留 `if...then ... else ... fi` 整体结构；`else` 以后的 summary 分支由 Task 6 处理
- `$stop_after_line` 变量仍在；`$expected_skills_json` 仍在
- 完整版字数目标、canonical 写入纪律、humanize/review 冻结等约束已全部下沉到 stage skill / guardrails（Task 4 硬 gate 通过）

- [ ] **Step 3: 语法验证**

```bash
bash -n /Users/qingbin.zhuang/Personal/NovelProject/scripts/run_chapters_core.sh
echo $?
```

Expected: `0`（shell 语法无错）。

- [ ] **Step 4: 规则数验证**

```bash
# review 分支应只剩 6 条编号规则
awk '/^  if \[\[ "\$invocation_kind" == "review" \]\]; then/{flag=1} flag && /^[0-9]+\. /{count++} /^  else$/{if(flag){print count; exit}}' \
  /Users/qingbin.zhuang/Personal/NovelProject/scripts/run_chapters_core.sh
```

Expected: `6`。

- [ ] **Step 5: Commit**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git add scripts/run_chapters_core.sh
git commit -m "refactor(runner): trim build_prompt review branch to 6 runner-level rules (rest sunk to skills/guardrails)"
```

---

### Task 6: 重写 `build_prompt` summary 分支（7 条规则）

**Files:**
- Modify: `scripts/run_chapters_core.sh:503-533`

- [ ] **Step 1: 替换 summary 分支的 heredoc（`else` 后到 `fi` 前的整段 heredoc）为精简版**

```bash
  else
    cat <<EOF
开始自动执行第 ${display_num} 章。

执行规则：
1. 本次只处理 \`$chapter\`，完成后立即停止，不要继续下一章。
2. 只使用 \`chapter-pipeline\` 作为整章自动化入口；pipeline 参数固定：
   - \`preset = deep-review\`
   - \`from_stage = $from_stage\`
   - \`auto_approve_stages = $auto_approve_stages\`
   - \`auto_retry_on_revise = $auto_retry_on_revise\`
   - \`max_review_retries = $max_review_retries\`
3. 顶层安全：禁止再起 agent 子进程；禁止 CLI 自检（\`codex --help\` / \`strings \$(which codex)\` / \`find ~/.codex\` / \`CODEX_HOME=... codex exec\` / 其他模型 CLI）；当前这次批处理调用已经是唯一允许的顶层 Codex 进程。
4. 这一 invocation 只从 \`summary\` 阶段继续。前置 \`pass\` review 已经存在时，直接使用现有批准版 \`versionX-review.md\` 归档；不要回头重跑 outline / draft / humanize / review，也不要重做评分。
5. 批准版 \`versionX-review.md\` 的稳定 JSON 是本次归档的主数据源：标题、卷次、字数、评分、decision、风险计数、章节定位信息默认都从这里取；不要为了这些字段再整读共享基线或整读 \`planning/\` 长文件；当批准版 JSON 完整时，禁止整读 \`.codex/skills/_shared/context-baseline.md\`、\`planning/story/outline.md\`、\`planning/story/master-case/\`、\`planning/systems/institutions/\`、\`planning/systems/power-system/\`、\`planning/core/canon.md\`、\`planning/characters/CAST_INDEX.md\`；若必须回退，只允许按当前 \`chapter_id\` 或角色名做定点局部读取。
6. \`manuscript/chapters/chXXX.md\`、\`summaries/*\` 与 snapshot 必须先全部在内存中整理完，再用一次多文件写入批次落盘；不要拆成多次 patch / 多次写盘。
7. 只有在缺少已批准 review、canonical 产物不满足 \`summary\` 前置门禁，或按 \`chapter-pipeline\` 规则在当前会话内确实无法继续时，才输出失败 JSON。

最终只输出一行 JSON, 不要输出额外解释:
{"chapter":"$chapter","status":"completed|stopped|failed","rounds":1,"skills":$expected_skills_json,"reason":"null or stop/fail reason"}
EOF
  fi
}
```

注意：
- 规则 5 把原 rule 11 的长路径列表改成 PR3 后的新路径结构（`master-case/` `institutions/` `power-system/` 目录）。若 PR3 尚未合并，该路径仍是占位无害——runner 层只是提醒模型别整读 planning，实际路径尚不存在时模型本来就读不到，无 side-effect
- 规则 3 的"顶层 skills 字段"约束已下沉到 `chapter-pipeline/SKILL.md`（Task 4 Step 7）
- 原 rule 16 "不读未来章节" 已下沉到 `context-baseline.md` §三（Task 4 Step 6）

- [ ] **Step 2: 语法验证**

```bash
bash -n /Users/qingbin.zhuang/Personal/NovelProject/scripts/run_chapters_core.sh
echo $?
```

Expected: `0`。

- [ ] **Step 3: 规则数验证**

```bash
awk '/^  else$/{flag=1} flag && /^[0-9]+\. /{count++} /^  fi$/{if(flag){print count; exit}}' \
  /Users/qingbin.zhuang/Personal/NovelProject/scripts/run_chapters_core.sh
```

Expected: `7`。

- [ ] **Step 4: 既有 shell 测试仍通过**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
bash scripts/test/run_chapters_test.sh
```

Expected: 全部 assert 通过，无 `run_chapters_test.sh: ...` 报错。

（该测试 fixture 用 `FIXTURE_NOVEL_NAME=掌诏`，不依赖《九州罪证簿》planning 结构，PR2 改动只在 build_prompt 正文，应不影响既有断言。若测试断言是检查 prompt 里某一条具体规则文字，需核对并更新测试。）

- [ ] **Step 5: Commit**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git add scripts/run_chapters_core.sh
git commit -m "refactor(runner): trim build_prompt summary branch to 7 runner-level rules"
```

---

### Task 7: PR2 冒烟验证备注（手工）

**Files:** 无（验证清单归档）

- [ ] **Step 1: 把如下清单追加到本 plan "PR2 冒烟验证" 区（文档末尾）**

本 PR 合并到 main 前用户手工跑：

1. **fast preset + 新章 outline→review 链**（任选一个未写章，跑 `scripts/run_chapters.sh ch005 --preset fast`）
   - 确认不触发 agent 子进程重启
   - 确认顶层 JSON 字段完整：`chapter`、`status`、`rounds`、`skills`、`reason`
   - 确认 `skills` 数组是实际调用链（非固定数组）
   - 确认 review=revise 不被判 failed
2. **standard preset + summary-only**（用已批准的 `ch0XX-review.md` 跑 `from_stage=summary`）
   - 确认 summary-only 分支规则生效（只读批准版 review，不整读 planning/baseline）
   - 确认归档产物一次批量写入
3. **既有章节 review-only 重跑**（`from_stage=review`，输入稳定 anti，看 review 得分漂移 ±2 分以内、hard_blockers 集合相同）

---

## PR3：Planning 拆文件 + chapter-segment-map + baseline 分段读取规则（高风险，压轴）

### Task 8: 拆分 `master-case.md` → `master-case/`

**Files:**
- Create: `九州罪证簿/planning/story/master-case/README.md`
- Create: `九州罪证簿/planning/story/master-case/four-lines.md`
- Create: `九州罪证簿/planning/story/master-case/volumes-overview.md`
- Create: `九州罪证簿/planning/story/master-case/final-verdict.md`
- Delete: `九州罪证簿/planning/story/master-case.md`

- [ ] **Step 1: 确认原文件 section 行号**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
rg -n '^## ' 九州罪证簿/planning/story/master-case.md
```

Expected（来自 spec 已核对）：
```
5:## 一、这不是六个独立大案
17:## 二、这宗总案持续在做的三件事
63:## 三、三个关键术语
77:## 四、四条长期追查线
145:## 五、每一卷为什么只是总案的一个切面
163:## 六、卷间因果：每一卷如何直接引爆下一卷
179:## 七、终卷真正要裁定的是什么
207:## 八、卷间连贯原则（写作用）
```

（若行号与 Expected 偏差 ±2 以内，用实际行号；偏差超过 ±5，停下来 investigate 原文是否被动过。）

- [ ] **Step 2: 创建目录并切分**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
SRC=九州罪证簿/planning/story/master-case.md
DST=九州罪证簿/planning/story/master-case

mkdir -p "$DST"

# README.md: 头部 + §一 + §二 + §三（L1-75）+ §八（L207-213）
{
  sed -n '1,75p' "$SRC"
  echo ""
  echo "---"
  echo ""
  sed -n '207,$p' "$SRC"
} > "$DST/README.md"

# four-lines.md: §四 + 标题
{
  echo "# 总母案：四条长期追查线"
  echo ""
  echo "> 摘自 \`master-case/README.md\` 的 §四 拆分。本文件在 \`chapter-segment-map.md\` 标记 \`master-case=[README,four-lines]\` 的章节被读取。"
  echo ""
  sed -n '77,143p' "$SRC"
} > "$DST/four-lines.md"

# volumes-overview.md: §五 + §六
{
  echo "# 总母案：卷切面与卷间引爆"
  echo ""
  echo "> 摘自 \`master-case/README.md\` 的 §五 §六 拆分。本文件在卷首/卷尾/跨卷衔接章读取。"
  echo ""
  sed -n '145,177p' "$SRC"
} > "$DST/volumes-overview.md"

# final-verdict.md: §七
{
  echo "# 总母案：终卷裁定"
  echo ""
  echo "> 摘自 \`master-case/README.md\` 的 §七 拆分。本文件仅第七卷（终卷）章节读取。"
  echo ""
  sed -n '179,205p' "$SRC"
} > "$DST/final-verdict.md"
```

- [ ] **Step 3: 删除原 `master-case.md`**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git rm 九州罪证簿/planning/story/master-case.md
```

- [ ] **Step 4: 验证**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject

# 4 个新文件都存在且非空
for f in README.md four-lines.md volumes-overview.md final-verdict.md; do
  test -s "九州罪证簿/planning/story/master-case/$f" && echo "OK: $f"
done

# 原文件已删
test ! -f 九州罪证簿/planning/story/master-case.md && echo "OK: original removed"

# README 含 §一骨架
rg -n '这不是六个独立大案' 九州罪证簿/planning/story/master-case/README.md

# final-verdict 含 §七终卷
rg -n '终卷真正要裁定的是什么' 九州罪证簿/planning/story/master-case/final-verdict.md

# 内容无丢失（总行数 = 原 213 + 3 个子文件各 4 行标题引用 ≈ 225 行左右）
wc -l 九州罪证簿/planning/story/master-case/*.md
```

Expected: 4 个 "OK"；总行数 ≥ 220。

- [ ] **Step 5: Commit**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git add 九州罪证簿/planning/story/master-case/
git commit -m "refactor(jiuzhou/planning): split master-case.md into 4 section files (README/four-lines/volumes-overview/final-verdict)"
```

---

### Task 9: 拆分 `institutions.md` → `institutions/`

**Files:**
- Create: `九州罪证簿/planning/systems/institutions/README.md`
- Create: `九州罪证簿/planning/systems/institutions/zuizheng-hierarchy.md`
- Create: `九州罪证簿/planning/systems/institutions/process.md`
- Create: `九州罪证簿/planning/systems/institutions/night-library.md`
- Create: `九州罪证簿/planning/systems/institutions/other-orgs.md`
- Delete: `九州罪证簿/planning/systems/institutions.md`

- [ ] **Step 1: 确认原文件 section 行号**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
rg -n '^## ' 九州罪证簿/planning/systems/institutions.md
```

Expected：6 个 section。记录实际行号到临时变量。例：

```
5:## 一、四司职能
40:## 二、罪证司内部层级与权限差
184:## 三、一宗妖案从地方到落簿的传递流程
256:## 四、卷册体系与制度后果
279:## 五、城隍夜库
370:## 六、与制度相关的其他机构
```

（以实际输出为准，替换下面 Step 2 的行号。）

- [ ] **Step 2: 切分**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
SRC=九州罪证簿/planning/systems/institutions.md
DST=九州罪证簿/planning/systems/institutions

mkdir -p "$DST"

# 取出实际行号（上 Step 核对后填入）
L1=5     # §一 start
L2=40    # §二 start
L3=184   # §三 start
L4=256   # §四 start
L5=279   # §五 start
L6=370   # §六 start
END=$(wc -l < "$SRC")

# README.md: 头部 + §一 四司职能
{
  sed -n "1,$((L2-1))p" "$SRC"
} > "$DST/README.md"

# zuizheng-hierarchy.md: §二
{
  echo "# 罪证司内部层级与权限差"
  echo ""
  echo "> 摘自 \`institutions/README.md\` 同源文件 §二 拆分。涉及罪证司内程序战、待核成立、保全链时读取。"
  echo ""
  sed -n "${L2},$((L3-1))p" "$SRC"
} > "$DST/zuizheng-hierarchy.md"

# process.md: §三 + §四
{
  echo "# 妖案落簿传递流程与卷册体系"
  echo ""
  echo "> 摘自原 \`institutions.md\` §三 §四 拆分。涉及州册/待核/落簿/总簿复核/卷册后果时读取。"
  echo ""
  sed -n "${L3},$((L5-1))p" "$SRC"
} > "$DST/process.md"

# night-library.md: §五
{
  echo "# 城隍夜库"
  echo ""
  echo "> 摘自原 \`institutions.md\` §五 拆分。涉及夜库、灰态卷页、挂名互挂、顾晚渡时读取。"
  echo ""
  sed -n "${L5},$((L6-1))p" "$SRC"
} > "$DST/night-library.md"

# other-orgs.md: §六
{
  echo "# 与制度相关的其他机构"
  echo ""
  echo "> 摘自原 \`institutions.md\` §六 拆分。涉及宗门、旧神祭脉、世家商帮矿帮、慈幼司时读取。"
  echo ""
  sed -n "${L6},${END}p" "$SRC"
} > "$DST/other-orgs.md"
```

- [ ] **Step 3: 删除原文件**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git rm 九州罪证簿/planning/systems/institutions.md
```

- [ ] **Step 4: 验证**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject

for f in README.md zuizheng-hierarchy.md process.md night-library.md other-orgs.md; do
  test -s "九州罪证簿/planning/systems/institutions/$f" && echo "OK: $f"
done

rg -n '四司职能' 九州罪证簿/planning/systems/institutions/README.md
rg -n '城隍夜库' 九州罪证簿/planning/systems/institutions/night-library.md
rg -n '慈幼司' 九州罪证簿/planning/systems/institutions/other-orgs.md

test ! -f 九州罪证簿/planning/systems/institutions.md && echo "OK: original removed"
```

Expected: 5 个 "OK: <file>"、3 个内容锚点命中、1 个 "OK: original removed"。

- [ ] **Step 5: Commit**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git add 九州罪证簿/planning/systems/institutions/
git commit -m "refactor(jiuzhou/planning): split institutions.md into 5 section files"
```

---

### Task 10: 拆分 `power-system.md` → `power-system/`

**Files:**
- Create: `九州罪证簿/planning/systems/power-system/README.md`
- Create: `九州罪证簿/planning/systems/power-system/paths/*.md`
- Create: `九州罪证簿/planning/systems/power-system/breakthrough.md`
- Create: `九州罪证簿/planning/systems/power-system/counter-map.md`
- Delete: `九州罪证簿/planning/systems/power-system.md`

- [ ] **Step 1: 读原文件 + 确认 section 结构**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
rg -n '^## |^### ' 九州罪证簿/planning/systems/power-system.md | head -40
wc -l 九州罪证簿/planning/systems/power-system.md
```

Expected: ~512 行；section 应包含"六境"、"核卷修公式"、五修路（仙门灵修/执刀战修/法统官修/旧神祭脉修/核卷修）、破境、克制关系几块。

- [ ] **Step 2: 根据实际 section 结构做切分决策**

**判断点**：
- 如果五修路各自内容 ≥ 40 行 → 按 spec 拆 `paths/仙门灵修.md` 等 5 个独立文件
- 如果五修路总共 ≤ 150 行（平均每条 30 行以内）→ 合并成单个 `paths.md`
- 破境规则、克制关系无论内容多少，都独立文件

记录决策到 commit message。

- [ ] **Step 3: 按决策切分（示例按独立 5 文件版）**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
SRC=九州罪证簿/planning/systems/power-system.md
DST=九州罪证簿/planning/systems/power-system

mkdir -p "$DST/paths"

# 使用 rg 定位每个 section 的起止后用 sed 切割（行号根据 Step 1 输出填入）
# 以下仅为模板，engineer 需按实际 rg 输出替换行号

# README.md: 总骨架 + 核卷修公式 + 六境三档（前 N 行，N 是首个修路 section 出现的行号 - 1）
# paths/仙门灵修.md: §仙门灵修 section
# paths/执刀战修.md: §执刀战修 section
# paths/法统官修.md: §法统官修 section
# paths/旧神祭脉修.md: §旧神祭脉修 section
# paths/核卷修.md: §核卷修 section（宁无咎专属）
# breakthrough.md: §破境 + 四锚条件 + 代价
# counter-map.md: §克制关系表
```

- [ ] **Step 4: 若 §5 `paths/` 改走合并方案，改为单文件 `paths.md`**

```bash
# 合并版（若五修路总共 ≤ 150 行）
mkdir -p "$DST"
# paths.md 取五修路所有 section，其余同上
```

- [ ] **Step 5: 删除原文件**

```bash
git rm 九州罪证簿/planning/systems/power-system.md
```

- [ ] **Step 6: 验证**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject

# README 必在
test -s 九州罪证簿/planning/systems/power-system/README.md && echo "OK: README"

# breakthrough.md 和 counter-map.md 必在
test -s 九州罪证簿/planning/systems/power-system/breakthrough.md && echo "OK: breakthrough"
test -s 九州罪证簿/planning/systems/power-system/counter-map.md && echo "OK: counter-map"

# 核心术语全部保留
for term in '归真炁' '六境' '校痕' '还名' '驳判' '追脉' '覆州' '定天'; do
  rg -n "$term" 九州罪证簿/planning/systems/power-system/ -q && echo "OK: $term"
done

test ! -f 九州罪证簿/planning/systems/power-system.md && echo "OK: original removed"
```

Expected: 3 个 "OK: <file>" + 8 个术语 "OK" + "OK: original removed"。

- [ ] **Step 7: Commit**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git add 九州罪证簿/planning/systems/power-system/
git commit -m "refactor(jiuzhou/planning): split power-system.md into README + paths/ + breakthrough + counter-map"
```

---

### Task 11: 创建 `chapter-segment-map.md` 种子

**Files:**
- Create: `九州罪证簿/planning/core/chapter-segment-map.md`

- [ ] **Step 1: 确认已写章节范围**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
ls 九州罪证簿/manuscript/chapters/ 2>/dev/null
rg -n '^ch[0-9]{3}' 九州罪证簿/summaries/chapters_info.tsv 2>/dev/null | head -10
```

Expected: 看到已写的 chNNN 目录或 index 条目。基于此确定种子条目范围。

- [ ] **Step 2: 创建 map 文件**

```markdown
# chapter-segment-map

> 本文件是《九州罪证簿》各章节在拆分后的 `planning/` 目录下**应读哪些段文件**的中心化映射。
> 人工维护稳定层的一部分，与 `canon.md` 同级。**skill 只读不写**：`chapter-summary` 等自动流程不得写入；`chapter-outline` 允许在人读版结论附"建议条目"，仍由用户手工回填。

## 读取规则（同步自 `_shared/context-baseline.md` §三 13、14 条）

- skill 读共享基线后，用 `rg '^chNNN\s' chapter-segment-map.md` 取当前章单行
- 各目录 README.md 永远列入（作为必读基线），无论 map 是否显式列出
- 子目录条目用 `paths/核卷修` 这种斜杠形式
- 当前 `ch_id` 在 map 中**无对应行**时，skill 按旧逻辑**全量读**对应目录下全部文件，并在人读版结论或产物 warn 字段输出：`chXXX 未登记在 chapter-segment-map，本次全量回退读 planning/{master-case,institutions,power-system}`

## 条目格式

`chNNN<space><space>master-case=[...]<space><space>institutions=[...]<space><space>power-system=[...]`

列表项用逗号分隔，**不含空格**；子目录层用 `/`。

## 条目

```text
ch001  master-case=[README,four-lines]  institutions=[README]  power-system=[README,paths/核卷修]
```

## 示例（不在 map 里生效，仅供参考）

```text
ch005  master-case=[README,four-lines]  institutions=[README,zuizheng-hierarchy,process]  power-system=[README,paths/核卷修]
ch006  master-case=[README,four-lines]  institutions=[README,zuizheng-hierarchy,night-library]  power-system=[README,paths/核卷修,paths/执刀战修]
```

（示例块不被 skill 读取；skill 只扫 `## 条目` 节下的 ```text 代码块内容。）
```

（Step 2 的 "## 条目" 节内种子行按 Step 1 实际章数填。若 ch001 未写完，可先留空 code block。）

- [ ] **Step 3: 验证**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
test -s 九州罪证簿/planning/core/chapter-segment-map.md && echo "OK: file exists"

# 能用 rg 锚定章条目
rg -n '^ch001\s' 九州罪证簿/planning/core/chapter-segment-map.md
```

Expected: "OK: file exists" + 至少一条匹配（若 ch001 种子已填）。

- [ ] **Step 4: Commit**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git add 九州罪证簿/planning/core/chapter-segment-map.md
git commit -m "feat(jiuzhou/planning): add chapter-segment-map.md as per-chapter planning read config"
```

---

### Task 12: 更新 `context-baseline.md` §一 §三

**Files:**
- Modify: `九州罪证簿/.codex/skills/_shared/context-baseline.md:5-15` (§一)
- Modify: `九州罪证簿/.codex/skills/_shared/context-baseline.md:22-36` (§三)

- [ ] **Step 1: 更新 §一 共享 planning 基准输入清单**

找到 §一 下的文件条目，把：

```markdown
- `planning/story/master-case.md`
```

替换为：

```markdown
- `planning/story/master-case/` 目录（必读 `README.md`；其他文件按 `chapter-segment-map.md` 当章条目读取；未登记时全量回退读目录下所有文件并 warn）
```

把：

```markdown
- `planning/systems/institutions.md`
- `planning/systems/power-system.md`
```

替换为：

```markdown
- `planning/systems/institutions/` 目录（必读 `README.md`；其他文件按 `chapter-segment-map.md` 当章条目读取；未登记时全量回退并 warn）
- `planning/systems/power-system/` 目录（必读 `README.md`；其他文件按 `chapter-segment-map.md` 当章条目读取；未登记时全量回退并 warn）
- `planning/core/chapter-segment-map.md`（作为 planning 读取配置，每章先读对应行以决定上述三个目录读什么；不存在对应行时触发全量回退）
```

- [ ] **Step 2: 更新 §三 读取规则，追加 16、17 条**

在 §三 当前最末条（Task 4 Step 6 已加第 15 条"不读未来章节"；Task 2 fix 额外加了第 13、14 条）之后追加：

```markdown
16. `master-case/`、`institutions/`、`power-system/` 为**分段目录**，默认只读当前章在 `planning/core/chapter-segment-map.md` 中登记的文件；各目录的 `README.md` 为必读基线。
17. `chapter-segment-map.md` 中未登记当前 `ch_id` 时，退化为全量读对应目录下全部文件（兜底），但必须在人读版结论或产物的 warn 字段输出：`chXXX 未登记在 chapter-segment-map，本次全量回退读 planning/{master-case,institutions,power-system}`；该警告不影响 decision，但用户看到后应回填 map 条目。
```

- [ ] **Step 3: 同步更新 §三 第 3、4 条（原引用 `master-case.md`/`institutions.md`/`power-system.md` 单文件路径）**

找到 §三 第 3 条：

```markdown
3. `master-case.md`、`canon.md`、`concept.md` 校正长线位置与硬边界；以原文件为硬约束，不凭摘要替代。
```

替换为：

```markdown
3. `master-case/`（按分段目录规则读）、`canon.md`、`concept.md` 校正长线位置与硬边界；以原文件为硬约束，不凭摘要替代。
```

第 4 条：

```markdown
4. `institutions.md`、`power-system.md` 确认制度、卷宗流程、修行边界；以原文件为硬约束，不凭摘要替代。
```

替换为：

```markdown
4. `institutions/`、`power-system/`（按分段目录规则读）确认制度、卷宗流程、修行边界；以原文件为硬约束，不凭摘要替代。
```

- [ ] **Step 4: 验证**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject

# 旧单文件引用消失
rg -n 'master-case\.md|institutions\.md|power-system\.md' \
  九州罪证簿/.codex/skills/_shared/context-baseline.md \
  && echo "FAIL: still referencing single-file paths" \
  || echo "OK: all single-file refs replaced"

# 新目录 + segment-map 条款在场
rg -n 'chapter-segment-map|master-case/|institutions/|power-system/' \
  九州罪证簿/.codex/skills/_shared/context-baseline.md

# §三 第 16、17 条在场
rg -n '^16\. |^17\. ' 九州罪证簿/.codex/skills/_shared/context-baseline.md
```

Expected: 第 1 条输出 "OK: all single-file refs replaced"；第 2 条至少 4 条匹配；第 3 条 2 条匹配（16 和 17）。

- [ ] **Step 5: Commit**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git add 九州罪证簿/.codex/skills/_shared/context-baseline.md
git commit -m "refactor(jiuzhou/baseline): add §三 segment-map rules (13-15) and update §一 to reference new directory layout"
```

---

### Task 13: 更新五个 stage skill 的共享基准输入引用

**Files:**
- Modify: `九州罪证簿/.codex/skills/chapter-outline/SKILL.md`
- Modify: `九州罪证簿/.codex/skills/chapter-draft/SKILL.md`
- Modify: `九州罪证簿/.codex/skills/chapter-humanize/SKILL.md`
- Modify: `九州罪证簿/.codex/skills/chapter-review/SKILL.md`
- Modify: `九州罪证簿/.codex/skills/chapter-summary/SKILL.md`

- [ ] **Step 1: 搜索所有对旧单文件路径的引用**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
rg -n 'master-case\.md|institutions\.md|power-system\.md' 九州罪证簿/.codex/skills/
```

Expected: 列出所有命中位置。逐个改。

- [ ] **Step 2: 逐文件替换**

对每个命中文件，把：
- `master-case.md` → `master-case/`
- `institutions.md` → `institutions/`
- `power-system.md` → `power-system/`

如果旧行下文是"按范围读取"的自然语言，替换后在同句追加 `（按 chapter-segment-map.md 分段读取；未登记时全量回退并 warn）`；若旧行只是简单列表项，直接替换路径。

- [ ] **Step 3: chapter-review/SKILL.md 的 "分层读取策略" 节同步**

该 SKILL.md 的 `### 1. 必读层` / `### 3. 按需补读层` 中可能提到 `master-case.md`、`concept.md` 等路径。把 `master-case.md` 替换为 `master-case/`（其中 README 为必读层、其他段按 segment-map）。

`### 3. 按需补读层` 里若有 "关键角色大段戏：补读角色卡" / "核对州域/势力/资源：读 `planning/systems/world-bible.md`" 等条目，无需改（那些不在本 PR 拆分范围）。

- [ ] **Step 4: 验证**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject

# 所有 stage skill 再无旧路径
rg -n 'master-case\.md|institutions\.md|power-system\.md' 九州罪证簿/.codex/skills/ \
  && echo "FAIL: old paths still referenced in skills" \
  || echo "OK: all skills updated"

# 新路径引用存在
rg -n 'master-case/|institutions/|power-system/' 九州罪证簿/.codex/skills/ | head
```

Expected: 第 1 条 "OK: all skills updated"；第 2 条有多条匹配。

- [ ] **Step 5: Commit**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git add 九州罪证簿/.codex/skills/
git commit -m "refactor(jiuzhou/skills): update stage skills to reference new planning directory layout"
```

---

### Task 14: AGENTS.md / CLAUDE.md 同步检查

**Files:**
- Modify (if needed): `九州罪证簿/AGENTS.md`
- Modify (if needed): `九州罪证簿/CLAUDE.md`

- [ ] **Step 1: 搜索顶层文档是否引用旧单文件路径**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
rg -n 'master-case\.md|institutions\.md|power-system\.md' \
  九州罪证簿/AGENTS.md 九州罪证簿/CLAUDE.md
```

Expected: 列出命中位置（AGENTS.md 目录结构图里可能有）。

- [ ] **Step 2: 若 AGENTS.md 目录结构图命中，更新为新结构**

把旧的：

```text
│   ├── story/
│   │   ├── master-case.md             # 总母案（...）
│   │   └── outline.md                 # ...
```

改为：

```text
│   ├── story/
│   │   ├── master-case/               # 总母案拆分目录（README/four-lines/volumes-overview/final-verdict）
│   │   └── outline.md                 # ...
```

对 `institutions.md`、`power-system.md` 同样处理。

同步在"二、项目文件结构"相关节补一条：

```markdown
│   │   └── chapter-segment-map.md     # 章节-段映射（人工维护；skill 只读不写）
```

放在 `planning/core/` 节下、`canon.md` 附近。

- [ ] **Step 3: CLAUDE.md 若命中，只做路径替换，不改任何写作规则内容**

CLAUDE.md 的"二、信息边界"节可能引用 `planning/systems/institutions.md` 等。直接替换为目录路径即可。

- [ ] **Step 4: 验证**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
rg -n 'master-case\.md|institutions\.md|power-system\.md' \
  九州罪证簿/AGENTS.md 九州罪证簿/CLAUDE.md \
  && echo "FAIL: old paths still in top-level docs" \
  || echo "OK: docs updated"
```

Expected: "OK: docs updated"。

- [ ] **Step 5: Commit**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git add 九州罪证簿/AGENTS.md 九州罪证簿/CLAUDE.md
git commit -m "docs(jiuzhou): update AGENTS/CLAUDE references to new planning directory layout"
```

---

### Task 15: PR3 兜底与冒烟验证

**Files:** 无（验证清单归档）

- [ ] **Step 1: 静态完整性检查**

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject

# 所有旧单文件路径在整个工程中消失
rg -n 'master-case\.md|institutions\.md|power-system\.md' 九州罪证簿/ \
  | grep -v 'snapshot-after' \
  && echo "FAIL: stale refs exist (non-snapshot)" \
  || echo "OK: all live refs migrated"

# 核心术语无丢失（在拆分后的新目录全文搜索）
for term in '归真炁' '核卷修' '总册预审' '总簿' '总册库' '州册' '落簿' '待核' '校痕' '还名' '驳判' '追脉' '覆州' '定天'; do
  rg -nq "$term" 九州罪证簿/planning/ && echo "OK: $term" || echo "FAIL: $term missing"
done

# chapter-segment-map 存在且可被 rg 扫
test -s 九州罪证簿/planning/core/chapter-segment-map.md && echo "OK: map exists"
```

Expected: "OK: all live refs migrated"；14 个术语全部 "OK"；"OK: map exists"。若任一 "FAIL"，停下来 investigate。

- [ ] **Step 2: 归档 PR3 冒烟手工清单（供用户合并前跑）**

把如下清单追加到本 plan "PR3 冒烟验证" 区：

1. **分段读取生效**：在 `chapter-segment-map.md` 补一条当前在写章（例 ch005）的种子条目后，跑 `scripts/run_chapters.sh ch005 --preset fast`；对比 PR3 前后同章 token 消耗，预期下降 2000-4000 token（在 stdout log 的 token 统计里看 `input_tokens`）
2. **回退兜底**：把 map 里 ch005 条目删掉，再跑一遍同章；确认：
   - skill 仍能完成（不报 failed）
   - 人读版结论或顶层 JSON `warn` 字段包含 `ch005 未登记在 chapter-segment-map`
3. **summary-only 正确性**：跑 `from_stage=summary`（针对已批准的 ch0XX-review.md），确认 summary 不因 planning 结构变动整读回退
4. **质量不退化**：同一章在 PR3 前后（对比 `git checkout HEAD~<n>` 的 version）产出的 review 比较：
   - `article_score` 偏差 ≤ ±2 分
   - `hard_blockers` 集合相同
   - `dimension_scores` 九维每维偏差 ≤ ±1 分

若冒烟出现 score 大幅漂移或 warn 未按预期触发，回退 PR3，重新审视 segment-map 条目是否覆盖章需信息。

---

## 最终提交与 PR 汇总

每个 PR 合并前执行：

```bash
cd /Users/qingbin.zhuang/Personal/NovelProject
git log --oneline origin/main..HEAD  # 看本 PR 的 commit
git diff --stat origin/main..HEAD    # 看规模
```

PR1：`refactor(jiuzhou): extract review schema + tighten baseline §六, drop §七`（2 commits: Task 1、Task 2）
PR2：`refactor(jiuzhou/runner): trim build_prompt to runner-only rules`（3 commits: Task 4、Task 5、Task 6；Task 4 无改动时跳过）
PR3：`refactor(jiuzhou/planning): split long planning files + introduce chapter-segment-map`（8 commits: Task 8-14）

---

## PR1 冒烟验证（手工填）

（用户合并前完成并记录结果）

本 PR 合并到 main 前，用户需手工跑一次单章 review（任意已有章或新 ch），确认：

- [ ] 一章 review 输出 JSON 结构符合 `_shared/review-schema.md`
- [ ] `language_and_genre_fit` 维度评分稳定性 ≥ ±1 分（§七 删除后，风格判断退回 `CLAUDE.md` 来源）
- [ ] `schema_version: 4`、9 个 dimension 键完整

（PR1 不包含自动化冒烟测试。runner 层没改动，`scripts/test/run_chapters_test.sh` 不受影响。）

---

## PR2 冒烟验证（手工填）

- [ ] fast preset 单章 outline→review 链跑通
- [ ] 顶层 JSON 字段完整，`skills` 数组实写
- [ ] summary-only 分支规则生效，只读批准版 review
- [ ] 既有章节 review-only 重跑：score 偏差 ≤ ±2、hard_blockers 集合相同

---

## PR3 冒烟验证（手工填）

- [ ] 分段读取生效：token 消耗下降 2000-4000
- [ ] 回退兜底：map 缺条目时全量读 + warn 输出
- [ ] summary-only 正确性：summary 不被 planning 结构变动影响
- [ ] 质量不退化：PR3 前后同章 review 偏差 ≤ ±2 分、hard_blockers 集合相同

---

## 开放问题跟踪（spec O1/O2/O3）

- O1 `power-system.md` 细化拆分：在 Task 10 Step 2 按实际 section 决策；记录结论到 commit message
- O2 对"仅涉及 `other-orgs` 的宗门背景章"是否做"最小读"优化：本 plan 不处理；若出现大量此类章节再另开
- O3 掌诏项目是否同步应用：本 plan 不处理
