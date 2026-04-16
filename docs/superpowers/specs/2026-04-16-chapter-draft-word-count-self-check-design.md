# chapter-draft 字数自校强化设计

- **日期**：2026-04-16
- **范围**：`九州罪证簿/.codex/skills/chapter-draft/SKILL.md` 单文件单段改动
- **目标**：raw 落盘前尽最大努力让正文字数落入 draft 安全区间；最多 5 轮内存自校；5 轮后仍超界则按原流程正常落盘

## 背景

Task 5 落成的 `chapter-draft/SKILL.md` 第 7 步规则：
- 允许一次内存自校（补写或压缩）
- 自校不作落盘门禁；未落入安全区间仍正常落盘

观察到的痛点：
- 章节字数两侧都会乱跳（偏长 / 偏短都有）
- 仅一轮调整不足以稳定收敛到安全区间
- review 阶段拿到超界 raw 后走 humanize → review blocker → revise 下一版，成本高

## 设计

### 核心变化

把"过界只调一次"改为"最多 5 轮内存自校"。

### 具体规则（替换 chapter-draft/SKILL.md 第 7 步）

```
7. 内存中完成全文预写 + 字数自校：
   - 字数口径：正文去所有换行 + 去标题行，按 Unicode 字符数统计；禁止 `awk length()`、`wc -c` 等字节口径
   - draft 安全区间：review 目标 `[x, y]` → draft `[x + (y-x)*0.1, y - (y-x)*0.1]`（例：`[3800, 5000]` → `[3920, 4880]`）
   - 最多 5 轮内存自校：每轮按字数口径重新统计；低于下沿则补写，高于上沿则压缩；一旦落入区间立即停止
   - 每轮调整红线：补写限于既有场景加细节，不得新增场景或改节拍；压缩限于既有场景删冗句/并句，不得删节拍或合并场景
   - 全部自校在同一次 LLM 响应内完成；**不得先落盘再读回改**（违反 `_shared/guardrails.md` §三 canonical 纪律）
   - 5 轮后仍超界仍正常落盘；由 humanize / review 按原流程处理，review 按 `metadata.body_word_count` 裁决
```

### 保持不变的约定

- 字数口径（Unicode 字符数、去换行、去标题行）
- Draft 安全区间定义（review 目标区间向内收 10%）
- 调整红线（不改节拍、不新增场景、不合并场景）
- 一次整稿落盘、落盘后只做一次轻量检查（原第 8-9 步）
- `versionX-raw.md` 仍是本轮唯一 raw 发布稿
- review 仍是唯一正式字数裁决阶段

### 影响范围

**只改 1 个文件 1 个段**：`九州罪证簿/.codex/skills/chapter-draft/SKILL.md` 的输出规则 §7。

**不改**：
- 其他 stage SKILL（outline / humanize / review / summary / pipeline）
- `_shared/guardrails.md` / `_shared/review-schema.md`
- `chapter-outline/read-protocol.md`
- `CLAUDE.md`
- 任何 planning / summaries / manuscript

## 风险与兜底

- **反复调整可能平滑化文本**：补/压限定在既有场景的冗句层级，加之 LLM 收敛后立即停止，绝大多数章节只需 1-2 轮；5 轮是硬上限，不是"必须跑满 5 轮"
- **极端章节 5 轮后仍超界**：不阻断流程，照常落盘；后续 humanize → review 按原来的 `length_out_of_range` blocker 规则处理
- **canonical 纪律**：全部在同一次 LLM 响应内完成；不落盘再读回，不违反 guardrails §三

## 不在本次范围

- 不引入"严格模式 vs 宽松模式"开关
- 不在 metadata 加 `word_count_missed_target` 字段（原流程已经由 review 用 `length_out_of_range` 处理超界情况，冗余）
- 不调整 draft 安全区间的 10% 收缩系数
- 不改变 review 的目标区间或 blocker 规则
