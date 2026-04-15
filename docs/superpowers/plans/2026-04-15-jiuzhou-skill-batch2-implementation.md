# Jiuzhou Skill Batch 2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tighten `九州罪证簿` batch-2 skill contracts so `chapter-review` outputs a stricter human-readable template with blocker-to-dimension consistency rules, and `chapter-outline` stops default-loading `writer-chendong`.

**Architecture:** This batch is a narrow markdown contract update across two existing skill files. `chapter-review` gets stronger output and scoring-consistency constraints, while `chapter-outline` becomes lighter by removing a non-essential default skill load. No JSON schema changes, no weight changes, and no batch-1 boundary changes are included.

**Tech Stack:** Markdown skill specs, shell verification with `rg` and `git diff --check`

---

### Task 1: Tighten `chapter-review` Human-Readable Template

**Files:**
- Modify: `九州罪证簿/.codex/skills/chapter-review/SKILL.md:185-206`
- Test: command-line verification only

- [ ] **Step 1: Run a baseline check for the current human-readable structure wording**

```bash
rg -n '### 人读版压缩规则|### 人读版结构|\*\*章节定位\*\*|\*\*评分与过稿判定\*\*|### Machine Readable' \
  '九州罪证簿/.codex/skills/chapter-review/SKILL.md'
```

Expected: matches the current structure block so you can confirm the edit target before replacing it.

- [ ] **Step 2: Replace the current human-readable structure section with a stronger fixed-template contract**

Replace the block starting at `### 人读版压缩规则` and ending just before `### Machine Readable` with this exact text:

```md
### 人读版压缩规则

- 只保留影响"是否过稿/下一步怎么改"的信息
- 六个区块必须按固定顺序输出：`章节定位` → `上一版变化` → `一致性与风险` → `评分与过稿判定` → `优先修改建议` → `Machine Readable`
- `章节定位` 4-7 行；`上一版变化` 3 行内（无上一版固定写 `无上一版可对照`）
- `Hard Blockers` 最多 2 条、`Major Risks` / `Minor Risks` 各最多 3 条，只保留最高优先级
- 风险条目固定写法：`code | evidence | impact | fix`
- `优先修改建议` 最多 3 条，且必须与 JSON 的 `top_actions` 保持一致
- 分项得分表保留；被截短时 JSON 中 `*_total` 保留真实总数

### 人读版结构

**章节定位**
必须包含：卷、chapter_id、draft_version、outline 预定功能、上一章末态、场景类型、是否卷首/卷尾/破境章

**上一版变化**
只允许：已修 / 未修 / 新增；无上一版时固定写 `无上一版可对照`

**一致性与风险**
固定拆成：`Hard Blockers` / `Major Risks` / `Minor Risks`
每条风险都必须使用：`code | evidence | impact | fix`

**评分与过稿判定**
必须包含：正文字数、文章分、定稿判定、阈值、各级风险总数、分项得分表
若字数超区间，必须明确显示 `length_out_of_range`

**优先修改建议**
最多 3 条；内容必须与 `top_actions` 一致

### Machine Readable
```

- [ ] **Step 3: Verify the new template phrases are present**

```bash
rg -n '六个区块必须按固定顺序输出|优先修改建议|风险条目固定写法|top_actions 保持一致|每条风险都必须使用' \
  '九州罪证簿/.codex/skills/chapter-review/SKILL.md'
```

Expected: matches for all five new template constraints.

- [ ] **Step 4: Run a whitespace / formatting check on the edited review file**

```bash
git diff --check -- '九州罪证簿/.codex/skills/chapter-review/SKILL.md'
```

Expected: no output.

- [ ] **Step 5: Record the task boundary instead of committing immediately**

```bash
git diff -- '九州罪证簿/.codex/skills/chapter-review/SKILL.md'
```

Expected: diff is limited to the human-readable template section and does not touch JSON schema definitions.

### Task 2: Add Blocker-to-Dimension Mapping and Coarse Caps

**Files:**
- Modify: `九州罪证簿/.codex/skills/chapter-review/SKILL.md:123-145`
- Test: command-line verification only

- [ ] **Step 1: Run a baseline check for blocker and scoring sections**

```bash
rg -n '## Hard Blockers|## 多维评分|### 评分维度|institution_flow_error|knowledge_leak|character_break|length_out_of_range' \
  '九州罪证簿/.codex/skills/chapter-review/SKILL.md'
```

Expected: confirms the hard-blocker and scoring sections are present before inserting the mapping rules.

- [ ] **Step 2: Insert a dedicated mapping subsection between `## Hard Blockers` and `## 多维评分`**

Insert this exact block after the current hard-blocker rules paragraph and before `## 多维评分`:

```md
## Blocker 与评分维度绑定

- 只对语义直接对应的 `hard_blockers` 设置评分维度约束；不做全维度连坐降分
- `length_out_of_range` 仍主要作为门禁 blocker，不强绑评分维度上限

### 映射与上限

- `institution_flow_error`、`canon_break`
  - 对应维度：`制度链与正典一致性`
  - 命中时该维度锚点评分不得高于 `2.5 / 5`

- `power_system_violation`、`breakthrough_logic_violation`
  - 对应维度：`修行体系与能力边界`
  - 命中时该维度锚点评分不得高于 `2.5 / 5`

- `knowledge_leak`
  - 对应维度：`知识状态与信息揭示控制`
  - 命中时该维度锚点评分不得高于 `2.5 / 5`

- `character_break`
  - 对应维度：`角色声音与关系逻辑`
  - 命中时该维度锚点评分不得高于 `2.5 / 5`
```

- [ ] **Step 3: Add one consistency sentence under `### 评分维度` to force synchronized downgrade**

Insert this exact line immediately before the numbered dimension list:

```md
命中上节已绑定的 `hard_blockers` 时，必须同步下压对应评分维度；不得出现 blocker 已命中而对应维度仍给高锚点分的情况。
```

- [ ] **Step 4: Verify the mapping table and consistency sentence are present**

```bash
rg -n '## Blocker 与评分维度绑定|length_out_of_range` 仍主要作为门禁 blocker|命中时该维度锚点评分不得高于 `2.5 / 5`|对应评分维度仍给高锚点分' \
  '九州罪证簿/.codex/skills/chapter-review/SKILL.md'
```

Expected: matches for the new mapping section, the `length_out_of_range` exception, the cap rule, and the synchronized downgrade sentence.

- [ ] **Step 5: Run a whitespace / formatting check and capture the file diff**

```bash
git diff --check -- '九州罪证簿/.codex/skills/chapter-review/SKILL.md'
git diff -- '九州罪证簿/.codex/skills/chapter-review/SKILL.md'
```

Expected:
- `git diff --check` returns no output.
- The diff is still limited to human-readable template tightening and blocker/dimension consistency additions.

### Task 3: Remove `writer-chendong` from `chapter-outline`

**Files:**
- Modify: `九州罪证簿/.codex/skills/chapter-outline/SKILL.md:15-20`
- Modify: `九州罪证簿/.codex/skills/chapter-outline/SKILL.md:42-45`
- Test: command-line verification only

- [ ] **Step 1: Run a baseline check for `writer-chendong` references in `chapter-outline` and `chapter-draft`**

```bash
rg -n 'writer-chendong|cw-brainstorming' \
  '九州罪证簿/.codex/skills/chapter-outline/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-draft/SKILL.md'
```

Expected:
- `chapter-outline` still contains both `cw-brainstorming` and `writer-chendong`.
- `chapter-draft` still contains `writer-chendong`.

- [ ] **Step 2: Update `## Skill 加载顺序` in `chapter-outline`**

Change the four bullets in that section to this exact text:

```md
## Skill 加载顺序

- 起步只读本 skill、共享基线、必要角色卡与上一章尾段
- 未进入大纲阶段前不预读 `cw-brainstorming`
- 未进入评审/归档阶段前不预读 `chapter-review`、`chapter-summary`
- 本 skill 自带脑暴步骤；只用 `cw-brainstorming`，不调用 generic superpower `brainstorming`
```

- [ ] **Step 3: Update the stage action in `## 输出规则`**

Replace the current step 3 with this exact line:

```md
3. **只调用 `cw-brainstorming`** 做脑暴和节拍捕捉，遵循其最小捕捉原则；不调用 superpower `brainstorming`
```

- [ ] **Step 4: Verify `writer-chendong` is gone from `chapter-outline` but still present in `chapter-draft`**

```bash
rg -n 'writer-chendong|只调用 `cw-brainstorming`|未进入大纲阶段前不预读 `cw-brainstorming`' \
  '九州罪证簿/.codex/skills/chapter-outline/SKILL.md'
rg -n 'writer-chendong' '九州罪证簿/.codex/skills/chapter-draft/SKILL.md'
```

Expected:
- First command shows the new `cw-brainstorming` lines and no `writer-chendong` in `chapter-outline`.
- Second command still shows `writer-chendong` in `chapter-draft`.

- [ ] **Step 5: Run a whitespace / formatting check and capture the outline diff**

```bash
git diff --check -- '九州罪证簿/.codex/skills/chapter-outline/SKILL.md'
git diff -- '九州罪证簿/.codex/skills/chapter-outline/SKILL.md'
```

Expected:
- `git diff --check` returns no output.
- The diff is limited to the skill-loading bullets and the stage action line.

### Task 4: Run Batch-2 Cross-File Verification

**Files:**
- Modify: none
- Test: `九州罪证簿/.codex/skills/chapter-review/SKILL.md`
- Test: `九州罪证簿/.codex/skills/chapter-outline/SKILL.md`
- Test: `九州罪证簿/.codex/skills/chapter-draft/SKILL.md`

- [ ] **Step 1: Run one cross-file verification pass for all new batch-2 contract phrases**

```bash
rg -n '六个区块必须按固定顺序输出|优先修改建议|Blocker 与评分维度绑定|2.5 / 5|对应评分维度仍给高锚点分|只调用 `cw-brainstorming`|未进入大纲阶段前不预读 `cw-brainstorming`|writer-chendong' \
  '九州罪证簿/.codex/skills/chapter-review/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-outline/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-draft/SKILL.md'
```

Expected:
- `chapter-review` matches the new template and blocker-binding rules.
- `chapter-outline` matches the new `cw-brainstorming`-only rules.
- `chapter-draft` still matches `writer-chendong`.

- [ ] **Step 2: Run a negative check to confirm `writer-chendong` is no longer default-loaded in `chapter-outline`**

```bash
rg -n 'writer-chendong' '九州罪证簿/.codex/skills/chapter-outline/SKILL.md'
```

Expected: no output.

- [ ] **Step 3: Review the exact diff for the two-file batch**

```bash
git diff -- \
  '九州罪证簿/.codex/skills/chapter-review/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-outline/SKILL.md'
```

Expected: diff is limited to the batch-2 template/consistency tightening in `chapter-review` and the load-chain simplification in `chapter-outline`.

- [ ] **Step 4: Run a final whitespace check across the two edited files**

```bash
git diff --check -- \
  '九州罪证簿/.codex/skills/chapter-review/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-outline/SKILL.md'
```

Expected: no output.

- [ ] **Step 5: Decide commit strategy based on the dirty worktree**

```bash
git status --short -- \
  '九州罪证簿/.codex/skills/chapter-review/SKILL.md' \
  '九州罪证簿/.codex/skills/chapter-outline/SKILL.md'
```

Expected:
- If only task-local hunks remain in those two files, create a focused commit.
- If unrelated staged/unstaged hunks are still mixed in, do not force a commit in this workspace; stop after verified file diffs and let the controller decide the safest integration step.

