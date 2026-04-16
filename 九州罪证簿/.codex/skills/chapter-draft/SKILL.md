---
name: chapter-draft
description: >
  基于批准版大纲生成《九州罪证簿》正文原稿，仅输出 `versionX-raw.md`。
---

# 章节正文原稿阶段

> 仅负责正文 raw 阶段，以批准版 `outline_vN.md` 为唯一大纲来源，输出 `manuscript/chapters/chXXX/proses/versionX-raw.md`。

## 共享基准输入

本阶段 planning/summaries 语境全部来自 snapshot（见 `## 默认读取范围`）。**不读 `_shared/context-baseline.md`**。

## Skill 加载顺序

- 起步只读本 skill、snapshot 与上一章尾段（角色卡从 snapshot 内抄录的 `planning/characters/` 段读取，不再独立加载原文件）
- 不补读上游生成类 skill；只沿用已批准大纲
- 未进入评审/归档阶段前不预读 `chapter-review`、`chapter-summary`

## 本 skill 专属输入

- 本章出场角色的角色卡正文：从 snapshot 内抄录的 `planning/characters/<name>.md` 段读取，不独立打开角色卡原文件
- 上一章定稿末尾 `500-800` 字（如存在）
  仅读取上一章定稿正文尾段；不得读取前章全文或其他文件，也不得用 `rg`、全文 `sed`、全文 `cat` 扫描。
- 默认不读取其他章节的 `versionX-review.md` 或其 `## 章节评审报告` 附录；跨章节衔接只认上一章正文尾段与 snapshot 内抄录的 `summaries/` 段。
- 若当前要写的是同章 `version2+`，则必须读取同章上一轮 `versionX-review.md`；该评审稿的中文评审正文是本轮改稿主输入，不得跳过。

## 角色卡按需加载

写正文前，先从批准版大纲的「本章出场角色」清单确认本章角色；只读取清单中角色的角色卡，不整读 `planning/characters/`。如大纲未提供该清单，回退到 `CAST_INDEX.md` 按当前章关键词筛选，仍不得全量读取。

## 写作 skill 路径约定

本阶段正文写作调用 `cw-prose-writing` + `writer-chendong` 两个 skill 做风格指导，遵守风格红线和禁止项。

两个 skill 均只存在于工作区根 `NovelProject/.codex/skills/`，本书目录 `九州罪证簿/.codex/skills/` 下不会有同名覆盖。读取时直接使用：

- `../.codex/skills/cw-prose-writing/SKILL.md`
- `../.codex/skills/writer-chendong/SKILL.md`

不得先尝试 `.codex/skills/writer-chendong/SKILL.md`（书级）再回退到工作区根；书级路径不存在，多试一次是确定性失败的 exec，浪费 token。

## 默认读取范围

本阶段只读 snapshot + 本阶段专属产物：

- `outlines/outline_vN-context.md`（snapshot，由 chapter-outline 产出；结构见 `_shared/context-baseline.md` §四）
- 本章批准版 `outlines/outline_vN.md`
- 上一章定稿末尾 500-800 字（如存在）
- (version2+) 上一轮 `proses/versionX-review.md`

**不读任何原始 `planning/` 或 `summaries/` 文件。** snapshot 信息不足时，在本阶段产物 metadata 记录 `snapshot_insufficient: true` 与原因（例如"角色 X 的角色卡不在 source_manifest"），不自行回源原文件；反馈给用户，由用户决定是否回 outline 重跑。

**兼容探测（仅为旧章 ch001-ch005）**：若 `outlines/outline_vN-context.md` 不存在，回退到旧规则——按 `_shared/context-baseline.md` §一~§三 全套读取（瘦索引 + 卷概述 + chapter slice + canon + master-case + institutions + power-system + character cards + summaries）。ch006 起 snapshot 必须存在；ch006+ 若 snapshot 缺失，视为 outline 阶段未完成，**不允许 fallback**，直接报错要求重跑 outline。

## 写之前必须先读

1. 读取 `outlines/outline_vN-context.md`（snapshot）。不存在时走兼容探测（见 `## 默认读取范围`）。
2. 读取本章批准版 `outlines/outline_vN.md`。
3. 如果存在上一章定稿文件，读取最后 `500-800` 字，保持语气和钩子衔接。
4. 若当前续写的是同章 `version2+`，必须读取上一轮 `proses/versionX-review.md`，把其中 `Hard Blockers`、`Major Risks`、`Minor Risks`、`优先修改建议`、`top_actions` 和 `previous_review_delta` 映射成本轮具体改稿目标。

**不读 `_shared/context-baseline.md`。** 本阶段的 planning/summaries 语境全部来自 snapshot，不需要独立执行 context-baseline 读取协议。

同章复用规则：
- 同一章节任务的连续轮次内，默认复用已经读入的 snapshot；不重复读 snapshot 文件。
- 只有当 `outline_vN` 换版（用户批准新版后）时，才重新读取新的 `outline_vN-context.md`。

## 执行硬约束 / 叙事与风格红线

- 执行层硬数字见 `_shared/context-baseline.md` §六
- 本书题材定位、叙事规则、修行战力红线、人物情感、结构长线、反 AI 腔与风格红线见 `CLAUDE.md` §一~§七

## 共享 Guardrails

见 `_shared/guardrails.md`。

## 轮次与预算定义

- `versionX` 是文件前缀，不等于正式评审次数
- `versionX-raw.md` 是本轮唯一允许落盘的 raw 发布稿，不是试错草稿
- 完成一次 `chapter-review` 并落出 `versionX-review.md` 才算消耗 1 次正式评审
- 外部指令中的"最多 N 轮/N 次审阅/review budget = N"一律解释为最多 N 次正式 `chapter-review`
- 当前版 raw 不成立时只能在内存中继续压缩重排后再写出同一份 `versionX-raw.md`；对应 review 生成前不得创建 `versionX+1-raw.md`

## Canonical 写入纪律

通则见 `_shared/guardrails.md`。

## 输出规则

1. 确认批准版大纲（`outline_vN.md`）
2. 确认 snapshot 可复用；snapshot 不存在或失配时走 `## 默认读取范围` 的兼容探测。确认章节硬规则已生效
3. 若有活跃配角修行戏，自检该角色是否有可感知变化（成长/代价/裂缝/收束）
4. 若当前是 `version2+`，先把上一轮 `versionX-review.md` 的中文评审结论整理成改稿清单；本轮 raw 必须逐项响应上一轮 review，而不是只凭大纲自由重写
5. **调用 `cw-prose-writing` `writer-chendong`** 做风格指导，遵守风格红线和禁止项，以大纲为基础一次写出正文
6. 写入前必须先在内存中完成全文预写与自检；在内存中按正式口径统计正文字数（去掉标题行、去掉所有换行后按 Unicode 字符数计数；禁止 `awk length()`、`wc -c` 之类字节口径，也禁止把字节数当字数）。由于 `chapter-humanize` 阶段会有增删扰动，draft 字数安全区间须比 review 目标区间向内各收 10%：若 review 目标区间为 `[x, y]`（例如 `[3800, 5000]`），draft 安全区间为 `[x + (y-x)*0.1, y - (y-x)*0.1]`（即 `[3920, 4880]`）。字数低于下沿时在内存中做一次向中值靠拢的补写；字数高于上沿时在内存中做一次向中值靠拢的压缩；该调整只用于 draft 自校收束，不作 blocker 依据——正式 blocker 裁决仍由 `chapter-review` 按 `metadata.body_word_count` 对 review 目标区间 `[x, y]` 执行
7. `version1-raw.md` 须满足：结构完整、核心推进成立、可直接进入 anti；有配角修路信号时确认已体现；字数尽量落在 draft 安全区间 `[x + (y-x)*0.1, y - (y-x)*0.1]` 内。允许一次内存内调整（补写、收束节拍、压缩冗长合并计为同一次；补写限于在既有场景内加细节，不得新增场景或改节拍；压缩限于在既有场景内删冗句/并句，不得删节拍或合并场景）；该调整不得作为落盘门禁或失败条件——未落入安全区间时仍正常落盘，由 `chapter-review` 裁决
8. 保存到 `proses/version1-raw.md`
9. 对应 review 生成前不得因 raw 自校失败创建额外 raw 文件；若预写后仍明显冗长、失衡、推进不足或配角修路信号不成立，只能在前述那一次内存内调整中收束；不得仅因疑似偏长 / 偏短在 `review` 前新开 `versionX+1-raw.md`，也不得继续追加第二次长度调整
10. 落盘后自检只允许一次轻量检查；不得因长度问题触发写后多轮自校循环，也不在本阶段把字数统计或篇幅判断当作单独门禁
11. 只有上一轮已完成 review 且用户要求继续修改时，才开启 `version2-raw.md` 等新 version
12. 开启 `version2+` 时，必须把上一轮 `versionX-review.md` 里的中文评审结论真正落实到新稿；至少要对上一轮 blocker、主要风险和优先修改建议给出对应修正，不能只把上一轮 review 当成开启新版本的信号
