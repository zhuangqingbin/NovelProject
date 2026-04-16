---
name: chapter-draft
description: 基于批准版大纲生成章节正文原稿，输出 versionX-raw.md。
---

# 章节正文原稿阶段

> 本文件是通用骨架。本书写法规则、写作 skill 选择与场景要求见本书 `.codex/skills/chapter-draft/OVERRIDE.md`，执行前必须先读取。

> 仅负责正文 raw 阶段，以批准版 `outline_vN.md` 为唯一大纲来源，输出 `manuscript/chapters/chXXX/proses/versionX-raw.md`。

## 共享基准输入

先读 `_shared/context-baseline.md`，按其共享读取规则建立本章上下文。同章内“一次整读、后续定点回查”。

## Skill 加载顺序

- 起步只读本 skill、共享基线、必要角色卡与上一章尾段
- 不补读上游生成类 skill；只沿用已批准大纲
- 未进入评审/归档阶段前不预读 `chapter-review`、`chapter-summary`

## 本 skill 专属输入

- 当前章节实际需要的角色卡正文（按 `_shared/context-baseline.md` 的角色读取规则补读）
- 上一章定稿末尾 `500-800` 字（如存在）
  仅读取上一章定稿正文尾段；不得读取前章全文或其他文件，也不得用 `rg`、全文 `sed`、全文 `cat` 扫描。
- 默认不读取其他章节的 `versionX-review.md` 或其 `## 章节评审报告` 附录；跨章节衔接只认上一章正文尾段与共享 `summaries/`。
- 若当前要写的是同章 `version2+`，则必须读取同章上一轮 `versionX-review.md`；该评审稿的中文评审正文是本轮改稿主输入，不得跳过。

## 默认读取范围

- 本章批准版 `outline_vN.md`
- `planning/story/outline.md` 只读当前章条目、前后各 `2` 章条目与当前卷卷首概述段
- `rolling-summary.md` 只读 `读取约定`、`前情压缩`、`近章详细`
- `continuity-dashboard.md` 只读热区
- 只有当前章明确续追旧伏笔、旧知识状态或旧能力边界时，才允许按 `chapter_id` / 条目名定点回查 `rolling-summary.md` 归档详细或 `continuity-dashboard.md` 冷区

## 写之前必须先读

1. 先完整读取 `_shared/context-baseline.md`，并执行其中定义的全部共享读取规则。
2. 按 `_shared/context-baseline.md` 中的角色读取规则，补读本章实际需要的角色卡正文。
3. 如果存在上一章文件，读取最后 `500-800` 字，保持语气和钩子衔接。

同章复用规则：
- 同一章节任务的连续轮次内，默认复用已经读入的共享基线与共享文件，不重复逐文件读取。
- 只有命中 `_shared/context-baseline.md` 中定义的重读条件时，才重新执行这份读前清单。
- 若当前续写的是同章 `version2+`，必须读取上一轮 `versionX-review.md`，把其中 `Hard Blockers`、`Major Risks`、`Minor Risks`、`优先修改建议`、`top_actions` 和 `previous_review_delta` 映射成本轮具体改稿目标。

## 执行硬约束 / 叙事与风格红线

> 覆写：本书题材定位、叙事规则、修行战力红线、人物情感、结构长线、反 AI 腔与风格红线见本书 CLAUDE.md 与 OVERRIDE.md。

## 共享 Guardrails

见 `_shared/guardrails.md`。

## 轮次与预算定义

- `versionX` 是文件前缀，不等于正式评审次数
- `versionX-raw.md` 是本轮唯一允许落盘的 raw 发布稿，不是试错草稿
- 完成一次 `chapter-review` 并落出 `versionX-review.md` 才算消耗 1 次正式评审
- 外部指令中的“最多 N 轮/N 次审阅/review budget = N”一律解释为最多 N 次正式 `chapter-review`
- 当前版 raw 不成立时只能在内存中继续压缩重排后再写出同一份 `versionX-raw.md`；对应 review 生成前不得创建 `versionX+1-raw.md`

## Canonical 写入纪律

通则见 `_shared/guardrails.md`。

## 输出规则

1. 确认批准版大纲（`outline_vN.md`）
2. 确认共享基线可复用；按共享基线的单章单次整读契约执行。确认章节硬规则已生效
3. > 覆写：本书配角修行自检规则见 OVERRIDE.md（如有）
4. 若当前是 `version2+`，先把上一轮 `versionX-review.md` 的中文评审结论整理成改稿清单；本轮 raw 必须逐项响应上一轮 review，而不是只凭大纲自由重写
5. **调用 OVERRIDE.md 中指定的写作 skill**（默认 `cw-prose-writing`），以大纲为基础一次写出正文
6. 写入前必须先在内存中完成全文预写与自检；本阶段可基于篇幅体感向目标区间靠拢；正式计数与是否因此构成 blocker，统一留给 `chapter-review` 裁决
7. > 覆写：本书 version1 raw 的成立条件见 OVERRIDE.md
8. 保存到 `proses/version1-raw.md`
9. 对应 review 生成前不得因 raw 自校失败创建额外 raw 文件；若预写后仍明显冗长、失衡或推进不足，只能在前述那一次内存内调整中收束；不得仅因疑似偏长 / 偏短在 `review` 前新开 `versionX+1-raw.md`，也不得继续追加第二次长度调整
10. 落盘后自检只允许一次轻量检查；不得因长度问题触发写后多轮自校循环，也不在本阶段把字数统计或篇幅判断当作单独门禁
11. 只有上一轮已完成 review 且用户要求继续修改时，才开启 `version2-raw.md` 等新 version
12. 开启 `version2+` 时，必须把上一轮 `versionX-review.md` 里的中文评审结论真正落实到新稿；至少要对上一轮 blocker、主要风险和优先修改建议给出对应修正，不能只把上一轮 review 当成开启新版本的信号
