# Jiuzhou Skill Batch 1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tighten the first batch of `九州罪证簿` skill contracts so single-chapter pipeline runs stop rereading shared files, `draft` / `humanize` stop preempting length review, and `chapter-pipeline` explains what `effort` / `timeout_ms` mean.

**Architecture:** This implementation is a contract-first markdown edit across four existing skill files. Each task changes one skill boundary, verifies the new wording with `rg`, and avoids touching business rules, score logic, or stage ordering.

**Tech Stack:** Markdown skill specs, shell verification with `rg` and `git diff --check`

---

### Task 1: Lock Single-Chapter Shared Read Rules

**Files:**
- Modify: `九州罪证簿/.codex/skills/_shared/context-baseline.md:22-35`
- Test: command-line verification only

- [ ] **Step 1: Run a baseline check to confirm the hard no-reread language is not present**

```bash
rg -n "整文件输入|不得再次整文件重读|summary 阶段.*重读" '九州罪证簿/.codex/skills/_shared/context-baseline.md'
```

Expected: no matches for the new hard no-reread wording.

- [ ] **Step 2: Replace the current reusable-read bullets with the stricter single-chapter contract**

```md
## 三、共享读取规则

1. 先读 `planning/`，再读 `summaries/`；不得跳过 `planning/` 用 `summaries/` 反推。
2. `story/outline.md` 锚定本章预定功能与章尾钩子；`master-case.md`、`canon.md`、`concept.md` 校正长线位置与硬边界。
3. `institutions.md`、`power-system.md` 确认制度、卷宗流程、修行边界；以原文件为硬约束，不凭摘要替代。
4. 读 `planning/characters/` 必须先看 `README.md`，按其分层和加载规则执行；不得跳过。
5. 角色筛选通过 `CAST_INDEX.md` 进入，不全量读取。参考章节、卷次、`role_tier`、`load_priority`、`first_appearance`、`volume_scope`。
6. 角色卡加载顺序：`main_roles/` → 已到 `first_appearance` 的 `recurring_roles/` → 涉及旧案/亲缘时补读 `anchor_roles/` → 当前卷次的 `volume_roles/volXX/`。未到 `first_appearance` 的默认不读。
7. `rolling-summary.md` 默认回看最近章节；涉及旧伏笔时按章节号回查。
8. `continuity-dashboard.md` 只读当前状态，不反推旧正文，不替代 `planning/`。
9. `stable-facts-dashboard.md` 补充尚未人工接入 `planning/` 的长期约束事实；不覆盖 `planning/`。
10. 单章完整 pipeline 内，`planning/` 与 `summaries/` 共享文件视为稳定输入。
11. 同一章节内，只要某个共享文件已经作为“整文件输入”读过一次，后续任何 stage 都不得再次整文件重读。
12. 若必须回查，只能先定位章节标题、角色名、条目名或字段名，再做定点局部读取。
13. `summary` 阶段只做增量写入，不因写回结果触发共享基线重读。
14. 同章连续轮次默认沿用已读共享上下文；换章或新任务再重新整读共享基线。
```

- [ ] **Step 3: Tighten the shared preflight note so it matches the new contract**

```md
同章复用：单章 pipeline 内默认沿用已读共享上下文；只有换章或重新发起新任务时，才重新执行本节清单。
```

- [ ] **Step 4: Run verification to confirm the new wording exists and the old reread trigger wording is gone**

```bash
rg -n "整文件输入|不得再次整文件重读|summary 阶段只做增量写入|换章或新任务" '九州罪证簿/.codex/skills/_shared/context-baseline.md'
rg -n "共享文件更新、章节/任务切换、会话压缩、或上下文不确定时，必须重读" '九州罪证簿/.codex/skills/_shared/context-baseline.md'
```

Expected:
- First command returns the four new rule lines.
- Second command returns no matches.

- [ ] **Step 5: Commit the shared-read contract change**

```bash
git add '九州罪证簿/.codex/skills/_shared/context-baseline.md'
git commit -m "docs: lock jiuzhou shared skill reads to one pass"
```

### Task 2: Harden `chapter-draft` Length Boundaries

**Files:**
- Modify: `九州罪证簿/.codex/skills/chapter-draft/SKILL.md:47-56`
- Test: command-line verification only

- [ ] **Step 1: Run a baseline check to confirm formal length-counting bans are not already present**

```bash
rg -n "wc|awk|Python 长度脚本|长度估算当作门禁|写后多轮自校循环" '九州罪证簿/.codex/skills/chapter-draft/SKILL.md'
```

Expected: no matches for the new ban wording.

- [ ] **Step 2: Replace the current draft output rules with a stricter no-count / no-loop contract**

```md
## 输出规则

1. 确认批准版大纲（`outline_vN.md`）
2. 确认共享基线可复用；按共享基线的单章单次整读契约执行。确认章节硬规则已生效
3. 若有活跃配角修行戏，自检该角色是否有可感知变化（成长/代价/裂缝/收束）
4. **调用 `cw-prose-writing` `writer-chendong`** 做风格指导，遵守风格红线和禁止项，以大纲为基础一次写出正文
5. 写入前必须先在内存中完成全文预写与自检；本阶段写作时仍要主动守住目标字数，但不得运行 `wc`、`awk`、Python 长度脚本等正式字数统计命令；正式计数与是否因此构成 blocker，统一留给 `chapter-review` 裁决
6. `version1-raw.md` 须满足：结构完整、核心推进成立、可直接进入 anti；有配角修路信号时确认已体现，并且写作时已尽量贴住目标字数区间；允许基于篇幅体感做一次内存内调整，但不得把长度估算当作门禁或失败条件
7. 保存到 `proses/version1-raw.md`
8. 对应 review 生成前不得因 raw 自校失败创建额外 raw 文件；若预写后仍明显冗长、失衡、推进不足或配角修路信号不成立，只能在内存中继续调整；不得仅因疑似偏长 / 偏短在 `review` 前新开 `versionX+1-raw.md`
9. 落盘后自检只允许一次轻量检查；不得因长度问题触发写后多轮自校循环，也不在本阶段把字数统计当作单独门禁
10. 只有上一轮已完成 review 且用户要求继续修改时，才开启 `version2-raw.md` 等新 version
```

- [ ] **Step 3: Verify the new draft wording is present and length review still points to `chapter-review`**

```bash
rg -n '不得运行 `wc`、`awk`、Python 长度脚本|长度估算当作门禁|疑似偏长 / 偏短|写后多轮自校循环|统一留给 `chapter-review` 裁决' '九州罪证簿/.codex/skills/chapter-draft/SKILL.md'
```

Expected: matches for all five phrases in the rewritten output rules.

- [ ] **Step 4: Run a whitespace / formatting check on the edited draft file**

```bash
git diff --check -- '九州罪证簿/.codex/skills/chapter-draft/SKILL.md'
```

Expected: no output.

- [ ] **Step 5: Commit the draft boundary change**

```bash
git add '九州罪证簿/.codex/skills/chapter-draft/SKILL.md'
git commit -m "docs: tighten jiuzhou draft length boundary"
```

### Task 3: Harden `chapter-humanize` Against Length-Driven Rewrites

**Files:**
- Modify: `九州罪证簿/.codex/skills/chapter-humanize/SKILL.md:26-33`
- Test: command-line verification only

- [ ] **Step 1: Run a baseline check to confirm the humanize file does not yet ban formal counting tools**

```bash
rg -n "wc|awk|Python 长度脚本|删结构|压场景|结构性修改理由" '九州罪证簿/.codex/skills/chapter-humanize/SKILL.md'
```

Expected: no matches for the new guardrail wording.

- [ ] **Step 2: Rewrite the humanize output rules so the stage stays purely stylistic**

```md
## 输出规则

1. 复制 `versionX-raw.md` 得到 `versionX-anti.md`
2. **调用 `humanizer-zh`** 做去 AI 味润色并保存
3. `versionX-raw.md` 冻结；后续只处理 `versionX-anti.md`
4. `humanizer-zh` 只做修辞去 AI 味；不补字数、加剧情、补场景或回填解释段，也不为贴近目标区间而删结构、扩解释或压场景
5. 不得运行 `wc`、`awk`、Python 长度脚本等正式字数统计命令；正式字数统计、是否偏离目标区间以及是否构成长度 blocker，统一由 `chapter-review` 按 `versionX-anti.md` 正文本体裁决；本阶段不单独做字数门禁
6. 即使主观感觉长度偏差明显，也不得把该判断变成回写 `versionX-anti.md` 的结构性修改理由
7. 完整清洗文本先成形，再一次落盘；禁止来回改写
```

- [ ] **Step 3: Verify the humanize stage now bans formal counting and structural length edits**

```bash
rg -n '删结构、扩解释或压场景|不得运行 `wc`、`awk`、Python 长度脚本|结构性修改理由|统一由 `chapter-review`' '九州罪证簿/.codex/skills/chapter-humanize/SKILL.md'
```

Expected: four matches in the rewritten output rules.

- [ ] **Step 4: Run a whitespace / formatting check on the edited humanize file**

```bash
git diff --check -- '九州罪证簿/.codex/skills/chapter-humanize/SKILL.md'
```

Expected: no output.

- [ ] **Step 5: Commit the humanize boundary change**

```bash
git add '九州罪证簿/.codex/skills/chapter-humanize/SKILL.md'
git commit -m "docs: keep jiuzhou humanize stage length-neutral"
```

### Task 4: Define `chapter-pipeline` Preset Semantics

**Files:**
- Modify: `九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md:25-32`
- Test: command-line verification only

- [ ] **Step 1: Run a baseline check to confirm `effort` semantics are not already defined**

```bash
rg -n 'effort 语义|timeout_ms 的全局含义|draft/high|review/high' '九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md'
```

Expected: no matches for the new semantic-section wording.

- [ ] **Step 2: Insert a dedicated semantic section after `preset 加载`**

```md
## effort 与 timeout 语义

- `effort=low`：只执行该阶段必要动作，不额外展开，不做额外复核
- `effort=medium`：按该阶段既有规则完整执行，是默认标准流程
- `effort=high`：在不增加额外落盘、不增加整文件回读的前提下，多做一次“阶段关键风险”的内存内复核
- `timeout_ms` 仅表示该阶段运行预算或调度提示，不承载质量语义
- 不得因为 `timeout_ms` 较低就跳过 canonical 步骤、弱化门禁、降低评审标准或改变停机条件

## stage-specific effort 例外

- `draft/high`：正文成形后，多做一次内存内复核；重点检查结构完整性、3-5 个场景节拍是否站住、是否明显失衡或推进不足；该复核仍不得触发正式字数统计，也不得因为长度问题引发写后循环
- `review/high`：输出前，多复核一次 `hard_blockers`、`decision`、`top_actions` 是否一致，避免 blocker、结论和修改建议错位
```

- [ ] **Step 3: Keep the existing preset-loading bullets but make sure they still read as runtime parameters, not business rules**

```md
## preset 加载

- 读取 `presets.yaml`，按 `default_preset` → `preset` → prompt 显式参数 三层覆盖
- preset 只存运行参数，不存业务规则；运行参数的执行语义见下文
- 确认策略：`needs_confirm(stage) = confirm_each_stage && stage_not_in(auto_approve_stages)`
- `auto_approve_stages` 只让名单内阶段跳过确认，不影响名单外阶段
- `confirm_each_stage = false` 时所有阶段自动继续
```

- [ ] **Step 4: Verify the new semantic section is present and tied to the two intended stage-specific exceptions**

```bash
rg -n 'effort 与 timeout 语义|timeout_ms 仅表示|draft/high|review/high|运行参数的执行语义见下文' '九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md'
git diff --check -- '九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md'
```

Expected:
- First command returns matches for all five phrases.
- Second command returns no output.

- [ ] **Step 5: Commit the pipeline semantic change**

```bash
git add '九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md'
git commit -m "docs: define jiuzhou pipeline effort semantics"
```

### Task 5: Run Cross-File Verification and Finalize the Batch

**Files:**
- Modify: none
- Test: `九州罪证簿/.codex/skills/_shared/context-baseline.md`
- Test: `九州罪证簿/.codex/skills/chapter-draft/SKILL.md`
- Test: `九州罪证簿/.codex/skills/chapter-humanize/SKILL.md`
- Test: `九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md`

- [ ] **Step 1: Run one cross-file verification pass for all new contract phrases**

```bash
rg -n '不得再次整文件重读|summary 阶段只做增量写入|换章或新任务|Python 长度脚本|长度估算当作门禁|结构性修改理由|effort 与 timeout 语义|draft/high|review/high' \
  '九州罪证簿/.codex/skills/_shared/context-baseline.md' \
  '九州罪证簿/.codex/skills/chapter-draft/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-humanize/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md'
```

Expected: matches across all four files, with each new contract phrase appearing in its intended file.

- [ ] **Step 2: Run a negative check to make sure the old reread trigger language did not survive**

```bash
rg -n "共享文件更新、章节/任务切换、会话压缩、或上下文不确定时，必须重读" '九州罪证簿/.codex/skills/_shared/context-baseline.md'
```

Expected: no output.

- [ ] **Step 3: Review the exact diff for the four-file batch**

```bash
git diff -- \
  '九州罪证簿/.codex/skills/_shared/context-baseline.md' \
  '九州罪证簿/.codex/skills/chapter-draft/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-humanize/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md'
```

Expected: diff is limited to the four intended contracts with no changes to stage order, canonical paths, or review score rules.

- [ ] **Step 4: Run a final whitespace check across the four files**

```bash
git diff --check -- \
  '九州罪证簿/.codex/skills/_shared/context-baseline.md' \
  '九州罪证簿/.codex/skills/chapter-draft/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-humanize/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md'
```

Expected: no output.

- [ ] **Step 5: Commit the batch completion**

```bash
git add \
  '九州罪证簿/.codex/skills/_shared/context-baseline.md' \
  '九州罪证簿/.codex/skills/chapter-draft/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-humanize/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md'
git commit -m "docs: apply jiuzhou skill batch 1 contracts"
```
