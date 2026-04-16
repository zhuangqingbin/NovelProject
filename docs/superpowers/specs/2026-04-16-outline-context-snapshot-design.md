# Outline Context Snapshot 设计

**日期**：2026-04-16
**状态**：待审
**作者**：qingbin + Claude
**适用书目**：《九州罪证簿》（ch006+）

---

## 一、目标

让 `chapter-outline` 阶段在产出章节大纲的同时，落盘一份 per-chapter 上下文快照（snapshot），作为下游 4 个阶段（draft / humanize / review / summary）**唯一的 planning/summaries 输入源**，彻底解耦每个 stage 的读取规则。

---

## 二、问题背景

当前五阶段流水线中，每个阶段都按 `_shared/context-baseline.md` 独立读取 10+ 份 planning/summaries 文件，存在三个结构性问题：

1. **Skill 规则复杂难维护**：每个 SKILL.md 都维护一大段"读什么、读哪段、局部读还是整读"规则，5 个 skill × 20 行 ≈ 100 行重复规则。context-baseline 任何调整要同步到多个 skill，容易漂移。
2. **隐性不一致**：不同阶段对"读取范围"的理解可能轻微偏差，review 可能读到 draft 没读到的 planning 片段（或反之），形成隐蔽的判断漂移。无法保证"draft / review / summary 看到的事实层是同一份"。
3. **调试困难**：review 命中 `canon_break` 时，很难精确回放"draft 当时基于哪份 planning 语境写的"，因为每阶段独立读取可能已经有轻微差异。

D 阶段（outline.md 拆分为 outline_volumes/）解决了体量问题，但没解决"五阶段各自读一遍"造成的一致性与维护成本问题。snapshot 是这条主线的下一步。

**不是为了省 token**。snapshot 把 outline 读到的 planning 内容忠实抄录，3 个下游阶段（draft / review / summary）各读一遍；humanize 不读 snapshot（去 AI 腔不需要 planning 语境，CLAUDE.md 禁用词与术语表已自然载入即可）。总 token 量与现状基本持平。本方案的核心价值是**架构解耦与一致性**，不是 I/O 成本优化。

---

## 三、非目标

以下明确排除，不在本次设计范围内：

- **不改 outline 自身读取规则**。outline 仍按 `_shared/context-baseline.md` 读 planning/summaries，规则不变。
- **不 backfill 已完稿章节**。ch001-ch005 保持现状，不回填 snapshot。
- **不引入自动失效检测**。planning/summaries 被编辑后，由用户手动重跑 outline 触发 snapshot 重拉，不做 mtime 或 hash 检查。
- **不提供下游回源权**。消费 snapshot 的 3 阶段（draft / review / summary）严格只读 snapshot，不允许回读原始 planning/summaries 文件。snapshot 信息不足时，反馈给用户 → 用户决定是否回 outline 重跑。humanize 不消费 snapshot，不涉及此项。
- **不改 manuscript 层读取**。上章末尾稿件、上轮 review 报告等 manuscript 层文件各 stage 自理，不进 snapshot。

---

## 四、核心设计

### 4.1 数据流

```
chapter-outline
  ├── 按 context-baseline 读 planning/ + summaries/
  ├── 落盘 outlines/outline_vN.md      ← 章节大纲（现行产物）
  └── 落盘 outlines/outline_vN-context.md  ← snapshot（新增产物）

chapter-draft     ┐
chapter-review    ├── 只读 snapshot + 本阶段专属产物 ──▶ 产出
chapter-summary   ┘

chapter-humanize ───── 只读 versionX-raw.md ────▶ 产出
                       （不读 snapshot；CLAUDE.md 禁用词与术语自然载入）
```

### 4.2 Snapshot 文件

**路径**：`manuscript/chapters/chXXX/outlines/outline_vN-context.md`

**生命周期**：与 `outline_vN.md` 1:1 绑定。outline 换版（v1 → v2）时 context 跟着换版。planning/summaries 编辑后不自动失效，需用户手动重跑 outline。

**文件结构**：

```markdown
# chXXX context snapshot

generated_by: chapter-outline
generated_at: 2026-04-16T18:30:00+08:00
outline_version: v2
chapter_id: ch006
volume: 1

source_manifest:
  - planning/story/outline.md (full)
  - planning/story/outline_volumes/vol1/overview.md (full)
  - planning/story/outline_volumes/vol1/chapters.md (ch004-ch008)
  - planning/core/canon.md (full)
  - planning/core/concept.md (full)
  - planning/core/chapter-segment-map.md (ch006 row)
  - planning/story/master-case/README.md (full)
  - planning/story/master-case/<per segment-map>
  - planning/systems/institutions/README.md (full)
  - planning/systems/institutions/<per segment-map>
  - planning/systems/power-system/README.md (full)
  - planning/systems/power-system/<per segment-map>
  - planning/characters/README.md (full)
  - planning/characters/CAST_INDEX.md (full)
  - planning/characters/<本章出场角色卡>
  - summaries/rolling-summary.md (读取约定 + 前情压缩 + 近章详细)
  - summaries/continuity-dashboard.md (热区)
  - summaries/stable-facts-dashboard.md (full)

warnings:
  - (若 ch006 未登记 segment-map) fell back to full read of <dirs>
  - (若某 character card 缺失) character <name> card not found

---

## planning/story/outline.md
<忠实抄录原文件内容>

---

## planning/story/outline_volumes/vol1/overview.md
<忠实抄录>

---

（以此类推，每段标题为文件路径含 range，正文为 outline 实际读到的内容）
```

**关键约束**：

1. 内容是 outline 按 context-baseline 实际读取结果的**忠实序列化**，不做 LLM 二次概括或压缩。
2. `source_manifest` 精确列出每个文件读的 range（full / 某行段 / 某 section）。
3. `warnings` 记录 outline 读取过程中触发的所有退化与异常（如 segment-map 未登记的全量回退）。
4. 段落顺序与 `source_manifest` 一致，便于 grep 定位。

### 4.3 各阶段行为

#### chapter-outline（产出 snapshot）

现行行为不变的部分：
- 按 context-baseline 读 planning/summaries
- 写出 `outlines/outline_vN.md`

**新增步骤**：在 `outline_vN.md` 落盘后，紧接着落盘 `outline_vN-context.md`。内容为本次读取过程的忠实序列化 + 头部元数据（见 4.2）。

#### chapter-draft / review / summary（消费 snapshot）

三阶段读取规则：

| 阶段 | 读取清单 |
|------|---------|
| draft | `outline_vN-context.md` + `outline_vN.md` + 上章末尾 500-800 字 + (v2+) 上轮 `versionX-review.md` |
| review | `outline_vN-context.md` + `versionX-anti.md` + `outline_vN.md` |
| summary | `outline_vN-context.md` + 批准版 `versionX-anti.md` + 批准版 `versionX-review.md` + 现有 `summaries/*` |

不读任何原始 planning/summaries 文件。snapshot 信息不足时：
- 在本阶段产物 metadata 记录 `snapshot_insufficient: true` 与原因
- review 可将其标为 risk（不是 blocker）
- 由用户决定是否回 outline 重跑

#### chapter-humanize（不消费 snapshot）

读取清单：`versionX-raw.md` 即可。

humanize 只负责去 AI 腔 / 语言层清洗，不涉及 planning 事实判断。CLAUDE.md（书级）里的 AI 腔禁用词、统一术语表、人物语言指纹要求会随会话自然载入，humanize 凭此完成本阶段工作，不需要额外的 planning 语境。

**不读 snapshot、不读 planning、不读 summaries**。

### 4.4 边界情况处理

| 场景 | 行为 |
|------|------|
| snapshot 文件不存在 | 下游 stage 报 `snapshot_missing` 错；pipeline 判定 outline 阶段未完成，要求重跑 |
| snapshot 格式错 / 头部缺字段 | 同上，`snapshot_malformed` |
| snapshot 内容被用户发现有误 | 用户编辑 planning/summaries → 手动重跑 outline → snapshot 重生成 |
| draft/review 需要 snapshot 外信息 | 记录 `snapshot_insufficient` + 原因；不回源；反馈给用户 |
| outline 自己失败 / 未产出 outline_vN.md | 按现行行为处理，不生成 snapshot |

---

## 五、涉及文件改动

### 5.1 Skill 层（核心）

| 文件 | 改动性质 | 关键改动 |
|------|---------|---------|
| `.codex/skills/_shared/context-baseline.md` | 作用域收窄 | 开头加声明："本文件仅供 chapter-outline 使用"；§一~§三保持；新增 §四 "snapshot 产出规范"（引用本 spec §4.2） |
| `.codex/skills/chapter-outline/SKILL.md` | 新增输出 | 在落盘 outline_vN.md 的步骤后加一步"落盘 snapshot"；指明格式见 spec §4.2 |
| `.codex/skills/chapter-draft/SKILL.md` | 读取规则重写 | §"默认读取范围" 简化为 "snapshot + 本阶段产物"；删除原 context-baseline 子规则 |
| `.codex/skills/chapter-humanize/SKILL.md` | 读取规则重写 | 读取清单精简为"仅 `versionX-raw.md`"；不读 snapshot、不读 planning、不读 summaries；CLAUDE.md 自然载入 |
| `.codex/skills/chapter-review/SKILL.md` | 同上 + canon_break 定义更新 | canon_break 判断基础改为 "与 snapshot 内抄录的 canon/outline/master-case 内容冲突" |
| `.codex/skills/chapter-summary/SKILL.md` | 同上 | 读取规则简化；`volume` 字段回退改为 snapshot 头部 `volume` |
| `.codex/skills/chapter-pipeline/SKILL.md` | 预算契约更新 | §"上下文预算契约" 改为 "outline 按现行 context-baseline；下游只读 snapshot + 专属产物" |

### 5.2 不改动的层

- `planning/` 所有文件：不动。
- `summaries/` 所有文件：不动。
- `manuscript/chXXX/` 历史产物：不动，ch001-ch005 保持现状。
- 根级 `CLAUDE.md` / 书级 `CLAUDE.md`：不动。
- `AGENTS.md` / `planning/README.md`：只在本 spec 落地 + plan 执行阶段同步路径说明。

---

## 六、迁移策略

### 6.1 生效范围

只对 **ch006+** 生效。

### 6.2 兼容层（仅为旧章）

ch001-ch005 已完稿定版，通常不会再重跑任何 stage。但为兜底，消费 snapshot 的 3 阶段（draft / review / summary）需做兼容探测：

```
if exists(outline_vN-context.md):
    按新规则读（只读 snapshot + 专属产物）
else:
    按旧规则读（回退到 context-baseline 全套）
    # 仅为兼容 ch001-ch005
```

ch006 起，outline 必须产出 snapshot。若 ch006+ 的某 outline_vN 没 snapshot，视为 outline 阶段失败，不允许 fallback 到旧规则。

兼容层实现简单，不增加主流程复杂度。

---

## 七、成功标准 / 验证

1. **ch006 新流程完整跑通**：outline 产出 outline_v1.md + outline_v1-context.md；draft / review / summary 只读 snapshot + 专属产物完成；humanize 只读 raw 完成；不触发 `snapshot_insufficient`。
2. **旧章兼容路径**：对 ch001-ch005 任一章主动回跑 summary（模拟补算），确认 fallback 路径走旧 context-baseline，产出不变。
3. **异常路径**：手动破坏一次 snapshot（删 source_manifest / 乱序段落），确认下游能识别并报 `snapshot_malformed`。
4. **SKILL 文件行数**：draft / humanize / review / summary 各 SKILL 的读取规则段应明显简化（从 ~20 行压缩到 ~5 行），这是本方案最直观的成功信号。
5. **章内一致性核查**：对 ch006 的 review 报告，验证其引用的 canon / outline / master-case 段落与 draft 所见一致（即都从同一份 snapshot 来），不再存在 "review 读到了 draft 没读到的内容" 的情况。

---

## 八、风险 / 局限

1. **snapshot 体量较大**：单 snapshot 约 80-150KB，3 阶段（draft / review / summary）各读一遍；humanize 不读 snapshot。总 token 与现状基本持平。不要把 token 降低作为本方案收益。
2. **outline 阶段的失败放大**：outline 错漏会传导给下游所有阶段。对应缓解：snapshot 是读取结果的忠实序列化而非 LLM 概括——outline 即使在写大纲时判断错，snapshot 的事实层仍然是原文抄录，下游仍可据此正确判断。
3. **用户手动触发 snapshot 重拉的纪律**：planning 改动后若用户忘记重跑 outline，snapshot 会陈旧。这是明确接受的 tradeoff，换取架构简洁。
4. **snapshot 信息不足时绕弯**：由于严格禁止下游回源，snapshot 漏掉关键信息时，必须回 outline 重跑完整阶段才能修。对应缓解：outline 产出失败时显式 warn；下游 `snapshot_insufficient` 标记要足够醒目，让用户能快速识别需要回 outline。

---

## 九、下一步

本 spec 审核通过后，按 `superpowers:writing-plans` 产出 implementation plan：

- 建议拆分为 3-4 个 task：
  1. 更新 `_shared/context-baseline.md` + `chapter-outline/SKILL.md`（snapshot 产出）
  2. 更新 `chapter-draft` / `chapter-humanize` / `chapter-review` / `chapter-summary`（snapshot 消费 + 兼容探测）
  3. 更新 `chapter-pipeline`（预算契约）
  4. 端到端验证（ch006 新跑 + ch00X 旧兼容）

---

## 十、开放问题

无。设计已在脑暴中逐项确认。
