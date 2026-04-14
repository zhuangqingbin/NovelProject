---
name: chapter-draft
description: >
  基于已批准大纲生成《九州罪证簿》的正文原稿。
  只输出 `versionX-raw.md`，不负责去 AI、评审或摘要更新。
---

# 章节正文原稿阶段

> 本 skill 只负责正文 raw 阶段。
> 它以批准版 `outline_vN.md` 为唯一大纲来源，输出 `manuscript/chapters/chXXX/proses/versionX-raw.md`。

## 共享基准输入

- 先读取 `.codex/skills/_shared/context-baseline.md`
- 再按其中定义的共享 `planning/` 基准输入与共享 `summaries/` 基准输入建立本章上下文
- 同章内必须遵守共享基线的“一次整读、后续只做定点回查”规则；不得绕过共享基线自行重复整读同一共享文件

## Skill 加载顺序

- 起步阶段只读取 `chapter-draft`、共享基线、必要角色卡与上一章尾段。
- 未进入大纲阶段前，不预读 `cw-brainstorming`、`writer-chendong`。
- 未进入评审阶段前，不预读 `chapter-review/SKILL.md`。
- 未进入定稿归档阶段前，不预读 `summary-updater/SKILL.md`。
- 本 skill 自带章节脑暴步骤；只使用本书需要的 `cw-brainstorming` 与 `writer-chendong`，不要额外调用 generic superpower `brainstorming`。

## 本 skill 专属输入

- 当前章节实际需要的角色卡正文（按 `.codex/skills/_shared/context-baseline.md` 的角色读取规则补读）
- 上一章定稿末尾 `500-800` 字（如存在）
  仅读取上一章定稿正文尾段；不得读取前章全文或其他文件，也不得用 `rg`、全文 `sed`、全文 `cat` 扫描。
- 默认不读取其他章节的 `versionX-review.md` 或其 `## 章节评审报告` 附录；跨章节衔接只认上一章正文尾段与共享 `summaries/`。

## 写之前必须先读

1. 先完整读取 `.codex/skills/_shared/context-baseline.md`，并执行其中定义的全部共享读取规则。
2. 按 `.codex/skills/_shared/context-baseline.md` 中的角色读取规则，补读本章实际需要的角色卡正文。
3. 如果存在上一章文件，读取最后 `500-800` 字，保持语气和钩子衔接。

同章复用规则：
- 同一章节任务的连续轮次内，默认复用已经读入的共享基线与共享文件，不重复逐文件读取。
- 只有命中 `.codex/skills/_shared/context-baseline.md` 中定义的重读条件时，才重新执行这份读前清单。

## 这本书的章节硬规则

- 默认视角：第三人称有限视角，优先跟随宁无咎
- 章节字数：3000-5000 字
- 章节结构：3-5 个场景节拍
- 每章至少推进三样东西：
  1. 一条证据线
  2. 一条卷宗状态线（待核/已定/附妖/可焚/留底/移总库等）
  3. 一条人物关系或立场线
- 若本章有活跃配角承接修行场面，至少检查一次该角色是否推进了“成长 / 代价 / 认知变化”之一；若没有，也应避免连续多章只把同一配角写成静态展示
- 每章结尾必须留下"下一步必须追"的钩子：
  - 新证物
  - 名字异常
  - 一页副卷
  - 一道批印
  - 一个旧契回响
  - 一次程序门槛变化

## 本书风格红线

以下规则是《九州罪证簿》专属补充。

- 写"案感"，不是写流水账说明文
- 写"人被写死"的寒意，不能只是念设定
- 写"卷宗决定生死"的制度压迫感
- 写"修仙升级"时，必须落在证、名、判、脉、州、天的具体回流上
- 紧张场面用短句；听证、核卷、谈判场面用清晰而有压迫的长句

## 明确禁止

- 不要把《九州罪证簿》写成普通打怪升级文
- 不要把宁无咎写成全能嘴炮型神探
- 不要在证链没成时提前宣布真相
- 不要把任何势力写成纯黑纯白
- 不要频繁使用"心中暗道、眸光深邃、嘴角勾起、一股强大气息、竟然、不禁、缓缓地"
- 不要用"他们交手数十招"概括动作戏
- 不要让角色在战斗或听证中一口气把世界观解释成 PPT

## 轮次与预算定义

- `versionX` 指“第 X 轮正文方案”的文件前缀，不等于正式评审次数。
- `versionX-raw.md` 是本轮正文阶段唯一允许落盘的 raw 发布稿，不是试错草稿。
- 只有完成一次 `chapter-review`、并落出一份 `versionX-review.md` 后，才算消耗 **1 次正式评审 / 1 个 review round**。
- 若外部 runner、批处理脚本或用户指令写了“最多 N 轮”“最多 N 次审阅”“review budget = N”，默认一律解释为“最多 N 次正式 `chapter-review`”，**不是**“最多 N 个 `raw` 版本”。
- 若当前版正文在落盘前仍不成立，只能继续在内存中压缩、重排、删冗后再尝试一次写出同一份 `versionX-raw.md`；在该版对应的 `versionX-review.md` 生成之前，不得用 `versionX+1-raw.md` 承接这一版的 raw 自校。

## Canonical 文件写入纪律

- `outline_vN.md`、`versionX-raw.md`、`versionX-anti.md`、`versionX-review.md` 都视为 canonical 文件。
- 写入 canonical 文件前，先在内存中整理该文件的最终文本；不要用“先写一版再靠多次 patch 慢慢逼近”的方式试探。
- 同一阶段内，对同一 canonical 文件只允许一次整稿写入；若规则另允许一次局部 patch，该 patch 也必须是定点修补，不得再次把整份文件当草稿重写。
- canonical 文件落盘后，如需自检，只允许一次轻量检查：字数、头尾、或定点片段三者择一；不得为常规自检反复输出整文件 diff、整文件 `sed` / `cat`、`cmp` 或写后回读循环。
- 若需要第二次以上结构性改动，直接进入下一版或下一阶段，不在旧 canonical 文件上继续试写。

## 输出规则

### 第二步：生成正文发布稿

1. 确认用户已批准的大纲版本（`outline_vN.md`），后续正文基于该版本展开
2. 确认共享基线仍可复用；只有命中 `.codex/skills/_shared/context-baseline.md` 的重读条件时，才重新执行 **「写之前必须先读」清单**。同时确认 **这本书的章节硬规则** 已保持生效，**未完成不得开始写正文初稿**
3. 若本章有活跃配角承接修行戏，先自检一句：该角色这章是只有“出手”，还是在所属修路上发生了可感知变化；变化可以是成长、代价、裂缝或收束，不强求破境
4. **调用 `cw-prose-writing` `writer-chendong`** 做风格发现和写作工艺指导，同时遵守上面的“本书风格红线”和“明确禁止”，以 `outline_vN.md` 大纲为基础一次写出正文发布稿
5. 在写入 `version1-raw.md` 前，必须先在内存中完成全文预写与自检；自检通过前，不得落盘任何 `versionX-raw.md`
6. `version1-raw.md` 一旦写出，就必须同时满足：位于本章目标字数区间、结构完整、核心推进成立
7. 正文发布稿保存到 `manuscript/chapters/chXXX/proses/version1-raw.md`；它是本轮正文阶段唯一允许落盘的 raw canonical 文件，不是试错草稿
8. 在当前版对应的 `versionX-review.md` 生成之前，不得因 raw 自校失败继续创建 `versionX+1-raw.md` 等额外 raw 文件；若预写后仍不成立，只能继续在内存中压缩、重排、删冗后再尝试一次写出当前版的 `versionX-raw.md`
9. `version1-raw.md` 落盘后的自检只允许一次轻量检查；不得通过反复整文件 diff / 整文件回读来逼近目标字数、节奏或修路信号
