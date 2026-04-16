# Outline Context Snapshot Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 让 `chapter-outline` 在写出章节大纲时同步落盘 per-chapter context snapshot；让 `chapter-draft` / `chapter-review` / `chapter-summary` 只消费 snapshot 而不再重读 planning/summaries；让 `chapter-humanize` 只消费 raw，完全脱钩 planning 层。

**Architecture:** 修改 `九州罪证簿/.codex/skills/` 下 7 个 skill 的 markdown 指令。snapshot 文件生成由 outline 阶段 LLM 按新指令执行；downstream 阶段 LLM 按新读取规则执行；兼容层保留对 ch001-ch005 的 fallback 路径。

**Tech Stack:** Markdown (SKILL.md), bash (验证 grep), git (提交)。无代码/测试框架。

**Spec:** `docs/superpowers/specs/2026-04-16-outline-context-snapshot-design.md`

**Verification model:** 本项目所有 skill 都是 markdown 指令，"测试"方式是（a）`grep` 确认文件内容包含/不包含特定片段；（b）在 ch006 上实际跑 pipeline 观察行为；（c）对 ch001 跑 summary 验证兼容层。每个 task 内包含 grep 级验证；跨 task 的 pipeline 级验证集中到 Task 8-9。

---

## File Map

| 文件 | 本次改动性质 |
|------|------------|
| `九州罪证簿/.codex/skills/_shared/context-baseline.md` | Task 1：作用域收窄 + 新增 §snapshot 产出规范 |
| `九州罪证簿/.codex/skills/chapter-outline/SKILL.md` | Task 2：输出规则新增"落盘 snapshot"步骤 |
| `九州罪证簿/.codex/skills/chapter-draft/SKILL.md` | Task 3：默认读取范围改为 snapshot + 专属产物 + 兼容探测 |
| `九州罪证簿/.codex/skills/chapter-review/SKILL.md` | Task 4：分层读取策略改写；`canon_break` 定义更新 |
| `九州罪证簿/.codex/skills/chapter-summary/SKILL.md` | Task 5：共享基线兜底收紧；输入流程改按 snapshot |
| `九州罪证簿/.codex/skills/chapter-humanize/SKILL.md` | Task 6：共享基线依赖删除，仅读 raw |
| `九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md` | Task 7：上下文预算契约改按 snapshot 模式 |

---

## Precondition

- 当前分支 `main`，工作区干净（或可容纳本次改动）
- 已完成 D 阶段 outline.md 瘦索引拆分（git log 能看到 `planning/story/outline_volumes/` 目录）
- 已有 spec `docs/superpowers/specs/2026-04-16-outline-context-snapshot-design.md`

---

## Task 1: `_shared/context-baseline.md` 收窄作用域 + 新增 snapshot 产出规范

**Files:**
- Modify: `九州罪证簿/.codex/skills/_shared/context-baseline.md`

**目标：** 文件顶部声明"仅供 chapter-outline 使用"；末尾新增 §四"snapshot 产出规范"章节。其他内容保持。

- [ ] **Step 1: 读取当前文件确认结构**

Run: `cat 九州罪证簿/.codex/skills/_shared/context-baseline.md`

预期输出：§一 共享 planning 基准输入 / §二 共享 summaries 基准输入 / §三 共享读取规则 / §六 执行层硬约束 / §八 共享 Guardrails 五节结构。

- [ ] **Step 2: 修改文件顶部声明作用域**

用 Edit 把原第 5 行：

```
> 本文件定义《九州罪证簿》五个核心阶段 skill（`chapter-outline`、`chapter-draft`、`chapter-humanize`、`chapter-review`、`chapter-summary`）的共享基准。五者都必须先读本文件，再补各自专属输入。
```

替换为：

```
> **本文件仅供 `chapter-outline` 使用。** 自本次改动起，`chapter-draft` / `chapter-humanize` / `chapter-review` / `chapter-summary` 不再直接读本文件——它们只读由 outline 阶段产出的 `outlines/outline_vN-context.md`（snapshot）。本文件现在的职责是：定义 outline 阶段读取 planning/summaries 的协议，并规范 snapshot 的产出形态。
>
> 旧章兼容：ch001-ch005 的下游 stage 若检测到 snapshot 不存在，可回退到"按本文件 §一~§三 全套读取"的旧路径；ch006+ 必须有 snapshot，下游不允许 fallback。
```

- [ ] **Step 3: 验证作用域声明已落位**

Run: `grep -c "仅供 \`chapter-outline\`" 九州罪证簿/.codex/skills/_shared/context-baseline.md`

Expected: `1`

- [ ] **Step 4: 在文件末尾追加 §四 snapshot 产出规范**

在文件最后（§八 共享 Guardrails 之后）追加：

````markdown

## 四、Snapshot 产出规范（仅 `chapter-outline` 执行）

本节定义 chapter-outline 阶段在完成 §一~§三 规定的读取 + 章节大纲写作后，如何同步落盘一份 per-chapter context snapshot，供下游 3 阶段（draft / review / summary）消费。

### 4.1 文件位置与命名

- 路径：`manuscript/chapters/chXXX/outlines/outline_vN-context.md`
- 与 `outline_vN.md` 1:1 绑定；outline 换版（v1 → v2）时 context 跟着换版
- planning/summaries 编辑后不自动失效；需用户手动重跑 outline 才会更新 snapshot

### 4.2 文件结构

固定为两段：头部元数据（YAML 风格 key-value，不需严格 YAML 合法） + 正文序列化。

头部字段（全部必填）：

```
# chXXX context snapshot

generated_by: chapter-outline
generated_at: <ISO 8601 timestamp>
outline_version: vN
chapter_id: chXXX
volume: <卷号数字>

source_manifest:
  - <path> (<range 说明>)
  - ...

warnings:
  - <string>  # 可能为空数组
```

`source_manifest` 要求：每个条目写明"读了哪个文件的哪个范围"。range 说明用以下约定：

- `(full)`：整读
- `(ch<start>-ch<end>)`：按章节范围
- `(section: <heading>)`：按 heading 定位的段落
- `(per segment-map)`：按 `chapter-segment-map.md` 登记选中的文件

`warnings` 要求：记录 outline 读取过程中的所有异常，例如：

- `ch<X> 未登记在 chapter-segment-map，本次全量回退读 planning/{master-case,institutions,power-system}`
- `character card <name> not found`

### 4.3 正文序列化规则

头部之后以 `---` 分隔，正文部分每个读取的文件一段，形如：

```
## <文件路径> (<range 说明>)
<忠实抄录文件内容，不做概括、不做改写、不做 LLM 二次总结>
```

段落顺序与 `source_manifest` 一致，便于 grep 定位。

**硬约束**：
1. 抄录内容必须与原文件完全一致，不做任何润色、缩写、重排
2. 只包含 outline 实际读到的部分；未读到的部分不补齐
3. 不加 LLM 的解读或注释
4. 不加 "以下是..." / "关键点：" 之类引导句

### 4.4 产出时机

outline 完成 `outline_vN.md` 落盘后立即产出 `outline_vN-context.md`，作为同一次 invocation 内的第二份 canonical 输出。两份文件必须同版本同批产出；禁止只产出 outline 不产出 snapshot，也禁止单独更新 snapshot 而不动 outline。

### 4.5 失败处理

- outline 读 planning 时触发错误 → outline 阶段失败；两份文件都不产出
- outline 写 outline_vN.md 成功但写 snapshot 失败 → 同视为阶段失败；删除 outline_vN.md（回滚），要求用户重跑
- snapshot 生成后发现 planning 被改 → 不做检测；由用户判断是否重跑
````

- [ ] **Step 5: 验证 §四 已落位**

Run: `grep -c "## 四、Snapshot 产出规范" 九州罪证簿/.codex/skills/_shared/context-baseline.md`

Expected: `1`

Run: `grep -c "4.5 失败处理" 九州罪证簿/.codex/skills/_shared/context-baseline.md`

Expected: `1`

- [ ] **Step 6: Commit**

```bash
git add 九州罪证簿/.codex/skills/_shared/context-baseline.md
git commit -m "$(cat <<'EOF'
refactor(skills): context-baseline 收窄为 outline-only + 新增 snapshot 产出规范

- 作用域声明：本文件仅供 chapter-outline 使用
- 新增 §四 snapshot 产出规范：文件位置、头部结构、序列化规则、产出时机、失败处理
- 旧章兼容策略在声明中提及（ch001-ch005 允许 fallback）

配合 spec: docs/superpowers/specs/2026-04-16-outline-context-snapshot-design.md

Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>
EOF
)"
```

---

## Task 2: `chapter-outline/SKILL.md` 新增"落盘 snapshot"步骤

**Files:**
- Modify: `九州罪证簿/.codex/skills/chapter-outline/SKILL.md`

**目标：** 在原输出规则第 5 步后插入 snapshot 产出步骤；canonical 写入纪律补充 snapshot 约束。

- [ ] **Step 1: 读取当前 `## 输出规则` 章节**

Run: `grep -n "^## 输出规则" 九州罪证簿/.codex/skills/chapter-outline/SKILL.md`

Expected: 单个行号（当前为 54）

- [ ] **Step 2: 修改输出规则第 5-7 步**

用 Edit 替换：

Old:
```
5. 输出保存到 `outlines/outline_v1.md`
6. 等待用户决策。有修改意见时基于上一版生成新版（`outline_v1.md` 保留不动，新版为 `outline_v2.md`），循环至用户批准
7. **未经用户明确批准，绝不进入正文阶段**
```

New:
```
5. 输出保存到 `outlines/outline_vN.md`（N 从 1 起；重做时递增，旧版保留）
6. **同一 invocation 内立即落盘 snapshot**：按 `_shared/context-baseline.md` §四规范，把本次 outline 按共享基线读到的全部 planning/summaries 内容序列化为 `outlines/outline_vN-context.md`。两份文件 N 一致、同批产出；禁止只写 outline 不写 snapshot
7. 等待用户决策。有修改意见时基于上一版生成新版（`outline_v1.md` 与 `outline_v1-context.md` 都保留不动；新版为 `outline_v2.md` + `outline_v2-context.md`），循环至用户批准
8. **未经用户明确批准，绝不进入正文阶段**
```

- [ ] **Step 3: 修改 Canonical 写入纪律补充 snapshot 约束**

用 Edit 替换：

Old:
```
## Canonical 写入纪律

通则见 `_shared/guardrails.md`。补充：
- `outline_vN.md` 一经写出即冻结；修改须新建 `outline_vN+1.md`
- 必须先在内存中整理完整版本再一次落盘
```

New:
```
## Canonical 写入纪律

通则见 `_shared/guardrails.md`。补充：
- `outline_vN.md` 一经写出即冻结；修改须新建 `outline_vN+1.md`
- `outline_vN-context.md` 同等冻结；与 `outline_vN.md` 绑定同版本
- 两份文件必须先在内存中整理完整版本再一次落盘；禁止先落 outline 再补 snapshot 或反之
- 若 snapshot 落盘失败，删除 outline_vN.md 一起回滚，不允许只留 outline 没 snapshot 的半成品
```

- [ ] **Step 4: 验证两处修改已落位**

Run: `grep -c "落盘 snapshot" 九州罪证簿/.codex/skills/chapter-outline/SKILL.md`

Expected: `1`

Run: `grep -c "outline_vN-context.md" 九州罪证簿/.codex/skills/chapter-outline/SKILL.md`

Expected: `≥3`

- [ ] **Step 5: Commit**

```bash
git add 九州罪证簿/.codex/skills/chapter-outline/SKILL.md
git commit -m "$(cat <<'EOF'
feat(chapter-outline): 新增 snapshot 落盘步骤

- 输出规则新增第 6 步：同 invocation 内落盘 outline_vN-context.md
- Canonical 纪律补充：两份文件同版本同批；snapshot 失败则回滚 outline

Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>
EOF
)"
```

---

## Task 3: `chapter-draft/SKILL.md` 改为消费 snapshot + 兼容探测

**Files:**
- Modify: `九州罪证簿/.codex/skills/chapter-draft/SKILL.md`

**目标：** `## 默认读取范围` 和 `## 写之前必须先读` 两节改为 snapshot-only + 兼容探测。

- [ ] **Step 1: 确认当前两节结构**

Run: `grep -n "^## " 九州罪证簿/.codex/skills/chapter-draft/SKILL.md | head -10`

Expected: 能看到 `## 默认读取范围` 与 `## 写之前必须先读` 两个标题。

- [ ] **Step 2: 修改 `## 默认读取范围` 整节**

用 Edit 替换：

Old:
```
## 默认读取范围

- 本章批准版 `outline_vN.md`
- `planning/story/outline.md` 整读一次（瘦索引，约 100 行）；当前卷卷级概述从 `planning/story/outline_volumes/vol<当前卷>/overview.md` 整读；当前章逐章条目从 `planning/story/outline_volumes/vol<当前卷>/chapters.md` 按"当前章 + 前后各 `2` 章"局部读取
- `rolling-summary.md` 只读 `读取约定`、`前情压缩`、`近章详细`
- `continuity-dashboard.md` 只读热区
- 只有当前章明确续追旧伏笔、旧知识状态或旧能力边界时，才允许按 `chapter_id` / 条目名定点回查 `rolling-summary.md` 归档详细或 `continuity-dashboard.md` 冷区
```

New:
```
## 默认读取范围

本阶段只读 snapshot + 本阶段专属产物：

- `outlines/outline_vN-context.md`（snapshot，由 chapter-outline 产出；结构见 `_shared/context-baseline.md` §四）
- 本章批准版 `outlines/outline_vN.md`
- 上一章定稿末尾 500-800 字（如存在）
- (version2+) 上一轮 `proses/versionX-review.md`

**不读任何原始 `planning/` 或 `summaries/` 文件。** snapshot 信息不足时，在本阶段产物 metadata 记录 `snapshot_insufficient: true` 与原因（例如"角色 X 的角色卡不在 source_manifest"），不自行回源原文件；反馈给用户，由用户决定是否回 outline 重跑。

**兼容探测（仅为旧章 ch001-ch005）**：若 `outlines/outline_vN-context.md` 不存在，回退到旧规则——按 `_shared/context-baseline.md` §一~§三 全套读取（瘦索引 + 卷概述 + chapter slice + canon + master-case + institutions + power-system + character cards + summaries）。ch006 起 snapshot 必须存在；ch006+ 若 snapshot 缺失，视为 outline 阶段未完成，**不允许 fallback**，直接报错要求重跑 outline。
```

- [ ] **Step 3: 修改 `## 写之前必须先读` 整节**

用 Edit 替换：

Old:
```
## 写之前必须先读

1. 先完整读取 `_shared/context-baseline.md`，并执行其中定义的全部共享读取规则。
2. 按 `_shared/context-baseline.md` 中的角色读取规则，补读本章实际需要的角色卡正文。
3. 如果存在上一章文件，读取最后 `500-800` 字,保持语气和钩子衔接。

同章复用规则:
- 同一章节任务的连续轮次内,默认复用已经读入的共享基线与共享文件,不重复逐文件读取。
- 只有命中 `_shared/context-baseline.md` 中定义的重读条件时,才重新执行这份读前清单。
- 若当前续写的是同章 `version2+`,必须读取上一轮 `versionX-review.md`,把其中 `Hard Blockers`、`Major Risks`、`Minor Risks`、`优先修改建议`、`top_actions` 和 `previous_review_delta` 映射成本轮具体改稿目标。
```

New:
```
## 写之前必须先读

1. 读取 `outlines/outline_vN-context.md`（snapshot）。不存在时走兼容探测（见 `## 默认读取范围`）。
2. 读取本章批准版 `outlines/outline_vN.md`。
3. 如果存在上一章定稿文件，读取最后 `500-800` 字，保持语气和钩子衔接。
4. 若当前续写的是同章 `version2+`，必须读取上一轮 `proses/versionX-review.md`，把其中 `Hard Blockers`、`Major Risks`、`Minor Risks`、`优先修改建议`、`top_actions` 和 `previous_review_delta` 映射成本轮具体改稿目标。

**不读 `_shared/context-baseline.md`。** 本阶段的 planning/summaries 语境全部来自 snapshot，不需要独立执行 context-baseline 读取协议。

同章复用规则：
- 同一章节任务的连续轮次内，默认复用已经读入的 snapshot；不重复读 snapshot 文件。
- 只有当 `outline_vN` 换版（用户批准新版后）时，才重新读取新的 `outline_vN-context.md`。
```

- [ ] **Step 4: 验证 snapshot 引用已落位 + context-baseline 默认读已移除**

Run: `grep -c "outline_vN-context.md" 九州罪证簿/.codex/skills/chapter-draft/SKILL.md`

Expected: `≥3`

Run: `grep -c "先完整读取 \`_shared/context-baseline.md\`" 九州罪证簿/.codex/skills/chapter-draft/SKILL.md`

Expected: `0`

- [ ] **Step 5: Commit**

```bash
git add 九州罪证簿/.codex/skills/chapter-draft/SKILL.md
git commit -m "$(cat <<'EOF'
refactor(chapter-draft): 读取规则改为 snapshot-only + 兼容探测

- 默认读取范围整节重写：只读 snapshot + outline_vN.md + 上章尾段 + (v2+) 上轮 review
- 写之前必须先读整节重写：不再调 context-baseline
- 兼容探测：snapshot 缺失时，ch001-ch005 走旧路径；ch006+ 报错

Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>
EOF
)"
```

---

## Task 4: `chapter-review/SKILL.md` 改为消费 snapshot + 更新 canon_break

**Files:**
- Modify: `九州罪证簿/.codex/skills/chapter-review/SKILL.md`

**目标：** `## 共享基准输入`、`## 本 skill 专属输入`、`## 输入流程`、`## 分层读取策略`、`canon_break` 定义都要改。

- [ ] **Step 1: 改 `## 共享基准输入`**

用 Edit 替换：

Old:
```
## 共享基准输入

确认 `_shared/context-baseline.md` 共享基线是否仍可复用；失效时重读。同章内"一次整读、后续定点回查"。
```

New:
```
## 共享基准输入

本阶段不直接读 `_shared/context-baseline.md`。planning/summaries 语境从 `outlines/outline_vN-context.md`（snapshot）获取。兼容旧章见 `## 分层读取策略`。
```

- [ ] **Step 2: 改 `## 本 skill 专属输入`**

用 Edit 替换：

Old:
```
## 本 skill 专属输入

- 评审对象：`proses/versionX-anti.md`
- 本章最新 `outline_vN.md`（优先于总大纲做章节定位）
- 上一章定稿末尾 500-800 字（仅核衔接；不读全文、不 `rg`/`sed`/`cat` 扫描）
- 不读其他章节的 review/评审附录/评分 JSON；只有用户要求历史对照时才补读
```

New:
```
## 本 skill 专属输入

- snapshot：`outlines/outline_vN-context.md`（planning/summaries 语境来源）
- 评审对象：`proses/versionX-anti.md`
- 本章批准版 `outlines/outline_vN.md`（章节级功能定位）
- 上一章定稿末尾 500-800 字（仅核衔接；不读全文、不 `rg`/`sed`/`cat` 扫描）
- 不读其他章节的 review/评审附录/评分 JSON；只有用户要求历史对照时才补读
```

- [ ] **Step 3: 改 `## 输入流程` 第 1 条**

用 Edit 替换：

Old:
```
1. 确认共享基线可复用；命中重读条件时重新执行
2. 读取专属输入，建立评审上下文
```

New:
```
1. 读取 `outlines/outline_vN-context.md`（snapshot）。snapshot 缺失时走兼容探测（见 `## 分层读取策略`）
2. 读取专属输入，建立评审上下文
```

- [ ] **Step 4: 改 `## 分层读取策略` 整段**

用 Edit 替换：

Old:
```
## 分层读取策略

### 1. 必读层
- `_shared/context-baseline.md` 及其共享读取规则
- 专属输入：评审正文、本章大纲、上一章尾段

### 2. 章节定位层

评分前必须锚定：所在卷、章号、outline 预定功能、上一章末态、本章预期推进。

- 本章 `outline_vN.md` 负责章节级功能、场景与章尾钩子的直接定位
- `planning/story/outline.md` 整读一次（瘦索引，约 100 行），用于定位卷号与七卷结构；当前卷卷级概述从 `planning/story/outline_volumes/vol<当前卷>/overview.md` 整读；当前章逐章条目从 `planning/story/outline_volumes/vol<当前卷>/chapters.md` 按"当前章 + 前后各 `2` 章"局部读取，用于校正卷内位置、邻章衔接与当前卷推进节奏
- `planning/story/master-case/`（README 为必读基线，其余按 `planning/core/chapter-segment-map.md` 分段读取；未登记时全量回退并 warn）、`planning/core/concept.md` 只在前两层仍不足以判断本章责任时补读，不得先于前两层扩大范围

### 3. 按需补读层

- 关键角色大段戏：补读 `planning/characters/` 下对应角色卡
- 核对州域/势力/资源：读 `planning/systems/world-bible.md`
- 核对制度/组织/卷宗流程：读 `planning/systems/institutions/` 对应文件
- 核对修行体系/境界/修路：读 `planning/systems/power-system/` 对应文件

### 4. 辅助层规则
- `[待补]` 不直接算 `canon_break`；只有硬写死且与已锁事实冲突时才升级
- `rolling-summary.md` 默认只读 `读取约定`、`前情压缩`、`近章详细`；只有本章明确需要回查旧章时，才允许按 `chapter_id` 定点读取 `归档详细`
- `rolling-summary.md` 的章末状态可用于衔接；与正文末尾冲突时以正文为准
- 上一章衔接不得借读其他章节评审稿替代
- `continuity-dashboard.md` 默认只读热区；只有命中旧线索、旧角色状态、旧能力边界时，才允许定点读取冷区；评审重点是新章是否与其矛盾
- `stable-facts-dashboard.md` 只补未接入 `planning/` 的长期约束；不覆盖 `planning/`
- `planning/` 是唯一事实性稳定层基准；与其正面冲突一律 `hard_blocker`
```

New:
```
## 分层读取策略

### 1. 必读层

- `outlines/outline_vN-context.md`（snapshot）——包含 planning/summaries 全部本章语境
- `proses/versionX-anti.md`（评审对象）
- `outlines/outline_vN.md`（章节级功能定位）
- 上一章定稿末尾 500-800 字

### 2. 章节定位层

评分前必须锚定：所在卷、章号、outline 预定功能、上一章末态、本章预期推进。

- 本章 `outline_vN.md` 负责章节级功能、场景与章尾钩子的直接定位
- snapshot 头部 `volume` 字段、`source_manifest` 覆盖范围、以及 snapshot 内抄录的卷级 overview / chapters 段，用于校正卷内位置、邻章衔接与当前卷推进节奏

### 3. 禁止回源

下游 3 阶段严格不回源。review 发现 snapshot 信息不足以判断时：

- 在 `major_risks` 或 `minor_risks` 里记录"snapshot 覆盖不足"的具体字段 / 范围
- **不得**读取 `planning/` 或 `summaries/` 任何原始文件
- 不把"snapshot 读不够"升级为 hard_blocker——降级为 risk 提示用户决定是否回 outline 重拉 snapshot

### 4. 辅助层规则

- `[待补]` 不直接算 `canon_break`；只有 snapshot 内已抄录的硬事实与正文正面冲突时才升级
- snapshot 内抄录的 rolling-summary 近章详细、continuity-dashboard 热区、stable-facts-dashboard 正文就是唯一可用版本；不得读这三份原文件
- 上一章衔接不得借读其他章节评审稿替代
- snapshot 内抄录的 planning/ 内容是唯一事实性基准；与其正面冲突一律 `hard_blocker`

### 5. 兼容探测（仅为旧章 ch001-ch005）

若 `outlines/outline_vN-context.md` 不存在，回退到旧规则：按 `_shared/context-baseline.md` §一~§三 全套读取 planning 与 summaries。ch006+ 若 snapshot 缺失，视为 outline 阶段未完成，**不走 fallback**，直接要求重跑 outline。
```

- [ ] **Step 5: 改 `canon_break` 定义**

用 Edit 替换：

Old:
```
3. **canon_break** — 与 `canon.md`/`outline.md`/`outline_volumes/`/`master-case/` 已坐实内容冲突；卷级推进/势力归属/人物定位写反；硬术语乱换（归真炁/核卷修/总册预审/总簿/总册库/州册/落簿/待核/校痕·还名·驳判·追脉·覆州·定天）；3 次以上关键术语替换可直接升 blocker
```

New:
```
3. **canon_break** — 与 snapshot 内抄录的 `canon.md`/`outline.md`/`outline_volumes/`/`master-case/` 段正面冲突；卷级推进/势力归属/人物定位写反；硬术语乱换（归真炁/核卷修/总册预审/总簿/总册库/州册/落簿/待核/校痕·还名·驳判·追脉·覆州·定天）；3 次以上关键术语替换可直接升 blocker。判断基础是 snapshot 内容而非原始 planning 文件；snapshot 未覆盖的字段不得凭记忆或揣测判定为 canon_break
```

- [ ] **Step 6: 验证**

Run: `grep -c "outline_vN-context.md" 九州罪证簿/.codex/skills/chapter-review/SKILL.md`

Expected: `≥4`

Run: `grep -c "3. 禁止回源" 九州罪证簿/.codex/skills/chapter-review/SKILL.md`

Expected: `1`

Run: `grep -c "snapshot 内抄录" 九州罪证簿/.codex/skills/chapter-review/SKILL.md`

Expected: `≥3`

- [ ] **Step 7: Commit**

```bash
git add 九州罪证簿/.codex/skills/chapter-review/SKILL.md
git commit -m "$(cat <<'EOF'
refactor(chapter-review): 读取规则改为 snapshot-only + 禁止回源

- 共享基准输入 / 专属输入 / 输入流程 / 分层读取策略四节整体改写
- 新增"禁止回源"规则：snapshot 不足改为 risk 而非 blocker，不得读原 planning
- canon_break 判断基础改为 snapshot 内抄录内容
- 兼容探测保留，仅为旧章 ch001-ch005

Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>
EOF
)"
```

---

## Task 5: `chapter-summary/SKILL.md` 改为消费 snapshot

**Files:**
- Modify: `九州罪证簿/.codex/skills/chapter-summary/SKILL.md`

**目标：** `## 共享基线兜底`、`## 本 skill 专属输入`、`## 输入流程` 三节改按 snapshot 模式；`volume` 字段回退改指 snapshot 头部。

- [ ] **Step 1: 改 `## 共享基线兜底` 整节**

用 Edit 替换：

Old:
```
## 共享基线兜底

`_shared/context-baseline.md` 只保留为兜底输入，不是独立 `summary` invocation 的默认输入。默认主输入只有批准版 `versionX-anti.md`、`versionX-review.md` 与现有 `summaries/*`；只有在批准版缺少必要字段、`summaries/*` 与 `planning/` 出现明确冲突信号，或需要补卷次 / 术语 / 制度硬边界时，才允许回退到共享基线或 `planning/*` 做定点局部读取。
```

New:
```
## 共享基线兜底

本阶段不直接读 `_shared/context-baseline.md`。planning/summaries 的硬边界在 `outlines/outline_vN-context.md`（snapshot）里已完整抄录。默认主输入只有 snapshot + 批准版 `versionX-anti.md` + `versionX-review.md` + 现有 `summaries/*`。

**不回源**：即便批准版缺少必要字段、或 `summaries/*` 与 snapshot 内容出现冲突信号，也不得直接读 `planning/*` 或原始 `summaries/*` 之外的文件——把冲突写入 review revise 结论或作为 summary 的 warn 反馈给用户；由用户决定是否回 outline 重拉 snapshot。

**兼容探测**：若 snapshot 不存在（旧章 ch001-ch005），回退到旧规则——按 `_shared/context-baseline.md` §一~§三 做定点局部读取。ch006+ 若 snapshot 缺失，视为前置 outline 阶段未完成，不允许走 fallback。
```

- [ ] **Step 2: 改 `## 本 skill 专属输入` 前两行**

用 Edit 替换：

Old:
```
## 本 skill 专属输入

- 批准版正文冻结稿：`manuscript/chapters/chXXX/proses/versionX-anti.md`（**唯一正文来源**，含标题；写 `chXXX.md` 定稿正文直接从此文件复制）
- 批准版评审稿：`manuscript/chapters/chXXX/proses/versionX-review.md`（**只含评审报告 + JSON**，自 review 骨架变更后不再含 anti 正文）
```

New:
```
## 本 skill 专属输入

- snapshot：`outlines/outline_vN-context.md`（planning/summaries 硬边界来源；其中包含本章卷号、制度术语、canon 硬约束、角色卡、summaries 现状等）
- 批准版正文冻结稿：`manuscript/chapters/chXXX/proses/versionX-anti.md`（**唯一正文来源**，含标题；写 `chXXX.md` 定稿正文直接从此文件复制）
- 批准版评审稿：`manuscript/chapters/chXXX/proses/versionX-review.md`（**只含评审报告 + JSON**，自 review 骨架变更后不再含 anti 正文）
```

- [ ] **Step 3: 改 `## 输入流程` 第 1 和第 3 条**

用 Edit 替换：

Old:
```
1. 默认读取批准版 `versionX-anti.md`（正文+标题）、`versionX-review.md`（评审+JSON）与现有 `summaries/*`；正文与标题只从 anti 取，评分/metadata 只从 review.md 的 JSON 块取
2. review.md 自新骨架起只含评审报告 + JSON，结构短（~5KB），整读一次即可；**不要再用 `rg`/分段 `sed` 去切 JSON 块**，避免 shell quoting 触发循环失败
3. 只有在批准版缺少必要字段、`summaries/*` 与 `planning/` 出现明确冲突信号，或需要补卷次 / 术语 / 制度硬边界时，才允许回退到 `_shared/context-baseline.md` 或 `planning/*` 做定点局部读取；默认不得整读
```

New:
```
1. 读取 snapshot `outlines/outline_vN-context.md`；snapshot 缺失时走兼容探测（见 `## 共享基线兜底`）
2. 默认读取批准版 `versionX-anti.md`（正文+标题）、`versionX-review.md`（评审+JSON）与现有 `summaries/*`；正文与标题只从 anti 取，评分/metadata 只从 review.md 的 JSON 块取
3. review.md 自新骨架起只含评审报告 + JSON，结构短（~5KB），整读一次即可；**不要再用 `rg`/分段 `sed` 去切 JSON 块**，避免 shell quoting 触发循环失败
4. **严禁**直接读 `planning/*` 或原始 `summaries/*` 之外的任何文件；批准版缺少必要字段或冲突信号出现时，写入 warn 交给用户，不自行回源
```

（注意：原第 4 条"chapters_info.tsv 缺失时按流程创建"及之后的条目不动，自动重编号也不强求。）

- [ ] **Step 4: 改 `chapters_info.tsv` 字段表里的 `volume` 回退**

已在 D 阶段改成"回退到 `outline.md` 七卷索引表"。现在进一步改。用 Edit 替换：

Old:
```
| `volume` | `metadata.volume`；回退到 `outline.md` 七卷索引表 | — |
```

New:
```
| `volume` | `metadata.volume`；回退到 snapshot 头部 `volume` 字段 | — |
```

- [ ] **Step 5: 验证**

Run: `grep -c "outline_vN-context.md" 九州罪证簿/.codex/skills/chapter-summary/SKILL.md`

Expected: `≥3`

Run: `grep -c "snapshot 头部" 九州罪证簿/.codex/skills/chapter-summary/SKILL.md`

Expected: `≥1`

Run: `grep -c "禁止直接读 \`planning/\*\`" 九州罪证簿/.codex/skills/chapter-summary/SKILL.md || grep -c "严禁\*\*直接读 \`planning/" 九州罪证簿/.codex/skills/chapter-summary/SKILL.md`

Expected: `≥1`

- [ ] **Step 6: Commit**

```bash
git add 九州罪证簿/.codex/skills/chapter-summary/SKILL.md
git commit -m "$(cat <<'EOF'
refactor(chapter-summary): 读取规则改为 snapshot-only

- 共享基线兜底 / 专属输入 / 输入流程三节改写
- volume 字段回退从 outline.md 改为 snapshot 头部
- 严禁回源 planning/* 或原 summaries/*；冲突转为 warn 让用户决定
- 兼容探测保留，仅为旧章 ch001-ch005

Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>
EOF
)"
```

---

## Task 6: `chapter-humanize/SKILL.md` 去掉共享基线依赖，仅读 raw

**Files:**
- Modify: `九州罪证簿/.codex/skills/chapter-humanize/SKILL.md`

**目标：** `## 共享基准输入` 整节删除；`## 本 skill 专属输入` 明确只读 raw。

- [ ] **Step 1: 改 `## 共享基准输入` 整节**

用 Edit 替换：

Old:
```
## 共享基准输入

按 `_shared/context-baseline.md` 的同章单次整读契约复用共享基线；本阶段不单独触发整文件重读。
- 若当前 invocation 直接从本阶段开始，且同章节尚无可复用的共享上下文，则必须先读取 `_shared/context-baseline.md` 并建立共享基线；已有同章共享上下文时可直接复用。
```

New:
```
## 共享基准输入

**本阶段不读任何共享基线文件。** humanize 只做语言层清洗（去 AI 腔、措辞、节奏、修辞），不做剧情、事实、设定判断，无需 planning/summaries 语境。

**不读 snapshot、不读 `_shared/context-baseline.md`、不读 `planning/`、不读 `summaries/`。** CLAUDE.md 里的 AI 腔禁用词、统一术语表、人物语言指纹会随会话自然载入，humanize 凭此完成本阶段工作即可。
```

- [ ] **Step 2: 改 `## 本 skill 专属输入`**

用 Edit 替换：

Old:
```
## 本 skill 专属输入

- 正文原稿：`proses/versionX-raw.md`
- 清洗输出：`proses/versionX-anti.md`
```

New:
```
## 本 skill 专属输入

- 正文原稿：`proses/versionX-raw.md`（**唯一输入**）
- 清洗输出：`proses/versionX-anti.md`

本阶段不依赖 snapshot、不依赖 planning、不依赖 summaries。若清洗过程中感到事实层不确定，应在 `versionX-anti.md` 保留原文对应句段，标记为 "humanize 阶段未动，建议 review 层复核"，而不是回头读 planning 补证。
```

- [ ] **Step 3: 验证**

Run: `grep -c "不读 snapshot" 九州罪证簿/.codex/skills/chapter-humanize/SKILL.md`

Expected: `≥1`

Run: `grep -c "context-baseline" 九州罪证簿/.codex/skills/chapter-humanize/SKILL.md`

Expected: `1`（只剩"不读 `_shared/context-baseline.md`"这一处）

- [ ] **Step 4: Commit**

```bash
git add 九州罪证簿/.codex/skills/chapter-humanize/SKILL.md
git commit -m "$(cat <<'EOF'
refactor(chapter-humanize): 彻底脱钩 planning 层

- 共享基准输入整节重写：不读 snapshot / context-baseline / planning / summaries
- 本 skill 专属输入明确只读 versionX-raw.md
- 不确定句段保留原文交给 review 复核，不自行回查 planning

Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>
EOF
)"
```

---

## Task 7: `chapter-pipeline/SKILL.md` 上下文预算契约改按 snapshot

**Files:**
- Modify: `九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md`

**目标：** `## 上下文预算契约` 整节重写；`## 阶段执行契约` 产物路径补充 snapshot。

- [ ] **Step 1: 改 `## 上下文预算契约` 整节**

用 Edit 替换：

Old:
```
## 上下文预算契约

- pipeline 只传递 stage 既有的读取预算，不自行放大共享上下文范围
- `planning/story/outline.md` 整读一次（瘦索引，约 100 行）；当前卷卷级概述从 `planning/story/outline_volumes/vol<当前卷>/overview.md` 整读；当前章逐章条目从 `planning/story/outline_volumes/vol<当前卷>/chapters.md` 按"当前章 + 前后各 `2` 章"局部读取
- `rolling-summary.md` 默认只读 `读取约定`、`前情压缩`、`近章详细`；只有明确续追旧章时才允许按 `chapter_id` 定点回查 `归档详细`
- `continuity-dashboard.md` 默认只读热区；只有命中旧线索、旧角色状态、旧能力边界时才允许定点回查冷区
- `summary` 阶段写回 `rolling-summary.md`、`continuity-dashboard.md`、`stable-facts-dashboard.md`、`chapters_info.tsv` 与三类 snapshots 时，不反向触发上游 stage 扩读或重读
- pipeline 不把新落盘的 `summaries/` 文件当作额外流程状态；阶段门禁仍只看 canonical 路径、显式参数与 review 稳定 JSON
```

New:
```
## 上下文预算契约

- pipeline 只传递 stage 既有的读取预算，不自行放大共享上下文范围
- `chapter-outline` 阶段按 `_shared/context-baseline.md` §一~§三 读 planning/summaries，并按 §四 落盘 `outlines/outline_vN-context.md` snapshot
- `chapter-draft` / `chapter-review` / `chapter-summary` 阶段只读 snapshot + 本阶段专属产物；**不读 `planning/` 或 `summaries/` 原文件**
- `chapter-humanize` 阶段只读 `versionX-raw.md`；**不读 snapshot、不读 planning、不读 summaries**
- 兼容层：snapshot 不存在时（仅 ch001-ch005），下游阶段回退到按 `_shared/context-baseline.md` §一~§三 读原文件；ch006+ snapshot 必须存在
- `summary` 阶段写回 `rolling-summary.md`、`continuity-dashboard.md`、`stable-facts-dashboard.md`、`chapters_info.tsv` 与三类 snapshots 时，不反向触发上游 stage 扩读或重读
- pipeline 不把新落盘的 `summaries/` 文件当作额外流程状态；阶段门禁仍只看 canonical 路径、显式参数与 review 稳定 JSON
```

- [ ] **Step 2: 改 `## 阶段执行契约` 产物路径**

用 Edit 替换：

Old:
```
- 产物路径：outline → `outlines/outline_vN.md` / draft → `proses/versionX-raw.md` / humanize → `versionX-anti.md` / review → `versionX-review.md` / summary → `summaries/` 各文件与三类 snapshots
```

New:
```
- 产物路径：outline → `outlines/outline_vN.md` + `outlines/outline_vN-context.md`（两份同批） / draft → `proses/versionX-raw.md` / humanize → `versionX-anti.md` / review → `versionX-review.md` / summary → `summaries/` 各文件与三类 snapshots
- outline 阶段两份文件必须同时产出；只有 outline_vN.md 无 outline_vN-context.md 视为 outline 未完成
```

- [ ] **Step 3: 验证**

Run: `grep -c "outline_vN-context.md" 九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md`

Expected: `≥2`

Run: `grep -c "只读 snapshot" 九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md`

Expected: `≥1`

- [ ] **Step 4: Commit**

```bash
git add 九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md
git commit -m "$(cat <<'EOF'
refactor(chapter-pipeline): 上下文预算契约改按 snapshot 模式

- 上下文预算契约整节重写：区分 outline 产出 / 下游 3 阶段消费 / humanize 独立
- 产物路径补充：outline 同时产出 outline_vN.md + outline_vN-context.md
- 兼容层规则：snapshot 缺失时仅对 ch001-ch005 走旧路径

Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>
EOF
)"
```

---

## Task 8: 端到端验证 — ch006 新流程

**目标：** 在 ch006 上跑完整 pipeline，验证 snapshot 产出和下游消费都正常。

本 task 需要用户在终端手动触发，因为涉及真实 LLM 调用与多阶段耗时。

- [ ] **Step 1: 确认 ch006 尚未启动**

Run: `ls 九州罪证簿/manuscript/chapters/ch006/ 2>&1 || echo "ch006 尚未创建，准备新建"`

Expected: 目录不存在，或不含 outlines/outline_v1.md（新 pipeline 从头跑）

- [ ] **Step 2: 调用 chapter-outline 跑 ch006 大纲**

由用户在终端或 Claude Code 里调用：

```
/chapter-outline ch006
```

（或按本项目 pipeline 惯用的调用方式）

- [ ] **Step 3: 验证 outline 产出了两份文件**

Run: `ls 九州罪证簿/manuscript/chapters/ch006/outlines/`

Expected 输出包含：`outline_v1.md` 与 `outline_v1-context.md`

- [ ] **Step 4: 检查 snapshot 文件结构**

Run: `head -30 九州罪证簿/manuscript/chapters/ch006/outlines/outline_v1-context.md`

Expected：能看到 `# ch006 context snapshot`、`generated_by: chapter-outline`、`outline_version: v1`、`chapter_id: ch006`、`source_manifest:` 等字段。

Run: `grep -c "^## planning/" 九州罪证簿/manuscript/chapters/ch006/outlines/outline_v1-context.md`

Expected: 多个（每个抄录的 planning 文件一段）

- [ ] **Step 5: 用户批准 ch006 outline_v1**

由用户决定。批准后继续下一步；否则停在 outline 阶段。

- [ ] **Step 6: 调用 chapter-draft 跑 ch006 draft**

```
/chapter-draft ch006
```

- [ ] **Step 7: 验证 draft 只读 snapshot 没回源**

肉眼检查：打开 ch006 的执行日志（若 pipeline 留 log）或 draft invocation 的 tool call 历史，确认没有出现 `cat planning/core/canon.md` / `sed planning/characters/...` 之类的工具调用。只应看到 snapshot 文件读取和专属产物读取。

- [ ] **Step 8: 继续 humanize / review / summary**

```
/chapter-humanize ch006
/chapter-review ch006
（review = pass 且用户批准）
/chapter-summary ch006
```

预期所有阶段正常完成；review 给出评分与决策；summary 更新 `summaries/*`。

- [ ] **Step 9: 验证 review.md 没回源原 planning**

打开 `ch006/proses/version1-review.md`，确认：
- `metadata.volume` 字段正常填写
- `hard_blockers` 里若命中 `canon_break`，引用的是"snapshot 内抄录"的内容
- 没有 `fallback_reads` 或"读 canon.md 定位"之类语言

若一切正常，ch006 完成新流程端到端验证。

- [ ] **Step 10: 提交任何为验证而产生的小调整**

若 Step 7 / 8 / 9 发现任何 skill 指令需要微调，返回对应 skill 文件修正后单独 commit。验证通过后此 task 关闭。

---

## Task 9: 旧章兼容验证 — ch001 summary 回跑

**目标：** 对 ch001（旧章，无 snapshot）触发一次 summary 补算，确认兼容层正确回退到旧 context-baseline 路径。

- [ ] **Step 1: 确认 ch001 没有 snapshot**

Run: `ls 九州罪证簿/manuscript/chapters/ch001/outlines/`

Expected: 只有 `outline_vN.md`，没有 `outline_vN-context.md`

- [ ] **Step 2: 触发 ch001 summary 补算**

由用户调用：

```
/chapter-summary ch001
```

（即使 ch001 已经定稿，也应能幂等跑一次 summary 更新）

- [ ] **Step 3: 验证兼容路径被触发**

肉眼检查：summary invocation 的 tool call 历史中应能看到"snapshot 不存在，回退到 context-baseline"的行为痕迹（读了 `planning/` 原文件）。

summary 产物（`summaries/chapters_info.tsv` 的 ch001 行）应与改动前等效；若 `volume` 字段缺失或异常，说明兼容层 volume 回退逻辑有问题，需回 Task 5 Step 4 修正。

- [ ] **Step 4: （如发现问题）修正兼容层**

若 Step 3 发现异常（比如 snapshot 缺失报错而非 fallback，或 fallback 后 volume 字段写空），需要回对应 skill（Task 3/4/5）的兼容探测段补修。修正后重复 Task 9 Step 2-3 直到通过。

- [ ] **Step 5: 最终 commit（如有兼容层修正）**

```bash
git add 九州罪证簿/.codex/skills/<修正的 skill 文件>
git commit -m "$(cat <<'EOF'
fix(skills): 修正 snapshot 缺失时旧章 fallback 行为

Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>
EOF
)"
```

无修正时跳过此步。

---

## Self-Review（计划自检）

**Spec coverage：**

| Spec 章节 | 实现 task |
|----------|----------|
| §4.1 数据流 | Task 1 (定义) + Task 2 (outline 产出) + Task 3-6 (下游消费) |
| §4.2 snapshot 文件 | Task 1 §四 |
| §4.3 各阶段行为 | Task 2 (outline) + Task 3 (draft) + Task 4 (review) + Task 5 (summary) + Task 6 (humanize) |
| §4.4 边界情况 | Task 1 §4.5 失败处理 + Task 3-5 兼容探测段 |
| §5.1 文件改动 | Task 1-7 各自 cover 一个文件 |
| §6 迁移策略 | Task 3-5 兼容探测段 + Task 8 (ch006 新跑) + Task 9 (ch001 兼容) |
| §7 成功标准 | Task 8 (1, 3) + Task 9 (2) + Task 1-7 commit 信息覆盖 SKILL 简化 (4) |
| §8 风险 | Task 1-7 各节内 warn / 不回源约束覆盖 |

**Placeholder 扫描：** 无 TBD / TODO / 填充占位。每个 step 的 old/new string 都给全文，不用"similar to"或"fill in"。

**Type 一致性：**
- `outlines/outline_vN-context.md` 在 Task 1-8 都拼写一致
- `source_manifest` / `warnings` / `generated_by` / `outline_version` 等字段在 Task 1 定义，Task 8 Step 4 验证时使用
- `snapshot_insufficient` 字段名在 Task 3-5 一致
- 兼容探测文案在 Task 3/4/5 都用"snapshot 缺失 → 旧章 fallback，ch006+ 报错"统一形式

---

## Execution Summary

本 plan 共 9 个 task、约 40 个 step。前 7 个是纯 markdown 编辑 + grep 验证（每个 task 5-10 分钟），后 2 个是端到端 pipeline 运行验证（需要 LLM 实际调用，时间取决于 ch006 pipeline 耗时，通常单章 20-60 分钟）。

所有 SKILL 编辑类 task（1-7）彼此独立，可以并行跑（但建议按序提交保证 git history 清晰）。验证类 task（8-9）依赖前 7 个全部完成。
