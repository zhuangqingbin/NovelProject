# Novel Framework Generalization Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor NovelProject from single-novel-bound to generic "engine + override" architecture, enabling one-click new novel creation and ~20-30% token reduction.

**Architecture:** Extract generic flow skeletons from 九州罪证簿's stage skills into NovelTemplate. Each novel only writes OVERRIDE.md files for book-specific rules. A new `/new-novel` interactive skill auto-generates the override layer from source material analysis.

**Tech Stack:** Markdown skills (Codex `.codex/skills/`), Bash scripts, YAML presets

---

## Phase 1: Skeleton Extraction

**Objective:** Split all 九州罪证簿 SKILL.md files into generic skeleton (NovelTemplate) + book-specific override (九州). After this phase, 九州 pipeline runs identically via: skeleton + OVERRIDE.md.

---

### Task 1: Create near-100% skeleton files — pipeline, presets, humanize, guardrails

These four files are 95%+ generic and need minimal edits.

**Files to create:**

- `NovelTemplate/.codex/skills/chapter-pipeline/SKILL.md` (skeleton, replaces 8-line stub)
- `NovelTemplate/.codex/skills/chapter-pipeline/presets.yaml` (new file)
- `NovelTemplate/.codex/skills/chapter-humanize/SKILL.md` (skeleton, replaces 9-line stub)
- `NovelTemplate/.codex/skills/_shared/guardrails-skeleton.md` (new file)

**Steps:**

- [ ] **1a. Create pipeline skeleton**

  Methodology:
  1. Read `九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md` (152 lines)
  2. Extract entire file — all sections are generic: 职责, 输入参数, preset 加载, effort 与 timeout 语义, stage-specific effort 例外, 状态机, 阶段执行契约, 上下文预算契约, review 分支, 断点续跑, 输出 JSON, 用户调用示例
  3. Replace frontmatter description with generic: `调度 outline、draft、humanize、review、summary 的整章流水线，串联门禁、版本号、确认点与断点续跑。`
  4. Add header line after `# 章节流水线总控`:
     ```
     > 本文件是通用骨架。书专属覆写见本书 `.codex/skills/chapter-pipeline/OVERRIDE.md`，执行前必须先读取。
     ```
  5. In §上下文预算契约, remove 九州专属 `continuity-dashboard.md` hot/cold zone wording — replace with: `> 覆写：本书 planning 文件默认读取范围和 continuity 分区规则见 OVERRIDE.md`
  6. Write result to `NovelTemplate/.codex/skills/chapter-pipeline/SKILL.md`

  Verification:
  - File length ~148 lines
  - Contains `> 覆写` pointer
  - Does NOT contain `九州罪证簿`

- [ ] **1b. Create presets.yaml skeleton**

  Methodology:
  1. Read `九州罪证簿/.codex/skills/chapter-pipeline/presets.yaml` if it exists; if not, construct from spec (design §迁移路径 step 5 + spec §preset 加载):
     ```yaml
     # 通用骨架 preset 配置
     # 书专属默认值在 OVERRIDE.md 中覆写 default_preset
     default_preset: standard

     presets:
       fast:
         confirm_each_stage: false
         auto_retry_on_revise: false
         max_review_retries: 0
         stages:
           outline: { effort: low }
           draft:   { effort: low }
           humanize:{ effort: low }
           review:  { effort: low }
           summary: { effort: low }

       standard:
         confirm_each_stage: true
         auto_retry_on_revise: false
         max_review_retries: 0
         stages:
           outline: { effort: medium }
           draft:   { effort: medium }
           humanize:{ effort: medium }
           review:  { effort: medium }
           summary: { effort: medium }

       deep-review:
         confirm_each_stage: true
         auto_retry_on_revise: true
         max_review_retries: 2
         stages:
           outline: { effort: medium }
           draft:   { effort: high }
           humanize:{ effort: medium }
           review:  { effort: high }
           summary: { effort: medium }
     ```
  2. Write to `NovelTemplate/.codex/skills/chapter-pipeline/presets.yaml`

  Verification:
  - File contains three presets: fast / standard / deep-review
  - Does NOT contain any 九州-specific terms

- [ ] **1c. Create humanize skeleton**

  Methodology:
  1. Read `九州罪证簿/.codex/skills/chapter-humanize/SKILL.md` (34 lines)
  2. Extract all sections — all are generic: 共享基准输入, 本 skill 专属输入, Canonical 写入纪律, 输出规则
  3. Replace frontmatter description with generic: `清洗正文原稿，输出 versionX-anti.md；不补剧情、设定或场景。`
  4. Add header line after `# 正文清洗阶段`:
     ```
     > 本文件是通用骨架。书专属 AI 腔清单与替代用语见本书 `.codex/skills/chapter-humanize/OVERRIDE.md`，执行前必须先读取。
     ```
  5. In §输出规则 step 2, replace `**调用 \`humanizer-zh\`**` with:
     `**调用 OVERRIDE.md 中指定的外部清洗 skill**（默认 \`humanizer-zh\`，本书可覆写）`
  6. Write result to `NovelTemplate/.codex/skills/chapter-humanize/SKILL.md`

  Verification:
  - File ~30 lines
  - Contains `> 覆写` / OVERRIDE pointer
  - Does NOT contain `九州罪证簿`

- [ ] **1d. Create guardrails skeleton**

  Methodology:
  1. Read `九州罪证簿/.codex/skills/_shared/guardrails.md` (30 lines)
  2. Extract entire file — all four sections are generic: 一、长度与计数, 二、Canonical 写入纪律, 三、跨阶段边界, 四、读取纪律
  3. Replace title line `# 共享 Guardrails` docstring to remove book reference: replace `《九州罪证簿》各 stage` with `各 stage`
  4. Add header:
     ```
     > 本文件是通用骨架。本书如有额外禁令，见本书 `.codex/skills/_shared/guardrails.md`。
     ```
  5. Write result to `NovelTemplate/.codex/skills/_shared/guardrails-skeleton.md`

  Verification:
  - File ~34 lines
  - Does NOT contain `九州罪证簿`
  - Contains all four original sections

**Commit after Task 1:**
```
feat: add pipeline/humanize/guardrails skeletons + presets.yaml to NovelTemplate
```

---

### Task 2: Create chapter-outline skeleton + 九州 OVERRIDE.md

**Files to create/modify:**

- `NovelTemplate/.codex/skills/chapter-outline/SKILL.md` (replaces 8-line stub)
- `九州罪证簿/.codex/skills/chapter-outline/OVERRIDE.md` (new file)

**Analysis of 九州's chapter-outline/SKILL.md (64 lines):**
- Generic sections (~60%): 共享基准输入, Skill 加载顺序, 本 skill 专属输入, 写之前必须先读, Canonical 写入纪律, 输出规则 steps 1/2/5/6/7
- 九州-specific: step 3 (`only 调用 cw-brainstorming`), step 4 (配角修路信号 five tags), step 5 (`writer-chendong` prohibition note), §执行硬约束 references to `CLAUDE.md §一~§七`

**Steps:**

- [ ] **2a. Create outline skeleton**

  Methodology:
  1. Read `九州罪证簿/.codex/skills/chapter-outline/SKILL.md` (64 lines)
  2. Extract sections: frontmatter, # 章节大纲阶段, 共享基准输入, Skill 加载顺序, 本 skill 专属输入, 写之前必须先读 (all 3 numbered items + 同章复用规则), 执行硬约束 header, 共享 Guardrails, Canonical 写入纪律, 输出规则 steps 1/2/5/6/7
  3. In extracted content:
     - Replace frontmatter description: `生成或重做单章大纲，输出 outlines/outline_vN.md。`
     - Add header after `# 章节大纲阶段`: `> 本文件是通用骨架。本书 brainstorm 约束、场景类型与 skill 选择见本书 `.codex/skills/chapter-outline/OVERRIDE.md`，执行前必须先读取。`
     - §执行硬约束 body: replace with `> 覆写：本书题材定位、叙事规则、修行战力、人物情感、风格红线见本书 CLAUDE.md 与 OVERRIDE.md。`
     - §输出规则 step 3: replace `**只调用 \`cw-brainstorming\`**…不调用 superpower \`brainstorming\`` with `**调用 OVERRIDE.md 中指定的脑暴 skill**（默认 \`cw-brainstorming\`）做脑暴和节拍捕捉，遵循其最小捕捉原则` — remove the `writer-chendong` prohibition line entirely (that goes in OVERRIDE.md)
     - §输出规则 step 4: replace the 配角修路信号 with `> 覆写：本书配角修行场面信号标签见 OVERRIDE.md（如有）`
  4. Write result to `NovelTemplate/.codex/skills/chapter-outline/SKILL.md`

  Verification:
  - Does NOT contain `cw-brainstorming` as a hard-coded only option
  - Does NOT contain `writer-chendong`
  - Does NOT contain `九州罪证簿`
  - Contains `> 覆写` pointer

- [ ] **2b. Create 九州 outline OVERRIDE.md**

  Content to include (extracted from 九州's SKILL.md, book-specific parts):
  - Header: `# chapter-outline 书专属覆写 — 《九州罪证簿》`
  - §脑暴 skill: `只调用 \`cw-brainstorming\`，不调用 generic superpower \`brainstorming\``
  - §配角修路信号: 成长/代价/裂缝/收束/展示（原 step 4 完整内容）
  - §禁用 skill: `本阶段不加载任何风格 skill，尤其不加载 \`writer-chendong\`；\`writer-chendong\` 仅在 \`chapter-draft\` 使用`
  - §执行硬约束指针: `执行层硬数字见 \`_shared/context-baseline.md\` §六；本书题材定位、叙事规则、修行战力红线、人物情感、结构长线、反 AI 腔与风格红线见 \`CLAUDE.md\` §一~§七`
  - Write to `九州罪证簿/.codex/skills/chapter-outline/OVERRIDE.md`

  Verification:
  - Contains `cw-brainstorming` as the specific choice
  - Contains 配角修路信号 five tags
  - Contains `writer-chendong` prohibition

**Commit after Task 2:**
```
feat: extract chapter-outline skeleton; add 九州 outline OVERRIDE.md
```

---

### Task 3: Create chapter-draft skeleton + 九州 OVERRIDE.md

**Files to create/modify:**

- `NovelTemplate/.codex/skills/chapter-draft/SKILL.md` (replaces 8-line stub)
- `九州罪证簿/.codex/skills/chapter-draft/OVERRIDE.md` (new file)

**Analysis of 九州's chapter-draft/SKILL.md (83 lines):**
- Generic sections (~55%): 共享基准输入, Skill 加载顺序, 本 skill 专属输入, 默认读取范围, 写之前必须先读, 轮次与预算定义, Canonical 写入纪律, 输出规则 steps 1/2/8/9/10/11/12
- 九州-specific: §执行硬约束 references, step 3 配角修路 check, step 5 (`cw-prose-writing` + `writer-chendong` hardcoded), step 6 body/prewrite, step 7 version1 success criteria with 配角修路

**Steps:**

- [ ] **3a. Create draft skeleton**

  Methodology:
  1. Read `九州罪证簿/.codex/skills/chapter-draft/SKILL.md` (83 lines)
  2. Extract sections: frontmatter, # 章节正文原稿阶段, 共享基准输入, Skill 加载顺序, 本 skill 专属输入, 默认读取范围, 写之前必须先读, 轮次与预算定义, Canonical 写入纪律, 输出规则 steps 1/2/8/9/10/11/12
  3. In extracted content:
     - Replace frontmatter description: `基于批准版大纲生成章节正文原稿，输出 versionX-raw.md。`
     - Add header after `# 章节正文原稿阶段`: `> 本文件是通用骨架。本书写法规则、写作 skill 选择与场景要求见本书 `.codex/skills/chapter-draft/OVERRIDE.md`，执行前必须先读取。`
     - §执行硬约束 body: replace with `> 覆写：本书题材定位、叙事规则、修行战力红线、人物情感、结构长线、反 AI 腔与风格红线见本书 CLAUDE.md 与 OVERRIDE.md。`
     - §输出规则 step 3: replace `若有活跃配角修行戏…` with `> 覆写：本书配角修行自检规则见 OVERRIDE.md（如有）`
     - §输出规则 step 5: replace `**调用 \`cw-prose-writing\` \`writer-chendong\`**` with `**调用 OVERRIDE.md 中指定的写作 skill**（默认 \`cw-prose-writing\`）`
     - §输出规则 step 7: replace the 配角修路信号 criteria in `version1-raw.md 须满足` with `> 覆写：本书 version1 raw 的配角修路信号要求见 OVERRIDE.md`
  4. Write result to `NovelTemplate/.codex/skills/chapter-draft/SKILL.md`

  Verification:
  - Does NOT contain `writer-chendong` as hard-coded
  - Does NOT contain `cw-prose-writing` as only option
  - Does NOT contain `九州罪证簿`
  - Contains `> 覆写` pointers at each injection point

- [ ] **3b. Create 九州 draft OVERRIDE.md**

  Content to include (book-specific parts from 九州's SKILL.md):
  - Header: `# chapter-draft 书专属覆写 — 《九州罪证簿》`
  - §写作 skill 选择: `调用 \`cw-prose-writing\` \`writer-chendong\` 做风格指导，遵守风格红线和禁止项`
  - §执行硬约束指针: `执行层硬数字见 \`_shared/context-baseline.md\` §六；本书题材定位、叙事规则、修行战力红线、人物情感、结构长线、反 AI 腔与风格红线见 \`CLAUDE.md\` §一~§七`
  - §配角修路自检 (step 3 content): `若有活跃配角修行场面，自检该角色是否有可感知变化（成长/代价/裂缝/收束）`
  - §version1 raw 成立条件 (step 7 content): `version1-raw.md 须满足：结构完整、核心推进成立、可直接进入 anti；有配角修路信号时确认已体现，并且篇幅体感不过度失衡`
  - Write to `九州罪证簿/.codex/skills/chapter-draft/OVERRIDE.md`

  Verification:
  - Contains `writer-chendong` and `cw-prose-writing` as specific choices
  - Contains 配角修路 five-tag system reference

**Commit after Task 3:**
```
feat: extract chapter-draft skeleton; add 九州 draft OVERRIDE.md
```

---

### Task 4: Create chapter-review skeleton + 九州 OVERRIDE.md

This is the largest task. 九州's chapter-review/SKILL.md is 274 lines, ~40% skeleton. The skeleton covers: invocation flow, read strategy framework, scoring mechanics, output format rules, write discipline. The override covers: all dimension definitions, all blocker definitions, passing thresholds, blocker-dimension binding, scoring calibration constraints.

**Files to create/modify:**

- `NovelTemplate/.codex/skills/chapter-review/SKILL.md` (replaces 10-line stub, target ~130 lines)
- `九州罪证簿/.codex/skills/chapter-review/OVERRIDE.md` (new file, target ~145 lines)

**Skeleton sections (lines 1-13, 32-96, 204-274 of 九州 file — framework only):**
- Frontmatter + 共享基准输入 + 本 skill 专属输入 + 输入流程
- 版本冻结与评审边界
- Canonical 写入纪律
- 分层读取策略 (framework only — 4 layer names + general rules, no 九州-specific file paths)
- 职责 paragraph
- 评审顺序 (10 steps)
- 章节定位与功能豁免 (function taxonomy + bottom-line principle)
- 正文长度裁决
- 多维评分 (scoring mechanics — anchor 0-5, formula `weighted_score = round(anchor_score / 5 * weight)`, 6 calibration anchor definitions) — dimension list replaced with pointer
- 判定规则 (structure: `pass`/`revise` + risk tiers) — specific thresholds replaced with pointer
- 输出格式 (full — all format rules are generic: 人读版压缩规则, 人读版结构, Machine Readable pointer)
- 评分原则 (6 bullets)

**Override sections (九州-specific):**
- 所有 Hard Blocker 定义 (9 blockers, lines 119-131)
- Blocker 与评分维度绑定 (维度上限规则, lines 135-155)
- 所有评分维度定义 (9 dimensions with weights, lines 163-175)
- 具体判定阈值 (通过条件 7 items, lines 178-190)
- 章节功能豁免细则 (4 bullets, lines 100-106)
- 校准约束 (4 bullets, lines 199-202)

**Steps:**

- [ ] **4a. Create review skeleton**

  Methodology:
  1. Read `九州罪证簿/.codex/skills/chapter-review/SKILL.md` (274 lines)
  2. Extract and transform:
     - Frontmatter: replace description with generic `评审清洗稿，输出带评审报告的工作稿 versionX-review.md。`
     - `# 章节统一评审` + opening note: keep as-is but replace `《九州罪证簿》` with `小说名` in opening description
     - Add header after `# 章节统一评审`:
       ```
       > 本文件是通用骨架。本书 blocker 定义、评分维度、通过阈值与功能豁免细则见本书 `.codex/skills/chapter-review/OVERRIDE.md`，执行前必须先读取。
       ```
     - 共享基准输入, 本 skill 专属输入, 输入流程: keep as-is (generic)
     - 版本冻结与评审边界, Canonical 写入纪律: keep as-is (generic)
     - §分层读取策略: keep layer names (必读层/章节定位层/按需补读层/辅助层规则) and general rules, but replace 九州-specific planning paths in layer 2 with:
       ```
       > 覆写：本书章节定位层具体读取路径见 OVERRIDE.md §分层读取策略覆写
       ```
     - §职责: keep as-is
     - §评审顺序: keep all 10 steps as-is (generic)
     - §章节定位与功能豁免: keep the "每次评审先声明" line and the "常见功能类型" list; keep "原则" paragraph; replace the 4 function-specific bullets (`破境章可放松…` etc.) with:
       ```
       > 覆写：本书功能豁免细则见 OVERRIDE.md §功能豁免细则
       ```
     - §正文长度裁决: keep all (generic — no 九州-specific numbers)
     - §Hard Blockers heading + opening line: keep; replace the 9 numbered blockers with:
       ```
       > 覆写：本书 Hard Blocker 完整定义见 OVERRIDE.md §Hard Blockers
       
       通用 hard blocker（骨架层，所有书适用）：
       1. **length_out_of_range** — chapter-review 统一计数后正文主文不在目标区间内
       2. **canon_break** — 与 planning 已坐实内容冲突；3 次以上关键术语替换可直接升 blocker
       3. **knowledge_leak** — 角色越级知道信息；推测写成坐实；深层答案抢跑
       ```
     - §Blocker 与评分维度绑定: replace with `> 覆写：本书 blocker 与评分维度绑定规则见 OVERRIDE.md §Blocker 与评分维度绑定`
     - §多维评分 header + 锚点 0-5 mechanics + 换算公式 + 6条锚点定义: keep; replace the dimension list with:
       ```
       > 覆写：本书评分维度与权重见 OVERRIDE.md §评分维度
       ```
     - §判定规则 header + 阈值说明 + result labels + risk tiers: keep structure; replace the 7 specific passing conditions with:
       ```
       > 覆写：本书通过阈值与维度最低分要求见 OVERRIDE.md §判定规则覆写
       ```
       Keep: `卷首/卷尾/破境/公开听证章从严` as generic principle
     - §校准约束: replace with `> 覆写：本书评分校准约束见 OVERRIDE.md §校准约束`
     - §输出格式 (人读版压缩规则, 人读版结构, Machine Readable): keep all as-is (fully generic)
     - §评分原则: keep all 6 bullets as-is (generic)
  3. Write result to `NovelTemplate/.codex/skills/chapter-review/SKILL.md`

  Verification:
  - File ~130 lines
  - Contains at least 5 `> 覆写` pointers (blockers, dimensions, thresholds, binding, calibration)
  - Does NOT contain `institution_flow_error` / `power_system_violation` / any 九州-specific blocker names
  - Does NOT contain `九州罪证簿` or `宁无咎` or `归真炁`
  - Does contain `length_out_of_range`, `canon_break`, `knowledge_leak` as universal blockers

- [ ] **4b. Create 九州 review OVERRIDE.md**

  Content to include (all book-specific sections from 九州's SKILL.md):
  - Header: `# chapter-review 书专属覆写 — 《九州罪证簿》`
  - §分层读取策略覆写 §章节定位层 (full content: planning paths for master-case/, concept.md, 按需补读 details)
  - §功能豁免细则 (4 bullets: 破境章/战斗章/听证章/暗线章)
  - §Hard Blockers (all 9: institution_flow_error, canon_break enhanced, power_system_violation, breakthrough_logic_violation, knowledge_leak enhanced, character_break, longline_detachment, draft_incomplete — plus enhanced length_out_of_range definition)
  - §Blocker 与评分维度绑定 (4 mappings with upper limits)
  - §评分维度 (all 9 dimensions with weights and description)
  - §判定规则覆写 (threshold 86, 7 passing conditions with specific scores)
  - §校准约束 (4 bullets)
  - Write to `九州罪证簿/.codex/skills/chapter-review/OVERRIDE.md`

  Verification:
  - Contains all 9 blocker definitions including `institution_flow_error`, `power_system_violation`
  - Contains all 9 dimension definitions with weights summing to 100
  - Contains threshold 86
  - Contains 4 blocker-dimension bindings

**Commit after Task 4:**
```
feat: extract chapter-review skeleton; add 九州 review OVERRIDE.md
```

---

### Task 5: Create chapter-summary skeleton + 九州 OVERRIDE.md

**Files to create/modify:**

- `NovelTemplate/.codex/skills/chapter-summary/SKILL.md` (replaces 9-line stub)
- `九州罪证簿/.codex/skills/chapter-summary/OVERRIDE.md` (new file)

**Analysis of 九州's chapter-summary/SKILL.md (186 lines):**
- Generic sections (~85%): 共享基线兜底, 本 skill 专属输入, 输入流程, Canonical 写入纪律, 输出一 rolling-summary format/structure/rules, 输出二 continuity-dashboard structure/rules, 输出三 stable-facts-dashboard structure/rules, 输出四 chapters_info.tsv columns (most), 非职责范围, 统一守则
- 九州-specific: TSV 示例 row (`河神借名`, `宁无咎`, `归真炁`), 统一守则 §术语 line referencing `planning/core/canon.md、institutions/、power-system/`

**Steps:**

- [ ] **5a. Create summary skeleton**

  Methodology:
  1. Read `九州罪证簿/.codex/skills/chapter-summary/SKILL.md` (186 lines)
  2. Extract entire file with minimal changes:
     - Replace frontmatter description: `在章节定稿后，增量更新 rolling summary、continuity dashboard、stable facts dashboard 与 chapters_info.tsv。`
     - Add header after `# 章节归档与摘要更新`:
       ```
       > 本文件是通用骨架。本书 continuity 字段、TSV 扩展列与术语约束见本书 `.codex/skills/chapter-summary/OVERRIDE.md`，执行前必须先读取。
       ```
     - In §输出四 chapters_info.tsv: keep all column definitions; replace the 示例行 (`ch005	河神借名	4268…`) with a generic example:
       ```tsv
       ch005	示例标题	3800	主角完成本章核心推进	第一卷	v2	88	pass	86	0	1	3	主线推进A|主线推进B	证物异常	2026-01-01 10:00:00
       ```
     - In §统一守则: replace `术语服从 \`planning/core/canon.md\`、\`institutions/\`、\`power-system/\`` with `> 覆写：术语约束与 planning 路径见 OVERRIDE.md`
  3. Write result to `NovelTemplate/.codex/skills/chapter-summary/SKILL.md`

  Verification:
  - File ~178 lines
  - Does NOT contain `九州罪证簿`, `宁无咎`, `归真炁`, `河神借名`
  - Contains `> 覆写` pointer in 统一守则
  - TSV example row has no 九州-specific content

- [ ] **5b. Create 九州 summary OVERRIDE.md**

  Content to include:
  - Header: `# chapter-summary 书专属覆写 — 《九州罪证簿》`
  - §continuity-dashboard 本书字段: 四条贯穿线、修行状态、知识边界的当前字段命名约定
  - §TSV 示例行 (九州真实示例): `ch005	河神借名	4268	宁无咎借校痕拆出河祭假案破口	第一卷·河妖卷	v2	88	pass	86	0	1	3	被抹掉的人名链|总册预审痕迹	名字异常	2026-04-12 10:23:43`
  - §术语约束指针: `术语服从 \`planning/core/canon.md\`、\`planning/systems/institutions/\`、\`planning/systems/power-system/\``
  - Write to `九州罪证簿/.codex/skills/chapter-summary/OVERRIDE.md`

  Verification:
  - Contains 九州 TSV example row
  - Contains planning path references

**Commit after Task 5:**
```
feat: extract chapter-summary skeleton; add 九州 summary OVERRIDE.md
```

---

### Task 6: Create shared skeleton files — context-baseline-skeleton.md + review-schema-skeleton.md; update 九州 shared files

**Files to create/modify:**

- `NovelTemplate/.codex/skills/_shared/context-baseline-skeleton.md` (new file, ~35 lines)
- `NovelTemplate/.codex/skills/_shared/review-schema-skeleton.md` (new file, ~70 lines)
- `九州罪证簿/.codex/skills/_shared/context-baseline.md` (modify: add skeleton pointer, keep 九州 content)
- `九州罪证簿/.codex/skills/_shared/review-dimensions.md` (new file — extract dimension block from review-schema.md)

**Steps:**

- [ ] **6a. Create context-baseline-skeleton.md**

  Methodology:
  1. Read `九州罪证簿/.codex/skills/_shared/context-baseline.md` (56 lines)
  2. Extract generic sections: §三 共享读取规则 (rules 1-16, all 16 are generic protocol), §六 执行层硬约束 header only, §八 共享 Guardrails pointer
  3. Remove §一 (book-specific planning file list) and §二 (book-specific summaries list) — replace with:
     ```markdown
     ## 一、共享 planning/ 基准输入
     
     > 覆写：本书 planning 文件清单见各书 `.codex/skills/_shared/context-baseline.md`。
     
     ## 二、共享 summaries/ 基准输入
     
     > 覆写：本书 summaries 文件清单见各书 `.codex/skills/_shared/context-baseline.md`。
     ```
  4. §六 执行层硬约束: keep header, replace body with:
     ```
     > 覆写：本书可量化硬数字（字数区间、场景节拍、推进线要求、钩子类型）见各书 `.codex/skills/_shared/context-baseline.md`。
     ```
  5. Add file header:
     ```
     # 共享上下文基线骨架
     
     > 本文件是通用骨架，定义所有书通用的共享读取协议（读序、单次整读、按需回查规则）。
     > 本书 planning 文件清单、summaries 文件清单与执行层硬数字，见本书同名文件 `_shared/context-baseline.md`。
     ```
  6. Write result to `NovelTemplate/.codex/skills/_shared/context-baseline-skeleton.md`

  Verification:
  - File ~35 lines
  - Contains all 16+ reading rules in §三
  - Does NOT contain `九州罪证簿`, `宁无咎`, `归真炁`, `3000-5000`, any 九州-specific planning paths

- [ ] **6b. Create review-schema-skeleton.md**

  Methodology:
  1. Read `九州罪证簿/.codex/skills/_shared/review-schema.md` (99 lines)
  2. Extract entire file, which is already largely generic (schema_version, stable JSON fields, body_word_count口径, etc.)
  3. In §Machine Readable 示例: replace the 九州-specific `dimension_scores` block with 5 universal base dimensions:
     ```json
     "dimension_scores": {
       "plot_coherence":         { "weight": 18, "anchor_score": 4.5, "weighted_score": 16 },
       "character_consistency":  { "weight": 13, "anchor_score": 4,   "weighted_score": 10 },
       "pacing_and_rhythm":      { "weight": 13, "anchor_score": 4.5, "weighted_score": 12 },
       "language_quality":       { "weight": 10, "anchor_score": 4.5, "weighted_score": 9  },
       "continuity_check":       { "weight": 6,  "anchor_score": 5,   "weighted_score": 6  }
     }
     ```
  4. Replace `本书特有：metadata.breakthrough_chapter…` with a general note:
     ```
     书专属 metadata 字段（可选）：由各书 `chapter-review/OVERRIDE.md` 定义，例如 `breakthrough_chapter`（bool）。
     ```
  5. In §Stable JSON Schema `dimension_scores` row description: replace with `各书评分维度键名由 OVERRIDE.md 定义；仅 weight/anchor_score/weighted_score 结构不变`
  6. Add file header:
     ```
     # Review 产物 Schema 骨架
     
     > 本文件定义所有书通用的 Machine Readable JSON 块结构与字段口径。
     > 5 个通用基础维度（占 60 分）在此定义；书专属维度（占剩余 40 分）由各书 `_shared/review-dimensions.md` 定义。
     ```
  7. Write result to `NovelTemplate/.codex/skills/_shared/review-schema-skeleton.md`

  Verification:
  - File ~75 lines
  - Does NOT contain `institution_and_canon_consistency` or any 九州-specific dimension key
  - Contains 5 universal dimension keys: `plot_coherence`, `character_consistency`, `pacing_and_rhythm`, `language_quality`, `continuity_check`
  - Does NOT contain `九州罪证簿`

- [ ] **6c. Update 九州 context-baseline.md**

  Methodology:
  1. Read `九州罪证簿/.codex/skills/_shared/context-baseline.md` (56 lines)
  2. Add at the very top (before `# 共享上下文基线`):
     ```markdown
     > **加载顺序**：先读 `NovelTemplate/.codex/skills/_shared/context-baseline-skeleton.md` 获取通用读取协议，再读本文件获取《九州罪证簿》专属 planning 文件清单、summaries 文件清单与执行层硬数字。本文件规则覆盖骨架同名规则。
     
     ```
  3. No other changes — preserve all existing content (§一~§八 intact)
  4. Write back to `九州罪证簿/.codex/skills/_shared/context-baseline.md`

  Verification:
  - File is ~60 lines (4 new lines added)
  - Contains loading order header at top
  - All original §一~§八 content preserved

- [ ] **6d. Create 九州 review-dimensions.md**

  Methodology:
  1. Read `九州罪证簿/.codex/skills/_shared/review-schema.md` (99 lines)
  2. Extract the `dimension_scores` block from the JSON example (lines ~36-47) — the 9 九州-specific dimension keys with weights
  3. Create a structured reference document:
     ```markdown
     # Review 评分维度 — 《九州罪证簿》
     
     > 本文件定义《九州罪证簿》的完整评分维度，覆盖 review-schema-skeleton.md 中的通用基础维度。
     > chapter-review/OVERRIDE.md 引用本文件作为维度权威来源。
     
     ## 评分维度（满分 100 分）
     
     | 维度键名 | 中文名称 | 权重 | 说明 |
     | --- | --- | --- | --- |
     | institution_and_canon_consistency | 制度链与正典一致性 | 18 | … |
     | power_system_and_boundary | 修行体系与能力边界 | 13 | … |
     | knowledge_state_and_reveal_control | 知识状态与信息揭示控制 | 13 | … |
     | character_voice_and_relationship_logic | 角色声音与关系逻辑 | 14 | … |
     | casefeel_and_substantive_progress | 案感与实质推进 | 10 | … |
     | chapter_structure_and_hook | 章节结构与钩子 | 8 | … |
     | longline_and_dossier_progress | 长线推进与卷宗状态价值 | 10 | … |
     | pacing_and_growth_signal | 节奏与成长感知 | 6 | … |
     | language_and_genre_fit | 语言质感与类型贴合 | 8 | … |
     ```
  4. Include the full description for each dimension (from chapter-review/SKILL.md §多维评分 lines 166-175)
  5. Write to `九州罪证簿/.codex/skills/_shared/review-dimensions.md`

  Verification:
  - Contains all 9 dimension keys with weights summing to 100 (18+13+13+14+10+8+10+6+8=100)
  - Matches weights in chapter-review/OVERRIDE.md (from Task 4b)

**Commit after Task 6:**
```
feat: add context-baseline-skeleton + review-schema-skeleton; create 九州 review-dimensions.md; update 九州 context-baseline loading header
```

---

### Task 7: Create minimal OVERRIDE.md files for pipeline + humanize; sync AGENTS.md

These two skills are 95%+ skeleton so their overrides are very short.

**Files to create/modify:**

- `九州罪证簿/.codex/skills/chapter-pipeline/OVERRIDE.md` (new, ~15 lines)
- `九州罪证簿/.codex/skills/chapter-humanize/OVERRIDE.md` (new, ~25 lines)
- `九州罪证簿/AGENTS.md` (update §一 skill references to mention OVERRIDE.md)

**Steps:**

- [ ] **7a. Create 九州 pipeline OVERRIDE.md**

  Content:
  ```markdown
  # chapter-pipeline 书专属覆写 — 《九州罪证簿》
  
  > 本文件覆写 NovelTemplate/.codex/skills/chapter-pipeline/SKILL.md 中标注 `> 覆写` 的注入点。
  
  ## preset 默认值
  
  - `default_preset: standard`
  - 与骨架 presets.yaml 相同，无额外覆写
  
  ## 上下文预算默认范围
  
  - `planning/story/outline.md` 默认只读当前章条目、前后各 2 章条目与当前卷卷首概述段
  - `rolling-summary.md` 默认只读 `读取约定`、`前情压缩`、`近章详细`
  - `continuity-dashboard.md` 默认只读热区
  ```

  Write to `九州罪证簿/.codex/skills/chapter-pipeline/OVERRIDE.md`

- [ ] **7b. Create 九州 humanize OVERRIDE.md**

  Content (book-specific AI腔清单, extracted from CLAUDE.md §七):
  ```markdown
  # chapter-humanize 书专属覆写 — 《九州罪证簿》
  
  > 本文件覆写 NovelTemplate/.codex/skills/chapter-humanize/SKILL.md 中标注 `> 覆写` 的注入点。
  
  ## 外部清洗 skill
  
  调用 `humanizer-zh` 做去 AI 味润色。
  
  ## 本书专属 AI 腔清单
  
  以下词句出现即标记，替换成更具体、更有画面的写法（完整清单见 CLAUDE.md §七）：
  
  - 心中暗道 / 不禁 / 竟然（频繁堆叠时）
  - 嘴角勾起一抹弧度 / 深邃的眸子
  - 淡淡地说 / 缓缓地说道 / 微微一笑
  - 他们交手数十招 / 此事果然不简单
  - 他的眼神愈发冰冷 / 天地为之色变（滥用时）/ 威压席卷四方（滥用时）
  
  ## 禁忌
  
  - 不改情节、不调长度、不做结构级调整
  - 完整清洗文本先成形，再一次落盘；禁止来回改写
  ```

  Write to `九州罪证簿/.codex/skills/chapter-humanize/OVERRIDE.md`

- [ ] **7c. Update 九州 AGENTS.md**

  Methodology:
  1. Read `九州罪证簿/AGENTS.md`
  2. In §一 职责边界, add one line after each skill entry (e.g. after `.codex/skills/chapter-outline/`):
     ```
     - `.codex/skills/chapter-outline/OVERRIDE.md`：本书 outline 阶段书专属规则（覆写骨架注入点）。
     ```
     Do this for all 5 stage skills + pipeline.
  3. In §六 长期约束, add a new bullet:
     ```
     - `NovelTemplate/.codex/skills/<stage>/SKILL.md` 是通用骨架；各阶段执行前，先读骨架，再读本书 `OVERRIDE.md`，OVERRIDE 规则优先。
     ```
  4. Write back to `九州罪证簿/AGENTS.md`

  Verification:
  - AGENTS.md mentions OVERRIDE.md for all 6 skill directories
  - Loading order principle is documented in §六

**Commit after Task 7:**
```
feat: add 九州 pipeline/humanize OVERRIDE.md; update AGENTS.md with OVERRIDE loading references
```

---

### Task 8: Phase 1 validation

- [ ] **8a. Run existing test to confirm 九州 pipeline is unbroken**

  ```bash
  cd /Users/qingbin.zhuang/Personal/NovelProject
  bash scripts/test/run_chapters_test.sh
  ```

  Expected: all tests pass. If tests fail, diff the failing skill against its pre-change version and fix.

- [ ] **8b. Spot-check skeleton files for leakage**

  ```bash
  # Check no 九州-specific terms leaked into NovelTemplate skeletons
  grep -rn "九州罪证簿\|宁无咎\|归真炁\|卫听雪\|institution_flow_error\|power_system_violation\|河妖卷" \
    /Users/qingbin.zhuang/Personal/NovelProject/NovelTemplate/.codex/skills/
  ```

  Expected: zero matches.

- [ ] **8c. Spot-check 九州 OVERRIDE files are present**

  ```bash
  ls /Users/qingbin.zhuang/Personal/NovelProject/九州罪证簿/.codex/skills/*/OVERRIDE.md \
     /Users/qingbin.zhuang/Personal/NovelProject/九州罪证簿/.codex/skills/_shared/review-dimensions.md
  ```

  Expected: 6 OVERRIDE.md files + 1 review-dimensions.md.

- [ ] **8d. Spot-check skeleton OVERRIDE pointers**

  ```bash
  grep -rn "覆写" /Users/qingbin.zhuang/Personal/NovelProject/NovelTemplate/.codex/skills/ | wc -l
  ```

  Expected: at least 15 pointer lines across all skeleton files.

**Commit after Task 8:**
```
test: Phase 1 validation — skeleton extraction complete, 九州 pipeline unbroken
```

---

## Phase 2: /new-novel Skill

**Objective:** Create an interactive 8-question skill that scaffolds a complete new novel directory from NovelTemplate in under 5 minutes.

---

### Task 9: Create the `/new-novel` Codex skill

**File to create:**

- `NovelProject/.codex/skills/new-novel/SKILL.md` (new file, ~120 lines)

**Steps:**

- [ ] **9a. Verify target directory**

  ```bash
  ls /Users/qingbin.zhuang/Personal/NovelProject/.codex/skills/
  ```

  Create `.codex/skills/new-novel/` directory if absent.

- [ ] **9b. Create new-novel SKILL.md**

  Content structure:

  ```markdown
  ---
  name: new-novel
  description: >
    交互式新书脚手架。通过 8 个问题收集书名、题材、原文/大纲、字数区间、主角数量与体系信息，
    从 NovelTemplate 生成完整新书目录结构，并按原文分析填充 planning、OVERRIDE.md 与 CLAUDE.md。
  ---
  
  # 新书脚手架
  
  ## 交互流程（8 问）
  
  按顺序逐问，不得跳问；每问等待用户答复后再问下一问。
  
  Q1: 书名？（用于目录名和全局替换）
  Q2: 题材关键词？（修仙/宫斗/悬疑/都市/科幻/其他自填）
  Q3: 原文/大纲在哪？
      (a) 已放在 context/origin/，请分析
      (b) 我现在粘贴
      (c) 没有，从空白开始
  Q4: 预期章节字数区间？（默认 3000-5000；直接回车接受默认）
  Q5: 主角数量？（1 / 2 双主角 / 群像）
  Q6: 是否有独立的修行/能力体系需要建模？（是/否）
  Q7: 是否有独立的制度/组织体系需要建模？（是/否）
  Q8: 确认生成？
      展示将创建的文件清单（目录树），用户输入"确认"后执行；输入"取消"则退出。
  
  ## Step 1：目录骨架（确定性，Q8 确认后立即执行）
  
  从 NovelTemplate 复制以下结构到 `NovelProject/<书名>/`：
  
  - `.codex/skills/<stage>/OVERRIDE.md`（空白模板，各 stage 一份）
  - `.codex/skills/_shared/context-baseline.md`（骨架部分预填，planning 文件清单留 `[待填充]`）
  - `planning/core/concept.md`（模板）
  - `planning/core/canon.md`（空）
  - `planning/core/chapter-segment-map.md`（空表头）
  - `planning/story/outline.md`（模板）
  - `planning/story/master-case/README.md`（模板）
  - `planning/characters/README.md`（模板）
  - `planning/characters/CAST_INDEX.md`（空表头）
  - `planning/systems/`（空目录）
  - `summaries/rolling-summary.md`（空）
  - `summaries/continuity-dashboard.md`（空）
  - `summaries/stable-facts-dashboard.md`（空）
  - `summaries/chapters_info.tsv`（表头行）
  - `scripts/run_chapters.sh`（薄包装，指向 scripts/run_chapters_core.sh）
  - `AGENTS.md`（骨架，书名替换）
  - `CLAUDE.md`（骨架，书名替换，写法规则留 `[待填充]`）
  
  Q6=是 → 创建 `planning/systems/power-system/README.md`（模板）
  Q7=是 → 创建 `planning/systems/institutions/README.md`（模板）
  
  全局替换：将所有文件中 `小说名` 替换为 Q1 书名。
  
  ## Step 2：内容分析 + 填充（Q3=(a)或(b) 时执行）
  
  1. 读取 `context/origin/` 全部文件（Q3=a）或用户粘贴内容（Q3=b）
  2. 调用 `story-five-elements` 一次性分析题材/梗概/人物/关系/情节点
  3. 调用 `story-outliner` + `plot-keypoints` 提炼主线结构
  4. 调用 `character-profile` + `character-relationships` 提炼角色卡和关系网
  5. 按分析结果填充 planning 各文件；不确定内容标 `[待确认]`
  6. Q6=是 → 生成 `planning/systems/power-system/README.md`（填充内容）
  7. Q7=是 → 生成 `planning/systems/institutions/README.md`（填充内容）
  8. 从原文风格分析生成 `CLAUDE.md`（写法规则、术语表、反 AI 腔清单）
  9. 如果生成了 power-system 或 institutions 且行数 > 200，建议拆分子目录
  
  Q3=(c) 时：跳过 Step 2，所有 planning 文件保留为模板骨架 + `[待填充]`。
  
  ## Step 3：覆写片段生成 + baseline 联动
  
  1. 生成 5 个 OVERRIDE.md：
     - `chapter-review/OVERRIDE.md`：5 个通用基础维度 + 根据题材推断的专属维度（共 100 分）
     - `chapter-draft/OVERRIDE.md`：外部 skill = `cw-prose-writing`（默认）
     - `chapter-outline/OVERRIDE.md`：场景类型表（从原文提炼或按题材默认模板）
     - `chapter-humanize/OVERRIDE.md`：本书 AI 腔清单（从 CLAUDE.md §反AI腔同步）
     - `chapter-summary/OVERRIDE.md`：continuity 字段定义（从 planning 提炼）
  2. 更新 `_shared/context-baseline.md`：把实际生成的 planning 文件清单填入 §一
  
  ## 输出
  
  完成后输出：
  
  ```
  已创建 <书名>/
    planning/: N 个文件（M 个标 [待确认]）
    .codex/skills/: 5 个 OVERRIDE.md + pipeline/humanize/pipeline OVERRIDE.md
    CLAUDE.md: 已填充（K 处 [待确认]）
    AGENTS.md: 已填充
  
  建议下一步：
  1. review planning/ 下标 [待确认] 的内容
  2. review CLAUDE.md 的写法规则和术语表
  3. 确认后跑 scripts/run_chapters.sh ch001 --preset fast 测试
  ```
  
  ## 加载顺序说明（写入 AGENTS.md 中）
  
  各 stage 执行时：
  1. 读 `NovelTemplate/.codex/skills/<stage>/SKILL.md`（骨架）
  2. 读 `本书/.codex/skills/<stage>/OVERRIDE.md`（覆写）
  3. 读 `本书/.codex/skills/_shared/context-baseline.md`
  4. 覆写规则 > 骨架规则 > 全局 CLAUDE.md
  ```

  Write to `/Users/qingbin.zhuang/Personal/NovelProject/.codex/skills/new-novel/SKILL.md`

  Verification:
  - File exists and contains all 8 questions
  - Contains Step 1/2/3 sections
  - Contains output template
  - Does NOT hardcode any 九州-specific content

**Commit after Task 9:**
```
feat: add /new-novel interactive scaffolding skill
```

---

### Task 10: Upgrade scripts/new_novel.sh

**Note:** `scripts/new_novel.sh` does not currently exist (checked via glob). This task creates it.

**File to create:**

- `/Users/qingbin.zhuang/Personal/NovelProject/scripts/new_novel.sh`

**Steps:**

- [ ] **10a. Create new_novel.sh**

  Methodology: Create a thin shell wrapper that reminds the user to invoke the `/new-novel` Codex skill.

  ```bash
  #!/usr/bin/env bash
  # new_novel.sh — 新书脚手架入口
  # 实际执行由 Codex /new-novel skill 完成
  
  set -euo pipefail
  
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
  
  echo "《新书脚手架》"
  echo ""
  echo "请在 Codex 中调用 /new-novel skill 启动交互式向导。"
  echo ""
  echo "Skill 位置: $PROJECT_ROOT/.codex/skills/new-novel/SKILL.md"
  echo ""
  echo "向导完成后，新书目录将创建在: $PROJECT_ROOT/<书名>/"
  echo ""
  echo "如需直接创建空白骨架（跳过 AI 分析），也可手动复制 NovelTemplate/："
  echo "  cp -r $PROJECT_ROOT/NovelTemplate $PROJECT_ROOT/<书名>"
  ```

  Write to `/Users/qingbin.zhuang/Personal/NovelProject/scripts/new_novel.sh`
  Run: `chmod +x /Users/qingbin.zhuang/Personal/NovelProject/scripts/new_novel.sh`

  Verification:
  - File is executable
  - `bash /Users/qingbin.zhuang/Personal/NovelProject/scripts/new_novel.sh` exits 0 and prints usage

**Commit after Task 10:**
```
feat: add scripts/new_novel.sh entry point for /new-novel skill
```

---

### Task 11: Phase 2 validation

- [ ] **11a. Verify skill file exists and is well-formed**

  ```bash
  ls /Users/qingbin.zhuang/Personal/NovelProject/.codex/skills/new-novel/SKILL.md
  wc -l /Users/qingbin.zhuang/Personal/NovelProject/.codex/skills/new-novel/SKILL.md
  ```

  Expected: file exists, 100+ lines.

- [ ] **11b. Verify script is executable**

  ```bash
  bash /Users/qingbin.zhuang/Personal/NovelProject/scripts/new_novel.sh
  ```

  Expected: exits 0, prints usage message.

- [ ] **11c. Dry-run: confirm skill references valid skills**

  ```bash
  grep -n "story-five-elements\|story-outliner\|plot-keypoints\|character-profile\|character-relationships\|cw-prose-writing\|humanizer-zh" \
    /Users/qingbin.zhuang/Personal/NovelProject/.codex/skills/new-novel/SKILL.md
  ```

  Expected: all 7 skill names appear at least once.

**Commit after Task 11:**
```
test: Phase 2 validation — /new-novel skill and script verified
```

---

## Phase 3: Token Optimization

**Objective:** Eliminate CLAUDE.md/OVERRIDE.md duplication, optimize summary invocation token budget, add outline-driven segment-map suggestion, add characters on-demand loading.

---

### Task 12: CLAUDE.md / OVERRIDE.md dedup audit + fix

**Steps:**

- [ ] **12a. Audit duplicated content**

  ```bash
  # Find content in 九州 OVERRIDE.md files that duplicates CLAUDE.md sections
  for f in /Users/qingbin.zhuang/Personal/NovelProject/九州罪证簿/.codex/skills/*/OVERRIDE.md; do
    echo "=== $f ==="
    wc -l "$f"
  done
  ```

  Then manually compare:
  - `chapter-humanize/OVERRIDE.md` §本书专属 AI 腔清单 vs `CLAUDE.md §七.二`
  - `chapter-outline/OVERRIDE.md` §执行硬约束指针 vs `context-baseline.md §六`
  - `chapter-draft/OVERRIDE.md` §执行硬约束指针 vs `context-baseline.md §六`

- [ ] **12b. Replace duplicated content with CLAUDE.md pointers**

  For each duplication found in step 12a:
  - If OVERRIDE.md repeats a full list already in CLAUDE.md: replace the list with a pointer:
    `> 完整清单见 CLAUDE.md §[section number and name]`
  - If OVERRIDE.md repeats a rule already in context-baseline.md: replace with:
    `> 完整规则见 \`_shared/context-baseline.md\` §[section]`
  - Keep only what is genuinely OVERRIDE-specific (skill choice, threshold, dimension weights)

  Target: each OVERRIDE.md should reference but not repeat content from CLAUDE.md/context-baseline.md.

  Verification:
  - No paragraph of 3+ lines in any OVERRIDE.md should appear verbatim in CLAUDE.md
  - Each OVERRIDE.md should be shorter after this step

- [ ] **12c. Verify no regression in 九州 content**

  ```bash
  # Check that chapter-review/OVERRIDE.md still has all 9 blockers
  grep -c "hard_blocker\|blocker" /Users/qingbin.zhuang/Personal/NovelProject/九州罪证簿/.codex/skills/chapter-review/OVERRIDE.md
  
  # Check that chapter-review/OVERRIDE.md still has dimension weights summing correctly
  grep "weight" /Users/qingbin.zhuang/Personal/NovelProject/九州罪证簿/.codex/skills/chapter-review/OVERRIDE.md
  ```

  Expected: 9+ blocker references; weights still present.

**Commit after Task 12:**
```
refactor: dedup OVERRIDE.md content — replace CLAUDE.md repeats with section pointers
```

---

### Task 13: Summary prompt inline review JSON + segment-map auto-suggest + characters on-demand

Three micro-optimizations to reduce token consumption.

**Steps:**

- [ ] **13a. Inline review JSON in chapter-summary**

  Target file: `九州罪证簿/.codex/skills/chapter-summary/SKILL.md`

  Methodology:
  1. Read `九州罪证簿/.codex/skills/chapter-summary/SKILL.md`
  2. In §本 skill 专属输入, add a bullet after `批准版评审稿：manuscript/chapters/chXXX/proses/versionX-review.md`:
     ```
     - 从批准版 review 中只需读取以下核心字段（不需整读）：
       `metadata.chapter_id`、`metadata.volume`、`metadata.draft_version`、`metadata.body_word_count`、
       `article_score`、`decision`、`threshold`、`hard_blockers_total`、`major_risks_total`、`minor_risks_total`、
       `top_actions`、`metadata.outline_function`（供 one_line_summary 参考）
     ```
  3. In §输入流程, after step 1, add:
     ```
     Fast-path JSON 读取：如果 versionX-review.md 末尾已有标准 Machine Readable JSON 块，
     优先只解析该 JSON 块提取上列字段；只有字段缺失或 JSON 损坏时才回读正文。
     ```
  4. Write back to `九州罪证簿/.codex/skills/chapter-summary/SKILL.md`

  Verification:
  - File contains "Fast-path JSON" instruction
  - File lists 11 specific field names for targeted reading

- [ ] **13b. Add segment-map auto-suggest rule to chapter-outline**

  Target file: `九州罪证簿/.codex/skills/chapter-outline/OVERRIDE.md`

  Methodology:
  1. Read `九州罪证簿/.codex/skills/chapter-outline/OVERRIDE.md`
  2. Add a new section at the end:
     ```markdown
     ## segment-map 建议条目
     
     大纲写完后，在输出末尾附加一段"建议 segment-map 条目"，格式：
     
     ```
     建议 chapter-segment-map.md 条目（供人工确认后填入）：
     chXXX: master-case/<file1>.md, institutions/<file2>.md, power-system/<file3>.md
     ```
     
     根据本章涉及的案件分支、制度操作与修行场面推断，不确定时写 `?`。
     本条目只是建议；人工填入 chapter-segment-map.md 后生效。
     ```
  3. Write back to `九州罪证簿/.codex/skills/chapter-outline/OVERRIDE.md`

  Verification:
  - File contains "segment-map 建议条目" section

- [ ] **13c. Add characters on-demand rule to chapter-outline OVERRIDE.md**

  Target file: `九州罪证簿/.codex/skills/chapter-outline/OVERRIDE.md`

  Methodology:
  1. Read `九州罪证簿/.codex/skills/chapter-outline/OVERRIDE.md` (just updated in 13b)
  2. Add a new section:
     ```markdown
     ## 本章涉及角色声明
     
     大纲输出中必须显式列出"本章出场角色"清单（角色名，逐行列出）。
     下游 chapter-draft 只需加载该清单中的角色卡，不加载全部角色卡。
     格式：
     
     ```
     本章出场角色：
     - 宁无咎
     - [配角名]
     ```
     ```
  3. Write back to `九州罪证簿/.codex/skills/chapter-outline/OVERRIDE.md`

  Verification:
  - File contains "本章出场角色" declaration rule

- [ ] **13d. Update chapter-draft OVERRIDE.md to consume outline character list**

  Target file: `九州罪证簿/.codex/skills/chapter-draft/OVERRIDE.md`

  Methodology:
  1. Read `九州罪证簿/.codex/skills/chapter-draft/OVERRIDE.md`
  2. Add a rule in §角色读取:
     ```markdown
     ## 角色卡按需加载
     
     写正文前，先从批准版大纲的"本章出场角色"清单确认本章角色；
     只读取清单中角色的角色卡，不整读 `planning/characters/`。
     如大纲未提供该清单，回退到 `CAST_INDEX.md` 筛选。
     ```
  3. Write back to `九州罪证簿/.codex/skills/chapter-draft/OVERRIDE.md`

  Verification:
  - File contains "角色卡按需加载" rule

**Commit after Task 13:**
```
feat: add summary fast-path JSON, segment-map auto-suggest, and characters on-demand loading
```

---

### Task 14: Phase 3 validation

- [ ] **14a. Run test suite**

  ```bash
  cd /Users/qingbin.zhuang/Personal/NovelProject
  bash scripts/test/run_chapters_test.sh
  ```

  Expected: all tests pass.

- [ ] **14b. Token budget spot-check — count lines in key files**

  ```bash
  echo "=== Skeleton sizes ==="
  wc -l /Users/qingbin.zhuang/Personal/NovelProject/NovelTemplate/.codex/skills/*/SKILL.md \
         /Users/qingbin.zhuang/Personal/NovelProject/NovelTemplate/.codex/skills/_shared/*.md
  
  echo "=== 九州 OVERRIDE sizes ==="
  wc -l /Users/qingbin.zhuang/Personal/NovelProject/九州罪证簿/.codex/skills/*/OVERRIDE.md \
         /Users/qingbin.zhuang/Personal/NovelProject/九州罪证簿/.codex/skills/_shared/*.md
  
  echo "=== 九州 original SKILL.md sizes (should be <= skeleton + override) ==="
  wc -l /Users/qingbin.zhuang/Personal/NovelProject/九州罪证簿/.codex/skills/*/SKILL.md
  ```

  Expected: Each skeleton is materially shorter than the original 九州 SKILL.md it replaces; each OVERRIDE.md is focused on book-specific content only.

- [ ] **14c. Final leakage check**

  ```bash
  grep -rn "九州罪证簿\|宁无咎\|归真炁\|卫听雪\|institution_flow_error\|power_system_violation" \
    /Users/qingbin.zhuang/Personal/NovelProject/NovelTemplate/.codex/skills/
  ```

  Expected: zero matches.

- [ ] **14d. Final structural check**

  ```bash
  # All 6 stage directories in NovelTemplate have SKILL.md
  ls /Users/qingbin.zhuang/Personal/NovelProject/NovelTemplate/.codex/skills/chapter-*/SKILL.md
  
  # All 6 stage directories in 九州 have OVERRIDE.md
  ls /Users/qingbin.zhuang/Personal/NovelProject/九州罪证簿/.codex/skills/chapter-*/OVERRIDE.md \
     /Users/qingbin.zhuang/Personal/NovelProject/九州罪证簿/.codex/skills/chapter-pipeline/OVERRIDE.md
  
  # Shared skeleton files exist
  ls /Users/qingbin.zhuang/Personal/NovelProject/NovelTemplate/.codex/skills/_shared/
  ```

  Expected: 6 skeleton SKILL.md + presets.yaml + 3 shared files; 6 九州 OVERRIDE.md + review-dimensions.md.

**Commit after Task 14:**
```
test: Phase 3 validation — token optimization complete, full test suite passes
```

---

## Summary

### File Inventory After Completion

**New files in NovelTemplate:**
- `.codex/skills/chapter-pipeline/SKILL.md` (skeleton, replaces stub)
- `.codex/skills/chapter-pipeline/presets.yaml` (new)
- `.codex/skills/chapter-outline/SKILL.md` (skeleton, replaces stub)
- `.codex/skills/chapter-draft/SKILL.md` (skeleton, replaces stub)
- `.codex/skills/chapter-humanize/SKILL.md` (skeleton, replaces stub)
- `.codex/skills/chapter-review/SKILL.md` (skeleton, replaces stub)
- `.codex/skills/chapter-summary/SKILL.md` (skeleton, replaces stub)
- `.codex/skills/_shared/context-baseline-skeleton.md` (new)
- `.codex/skills/_shared/review-schema-skeleton.md` (new)
- `.codex/skills/_shared/guardrails-skeleton.md` (new)

**New files in 九州罪证簿:**
- `.codex/skills/chapter-pipeline/OVERRIDE.md` (new)
- `.codex/skills/chapter-outline/OVERRIDE.md` (new)
- `.codex/skills/chapter-draft/OVERRIDE.md` (new)
- `.codex/skills/chapter-humanize/OVERRIDE.md` (new)
- `.codex/skills/chapter-review/OVERRIDE.md` (new)
- `.codex/skills/chapter-summary/OVERRIDE.md` (new)
- `.codex/skills/_shared/review-dimensions.md` (new)

**Modified files in 九州罪证簿:**
- `.codex/skills/_shared/context-baseline.md` (loading header added)
- `.codex/skills/chapter-outline/OVERRIDE.md` (segment-map + character list rules added in Task 13)
- `.codex/skills/chapter-draft/OVERRIDE.md` (character on-demand rule added in Task 13)
- `.codex/skills/chapter-summary/SKILL.md` (fast-path JSON added in Task 13)
- `AGENTS.md` (OVERRIDE.md references added)

**New files in NovelProject root:**
- `.codex/skills/new-novel/SKILL.md` (new)
- `scripts/new_novel.sh` (new)

### Phase Dependencies

```
Phase 1 (Tasks 1-8, skeleton extraction)
  └── Phase 2 (Tasks 9-11, /new-novel skill)
  └── Phase 3 (Tasks 12-14, token optimization)  ← can run in parallel with Phase 2
```

Phase 2 and Phase 3 can start independently once Phase 1 is complete. If running sequentially, do Phase 2 → Phase 3.

### Rollback

If Phase 1 causes a regression in 九州's pipeline: the 九州 SKILL.md files are unchanged (new content is in OVERRIDE.md files). Rollback is simply removing the OVERRIDE.md files and ensuring nothing in the pipeline tries to load them. The existing SKILL.md files remain the single source of truth until OVERRIDE.md loading is explicitly wired in.
