---
name: chapter-review
description: 评审清洗稿，输出带评审报告的工作稿 versionX-review.md。
---

# 章节统一评审

> 本文件是通用骨架。本书 blocker 定义、评分维度、通过阈值与功能豁免细则见本书 `.codex/skills/chapter-review/OVERRIDE.md`，执行前必须先读取。

> 仅负责评审：读取 `versionX-anti.md`，输出 `versionX-review.md`，不改写 raw、anti、定稿或 summaries。

## 共享基准输入

确认 `_shared/context-baseline.md` 共享基线是否仍可复用；失效时重读。同章内“一次整读、后续定点回查”。

## 本 skill 专属输入

- 评审对象：`proses/versionX-anti.md`
- 本章最新 `outline_vN.md`（优先于总大纲做章节定位）
- 上一章定稿末尾 500-800 字（仅核衔接；不读全文、不 `rg`/`sed`/`cat` 扫描）
- 不读其他章节的 review/评审附录/评分 JSON；只有用户要求历史对照时才补读

## 输入流程

1. 确认共享基线可复用；命中重读条件时重新执行
2. 读取专属输入，建立评审上下文
3. 默认输入 `versionX-anti.md`，输出 `versionX-review.md`
4. 从路径提取 `chapter_id`、`draft_version`、卷/章号
5. 若输出文件已存在（含旧骨架遗留的 anti 正文 + 评审附录），整份覆盖为新骨架内容：评审报告 + JSON，不保留旧正文
6. 可选阈值参数，默认见 OVERRIDE.md
7. 若当前评审的是同章 `version2+`，必须读取同章上一轮 `versionX-review.md`，用于生成本轮 `上一版变化` 与 `previous_review_delta`；不得省略成“无上一版可对照”

同章复用：连续评审轮次默认复用已读上下文；命中重读条件时才重新执行。

## 版本冻结与评审边界

- 只以 `versionX-anti.md` 正文本体为评审对象
- `versionX-raw.md` 为上游冻结产物，不属评审输入，不以其 diff 为默认输入
- 输出 `versionX-review.md` 只含评审报告 + Machine Readable JSON 块，**不再 append anti 正文**；anti.md 独立保留作为正文冻结版
- 下游 `chapter-summary` 将 `versionX-anti.md` 作为正文来源、`versionX-review.md` 作为评分与 metadata 来源，分别读取
- 不改写 raw、anti、正文定稿或 summaries
- 结论为 `revise` 时修改落到下一轮 `versionX+1`

## Canonical 写入纪律

通则见 `_shared/guardrails.md`。补充：
- `versionX-review.md` 为本阶段唯一 canonical 输出；内容只包含评审报告 + JSON，不再 append anti 正文
- 评审前在内存中整理完整报告与 JSON，一次性写入；不先写半份再补丁
- 报告结构/分数/JSON 不确定时继续在内存中修整，不对 review 文件多次试写
- 有正文层问题则开启下一版
- 当前 `versionX-review.md` 一旦写入成功且 `decision` 已确定，必须立刻结束当前 invocation；不得再对当前版或旧版 `versionY-review.md` 做 `tail`、`sed`、`cat`、整文件回读、报告抽样或历史 machine-readable JSON 回放

## 分层读取策略

### 1. 必读层
- `_shared/context-baseline.md` 及其共享读取规则
- 专属输入：评审正文、本章大纲、上一章尾段

### 2. 章节定位层

评分前必须锚定：所在卷、章号、outline 预定功能、上一章末态、本章预期推进。

- 本章 `outline_vN.md` 负责章节级功能、场景与章尾钩子的直接定位
- `planning/story/outline.md` 只读当前章条目、前后各 `2` 章条目与当前卷卷首概述段，用于校正卷内位置、邻章衔接与当前卷推进节奏

> 覆写：本书章节定位层具体读取路径见 OVERRIDE.md §分层读取策略覆写

### 3. 按需补读层
- 关键角色大段戏：补读角色卡
- 核对世界观基础设定：读 planning/systems 相关文件

### 4. 辅助层规则
- `[待补]` 不直接算 `canon_break`；只有硬写死且与已锁事实冲突时才升级
- `rolling-summary.md` 默认只读 `读取约定`、`前情压缩`、`近章详细`；只有本章明确需要回查旧章时，才允许按 `chapter_id` 定点读取 `归档详细`
- `rolling-summary.md` 的章末状态可用于衔接；与正文末尾冲突时以正文为准
- 上一章衔接不得借读其他章节评审稿替代
- `continuity-dashboard.md` 默认只读热区；只有命中旧线索、旧角色状态、旧能力边界时，才允许定点读取冷区；评审重点是新章是否与其矛盾
- `stable-facts-dashboard.md` 只补未接入 `planning/` 的长期约束；不覆盖 `planning/`
- `planning/` 是唯一事实性稳定层基准；与其正面冲突一律 `hard_blocker`

## 职责

统一评审 + 风险分级 + 文章分 + 定稿判定 + 修改优先级。一致性是评审核心部分。整份写入 `versionX-review.md`（评审报告 + JSON，不含 anti 正文）。

## 评审顺序

1. 识别正文本体，准备替换旧评审附录
2. 按分层策略读取上下文
3. 锚定章节位置与预期推进
4. 识别功能类型与场景类型
5. 找 hard_blockers
6. 整理 major_risks 和 minor_risks
7. 多维评分
8. 给出 decision
9. 输出报告与 JSON
10. 一次写入，立刻结束当前评审；停止对当前 review 的进一步试写、回读与历史回放

## 章节定位与功能豁免

每次评审先声明：卷、chapter_id、draft_version、outline 预定功能、上一章末态、场景类型、是否卷首/卷尾/破境章。

常见功能类型：破境章 / 卷首衔接章 / 卷尾逼问章 / 博弈章 / 战斗章 / 暗线暗场章 / 过渡章

原则：锚点评分打“在该功能下完成得如何”，不强求面面俱到。但以下永不豁免：正典一致性、知识边界、角色不失真、术语不乱换。

> 覆写：本书功能豁免细则见 OVERRIDE.md §功能豁免细则

## 正文长度裁决

- `chapter-review` 是正文主文长度的唯一正式计数阶段。
- 计数对象固定为 `versionX-anti.md` 的正文本体，口径与 `metadata.body_word_count` 完全一致：先去掉所有换行，再按 Unicode 字符计数；同时去掉标题行，不含评审报告、分隔线、附录、说明文字。
- `metadata.body_word_count` 必须按 UTF-8 文本的 Unicode 字符数统计，先去掉所有换行；不计标题行，不把字节数当字数；禁止使用 `awk length()`、`wc -c` 等按字节口径统计中文正文。
- 默认目标区间继承本书章节硬规则；若本章最新 `outline_vN.md` 明确写了不同的预估字数或放宽依据，以该大纲为准。
- 只要 `metadata.body_word_count` 不在本章目标区间内，默认记为 `length_out_of_range`，并作为 `hard_blockers` 的首条输出。
- `length_out_of_range` 不参与文章分换算，但会直接阻断过稿；除非本章已有明确放宽依据，否则命中后 `decision` 只能是 `revise`。

## Hard Blockers

任一命中即不可定稿。

> 覆写：本书 Hard Blocker 完整定义见 OVERRIDE.md §Hard Blockers

通用 hard blocker（骨架层，所有书适用）：

1. **length_out_of_range** — `chapter-review` 统一计数后的正文主文不在本章目标区间内；默认作为 `hard_blockers` 首条输出；除非已在章节定位中明确写出放宽依据，否则不得豁免
2. **canon_break** — 与 planning 已坐实内容冲突；卷级推进/势力归属/人物定位写反；硬术语乱换；3 次以上关键术语替换可直接升 blocker
3. **knowledge_leak** — 角色越级知道信息；推测写成坐实；深层答案抢跑

规则：`hard_blockers > 0` 时 decision 只能是 `revise`；分数仍正常计算。

## Blocker 与评分维度绑定

- 只对语义直接对应的 `hard_blockers` 设置强制维度上限；其他维度如有独立证据，仍可正常下调，但不得仅因 blocker 命中而自动连坐降分
- `length_out_of_range` 仍主要作为门禁 blocker，不强绑评分维度上限

> 覆写：本书 blocker 与评分维度绑定规则见 OVERRIDE.md §Blocker 与评分维度绑定

## 多维评分

锚点 0-5（步长 0.5），换算：`weighted_score = round(anchor_score / 5 * weight)`

锚点定义：5=几乎不需改 / 4=轻微毛边 / 3=需定向修改 / 2=明显发虚 / 1=大面积失手 / 0=基本失效

### 评分维度

命中已绑定的 `hard_blockers` 时，对应评分维度锚点评分不得高于绑定中规定的上限。

> 覆写：本书评分维度与权重见 OVERRIDE.md §评分维度

## 判定规则

默认阈值见 OVERRIDE.md。通过条件须全部满足：

1. hard_blockers = 0
2. article_score >= threshold

> 覆写：本书通过阈值与维度最低分要求见 OVERRIDE.md §判定规则覆写

章节结构/长线推进/节奏允许因功能定位一档浮动，但须明确解释。卷首/卷尾/破境/公开听证章从严。

结果标签：`pass`（可定稿）/ `revise`（按建议继续改）

风险分级：
- `hard_blockers` — 阻断定稿
- `major_risks` — 明显拉低质量
- `minor_risks` — 可后修毛边

### 校准约束

> 覆写：本书评分校准约束见 OVERRIDE.md §校准约束

## 输出格式

整份写入 `versionX-review.md`（不再 append 到其他文件末尾，不再含 anti 正文）：

```markdown
# 章节评审报告

（短版人读结论 — 六区块：章节定位 → 上一版变化 → 一致性与风险 → 评分与过稿判定 → 优先修改建议 → Machine Readable）
```

先输出短版人读结论，再输出固定键名 JSON 块。整文件结构稳定、便于 `chapter-summary` 直接整读。

### 人读版压缩规则

- 只保留影响“是否过稿/下一步怎么改”的信息
- 六个区块必须按固定顺序输出：`章节定位` → `上一版变化` → `一致性与风险` → `评分与过稿判定` → `优先修改建议` → `Machine Readable`
- `章节定位` 4-7 行；`上一版变化` 3 行内（无上一版固定写 `无上一版可对照`）
- `Hard Blockers` 最多 2 条、`Major Risks` / `Minor Risks` 各最多 3 条，只保留最高优先级
- 风险条目固定写法：`code | evidence | impact | fix`
- `优先修改建议` 最多 3 条，且必须与 JSON 的 `top_actions` 保持一致
- 分项得分表保留；被截短时 JSON 中 `hard_blockers_total` / `major_risks_total` / `minor_risks_total` 必须保留真实总数

### 人读版结构

前五个区块是人读版结论；`Machine Readable` 是固定的尾部 JSON 块。

**章节定位**
必须包含：卷、chapter_id、draft_version、outline 预定功能、上一章末态、场景类型、是否卷首/卷尾/破境章

**上一版变化**
只允许：已修 / 未修 / 新增；无上一版时固定写 `无上一版可对照`
- 若当前是 `version2+`，则这里必须对照同章上一轮 `versionX-review.md` 的中文评审正文、问题清单与 `top_actions` 填写，不得写成 `无上一版可对照`

**一致性与风险**
固定拆成：`Hard Blockers` / `Major Risks` / `Minor Risks`
每条风险都必须使用：`code | evidence | impact | fix`

**评分与过稿判定**
必须包含：正文字数、文章分、定稿判定、阈值、各级风险总数、分项得分表
若字数超区间，必须明确显示 `length_out_of_range`

**优先修改建议**
最多 3 条；内容必须与 `top_actions` 一致

### Machine Readable

先输出短版人读结论（前五区块），最后输出 JSON 块；JSON 结构、字段定义、口径与示例统一见 `_shared/review-schema.md`。本 skill 只按该文件产出，不重定义。

JSON 块外层形式固定为：

```json
{
  "schema_version": 4,
  "skill": "chapter-review",
  ...
}
```

（字段细节不在本文件重复，见 `_shared/review-schema.md`。）

## 评分原则

- 不让语言分掩盖硬伤
- 不让爽点掩盖证链空心
- 不让情感戏分掩盖角色越线
- 不让单章热闹掩盖长线掉线
- 不让“会写气氛”替代“真写到核心推进”
- 不让破境/高光掩盖体系虚化
