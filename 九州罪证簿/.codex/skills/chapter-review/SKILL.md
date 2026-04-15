---
name: chapter-review
description: >
  评审《九州罪证簿》章节正文，输出风险、评分、定稿结论与修改优先级。
---

# 章节统一评审

> 仅负责评审：读取 `versionX-anti.md`，输出 `versionX-review.md`，不改写 raw、anti、定稿或 summaries。

## 共享基准输入

确认 `_shared/context-baseline.md` 共享基线是否仍可复用；失效时重读。同章内"一次整读、后续定点回查"。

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
5. 若输出文件有旧评审区块，先移除再 append
6. 可选阈值参数，默认 86
7. 若当前评审的是同章 `version2+`，必须读取同章上一轮 `versionX-review.md`，用于生成本轮 `上一版变化` 与 `previous_review_delta`；不得省略成“无上一版可对照”

同章复用：连续评审轮次默认复用已读上下文；命中重读条件时才重新执行。

## 版本冻结与评审边界

- 只以 `versionX-anti.md` 正文本体为评审对象
- `versionX-raw.md` 为上游冻结产物，不属评审输入，不以其 diff 为默认输入
- 输出仅限"移除旧附录 + append 新评审报告"；不改写 raw/anti/正文主文
- 结论为 `revise` 时修改落到下一轮 `versionX+1`

## Canonical 写入纪律

通则见 `_shared/guardrails.md`。补充：
- `versionX-review.md` 为本阶段唯一 canonical 输出
- 评审前在内存中整理完整报告与 JSON，一次性 append；不先 append 半份再补丁
- 附录结构/分数/JSON 不确定时继续在内存中修整，不对 review 文件多次试写
- 有正文层问题则开启下一版
- 当前 `versionX-review.md` 一旦写入成功且 `decision` 已确定，必须立刻结束当前 invocation；不得再对当前版或旧版 `versionY-review.md` 做 `tail`、`sed`、`cat`、整文件回读、附录抽样或历史 machine-readable JSON 回放

## 分层读取策略

### 1. 必读层
- `_shared/context-baseline.md` 及其共享读取规则
- 专属输入：评审正文、本章大纲、上一章尾段

### 2. 章节定位层

评分前必须锚定：所在卷、章号、outline 预定功能、上一章末态、本章预期推进。

- 本章 `outline_vN.md` 负责章节级功能、场景与章尾钩子的直接定位
- `planning/story/outline.md` 只读当前章条目、前后各 `2` 章条目与当前卷卷首概述段，用于校正卷内位置、邻章衔接与当前卷推进节奏
- `master-case.md`、`concept.md` 只在前两层仍不足以判断本章责任时补读，不得先于前两层扩大范围

### 3. 按需补读层
- 关键角色大段戏：补读角色卡
- 核对州域/势力/资源：读 `planning/systems/world-bible.md`

### 4. 辅助层规则
- `[待补]` 不直接算 `canon_break`；只有硬写死且与已锁事实冲突时才升级
- `rolling-summary.md` 默认只读 `读取约定`、`前情压缩`、`近章详细`；只有本章明确需要回查旧章时，才允许按 `chapter_id` 定点读取 `归档详细`
- `rolling-summary.md` 的章末状态可用于衔接；与正文末尾冲突时以正文为准
- 上一章衔接不得借读其他章节评审稿替代
- `continuity-dashboard.md` 默认只读热区；只有命中旧线索、旧角色状态、旧能力边界时，才允许定点读取冷区；评审重点是新章是否与其矛盾
- `stable-facts-dashboard.md` 只补未接入 `planning/` 的长期约束；不覆盖 `planning/`
- `planning/` 是唯一事实性稳定层基准；与其正面冲突一律 `hard_blocker`

## 职责

统一评审 + 风险分级 + 文章分 + 定稿判定 + 修改优先级。一致性是评审核心部分。输出 append 到目标评审稿末尾。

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

常见功能类型：破境章 / 卷首衔接章 / 卷尾逼问章 / 听证程序博弈章 / 战斗章 / 暗线暗场章 / 过渡章

原则：锚点评分打"在该功能下完成得如何"，不强求面面俱到。但以下永不豁免：制度链准确度、正典一致性、知识边界、角色不失真、术语不乱换。

功能豁免只影响期望重心，不影响底线：
- 破境章可放松办案热闹度，不放松破境逻辑
- 战斗章可放松制度讲解，不放松主场/短板/克制/视觉化
- 听证章可放松战斗写法，不放松程序绞杀感与对话质量
- 暗线章可放松明面推进，不放松知识状态控制和长线价值

## 正文长度裁决

- `chapter-review` 是正文主文长度的唯一正式计数阶段。
- 计数对象固定为 `versionX-anti.md` 的正文本体，口径与 `metadata.body_word_count` 完全一致：先去掉所有换行，再按 Unicode 字符计数；同时去掉标题行，不含评审报告、分隔线、附录、说明文字。
- `metadata.body_word_count` 必须按 UTF-8 文本的 Unicode 字符数统计，先去掉所有换行；不计标题行，不把字节数当字数；禁止使用 `awk length()`、`wc -c` 等按字节口径统计中文正文。
- 默认目标区间继承本书章节硬规则；若本章最新 `outline_vN.md` 明确写了不同的预估字数或放宽依据，以该大纲为准。
- 只要 `metadata.body_word_count` 不在本章目标区间内，默认记为 `length_out_of_range`，并作为 `hard_blockers` 的首条输出。
- `length_out_of_range` 不参与文章分换算，但会直接阻断过稿；除非本章已有明确放宽依据，否则命中后 `decision` 只能是 `revise`。

## Hard Blockers

任一命中即不可定稿：

1. **length_out_of_range** — `chapter-review` 统一计数后的正文主文不在本章目标区间内；默认作为 `hard_blockers` 首条输出；除非已在章节定位中明确写出放宽依据，否则不得豁免
2. **institution_flow_error** — 三司分工、州册/总册关系、待核/落簿/封卷/焚卷流程写错；"定案=改地"的制度后果写虚
3. **canon_break** — 与 `canon.md`/`outline.md`/`master-case.md` 已坐实内容冲突；卷级推进/势力归属/人物定位写反；硬术语乱换（归真炁/核卷修/总册预审/总簿/总册库/州册/落簿/待核/校痕·还名·驳判·追脉·覆州·定天）；3 次以上关键术语替换可直接升 blocker
4. **power_system_violation** — 修路主场/六境三档/核卷修公式/破境代价/能力边界写错；宁无咎离案离卷正面碾压
5. **breakthrough_logic_violation**（仅破境相关章节激活）— 未满足"埋感知→撬动→改写"三步或"锚点/校正/返流/代价"四条件；破境写成想明白就升级
6. **knowledge_leak** — 角色越级知道信息；推测写成坐实；深层答案抢跑
7. **character_break** — 宁无咎/卫听雪/关键角色明显失真
8. **longline_detachment** — 与总母案脱钩；四条贯穿线完全不在场；情感段脱离卷宗形成"停案谈恋爱"
9. **draft_incomplete** — 占位/断场/待补/重复段/未写完/功能缺失

规则：`hard_blockers > 0` 时 decision 只能是 `revise`；分数仍正常计算。

## Blocker 与评分维度绑定

- 只对语义直接对应的 `hard_blockers` 设置强制维度上限；其他维度如有独立证据，仍可正常下调，但不得仅因 blocker 命中而自动连坐降分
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

## 多维评分

锚点 0-5（步长 0.5），换算：`weighted_score = round(anchor_score / 5 * weight)`

锚点定义：5=几乎不需改 / 4=轻微毛边 / 3=需定向修改 / 2=明显发虚 / 1=大面积失手 / 0=基本失效

### 评分维度

命中上节已绑定的 `hard_blockers` 时，对应评分维度锚点评分不得高于上节规定上限。

1. **制度链与正典一致性** `18` — 三司/州册/总册等是否写准；制度压迫是否成立；与 planning 是否一致
2. **修行体系与能力边界** `13` — 核卷修公式是否守住；五条修路是否写准；升级是否绑死案件；配角修路有无可感知变化；破境是否有充足证据
3. **知识状态与信息揭示控制** `13` — 是否越级；揭示量是否合适；公开/证据/推断/深层是否分清
4. **角色声音与关系逻辑** `14` — 人物是否仍是自己；关系推进是否顺当前张力方向；是否保留"结果派"与"证据派"互校
5. **案感与实质推进** `10` — 是否真在办案/核卷/追证；是否完成有效推进；是否完成 outline 核心任务
6. **章节结构与钩子** `8` — 开场是否抓人；中段是否清晰；章尾钩子是否有效
7. **长线推进与卷宗状态价值** `10` — 是否推进贯穿线；是否推进证据/卷宗/立场线；对总母案有无实质价值
8. **节奏与成长感知** `6` — "主线可深，单章体感必须快"；有无可感知成长；配角高光是否伴随状态推进
9. **语言质感与类型贴合** `8` — 是否保住诡案/制度/压迫感；有无 AI 腔/套话；四类场景写法是否匹配（案场=具体证物推理拆步骤；卷场=规则博弈对话短硬；战场=碰撞声音身体反馈不同修路不同主场；暗场=紧张试探每句带风险）

## 判定规则

默认阈值 86。通过条件须全部满足：

1. hard_blockers = 0
2. article_score >= threshold
3. 制度链与正典一致性 >= 15/18
4. 修行体系与能力边界 >= 10/13
5. 知识状态与信息揭示控制 >= 10/13
6. 角色声音与关系逻辑 >= 11/14
7. 案感与实质推进 >= 7/10

章节结构/长线推进/节奏允许因功能定位一档浮动，但须明确解释。卷首/卷尾/破境/公开听证章从严。

结果标签：`pass`（可定稿）/ `revise`（按建议继续改）

风险分级：
- `hard_blockers` — 阻断定稿
- `major_risks` — 明显拉低质量（例：`supporting_path_static` 配角修路只作静态展示）
- `minor_risks` — 可后修毛边

### 校准约束

- v1 粗稿通常不应轻易 82+；v2 修订稿通常不应轻易 88+；90+ 只留给几乎可定稿的章节
- 两个以上 major_risks 时不建议 90+
- 上一版核心 top_actions 未修时分数不虚高
- 不让语言分掩盖制度链/术语/知识边界/破境逻辑硬伤

## 输出格式

append 到目标评审稿末尾：

```markdown
---

## 章节评审报告

（评审内容）
```

先输出短版人读结论，再输出固定键名 JSON。

### 人读版压缩规则

- 只保留影响"是否过稿/下一步怎么改"的信息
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

```json
{
  "schema_version": 4,
  "skill": "chapter-review",
  "metadata": {
    "chapter_id": "ch005",
    "volume": "第一卷·河妖卷",
    "volume_index": 1,
    "draft_version": "v2",
    "body_word_count": 4268,
    "outline_function": "宁无咎第一次在案场使用校痕能力，拆出假案破口",
    "scene_types_detected": ["案场", "暗场"],
    "chapter_function": "案场推进章",
    "breakthrough_chapter": false,
    "volume_boundary": false
  },
  "threshold": 86,
  "article_score": 88,
  "decision": "pass",
  "previous_review_delta": {
    "fixed": [],
    "unresolved": [],
    "new": []
  },
  "hard_blockers_total": 0,
  "major_risks_total": 0,
  "minor_risks_total": 0,
  "hard_blockers": [],
  "major_risks": [],
  "minor_risks": [],
  "dimension_scores": {
    "institution_and_canon_consistency": { "weight": 18, "anchor_score": 4.5, "weighted_score": 16 },
    "power_system_and_boundary": { "weight": 13, "anchor_score": 4, "weighted_score": 10 },
    "knowledge_state_and_reveal_control": { "weight": 13, "anchor_score": 4.5, "weighted_score": 12 },
    "character_voice_and_relationship_logic": { "weight": 14, "anchor_score": 4, "weighted_score": 11 },
    "casefeel_and_substantive_progress": { "weight": 10, "anchor_score": 4.5, "weighted_score": 9 },
    "chapter_structure_and_hook": { "weight": 8, "anchor_score": 4.5, "weighted_score": 7 },
    "longline_and_dossier_progress": { "weight": 10, "anchor_score": 4.5, "weighted_score": 9 },
    "pacing_and_growth_signal": { "weight": 6, "anchor_score": 5, "weighted_score": 6 },
    "language_and_genre_fit": { "weight": 8, "anchor_score": 5, "weighted_score": 8 }
  },
  "top_actions": [
    "动作1",
    "动作2",
    "动作3"
  ]
}
```

### Stable JSON Schema

字段由 `chapter-review` 生产；下游只读取，不重定义。

公共字段（均为必填）：

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `schema_version` | int | JSON 结构版本号；字段变化时递增 |
| `skill` | string | 固定 `chapter-review` |
| `metadata.chapter_id` | string | 如 `ch005`；优先从路径提取 |
| `metadata.volume` | string | 如 `第一卷·河妖卷`；从大纲锚定 |
| `metadata.volume_index` | int | 卷序号 |
| `metadata.draft_version` | string | 如 `v2`；从文件名提取 |
| `metadata.body_word_count` | int | 正文本体 Unicode 字符数；不含正文内部换行，不含标题行/附录/分隔线/说明文字 |
| `metadata.outline_function` | string | 大纲预定功能 |
| `metadata.scene_types_detected` | string[] | 中文标签数组 |
| `metadata.chapter_function` | string | 功能短标签 |
| `metadata.volume_boundary` | bool | 是否卷边界 |
| `threshold` | int | 通过阈值 |
| `article_score` | int | 总分 |
| `decision` | string | `pass`/`revise` |
| `previous_review_delta` | object | `fixed`/`unresolved`/`new` 数组；无上一版输出空数组 |
| `hard_blockers_total` | int | 真实总数（数组可截短，total 不可少） |
| `major_risks_total` | int | 同上 |
| `minor_risks_total` | int | 同上 |
| `hard_blockers` | array | 问题列表；可只保留前 2 条 |
| `major_risks` | array | 可只保留前 3 条 |
| `minor_risks` | array | 可只保留前 3 条 |
| `dimension_scores` | object | 键名稳定、结构稳定 |
| `top_actions` | string[] | 最多 3 条 |

本书特有：`metadata.breakthrough_chapter`（bool，可选）— 破境或摸境章节标记

要求：
- v4 起 `*_total` 记录真实总数，数组允许截短；`*_total >= 数组长度`
- `body_word_count` 口径固定；人读版同步显示；去掉所有换行后按 Unicode 字符计数；字数不参与文章分换算，但会决定是否命中 `length_out_of_range` 过稿 blocker
- 若使用脚本统计 `body_word_count`，默认使用 `python3` 按 UTF-8 读取后计数字符；不要使用 `awk length()`、`wc -c` 或其他字节口径命令
- 若当前 `draft_version` 不是首轮且同章上一轮评审存在，`previous_review_delta` 必须基于上一轮真实评审填写；人读版 `上一版变化` 不得写 `无上一版可对照`
- 证据落到具体句子/段落，不写空泛判断
- 人读版与 JSON 核心结论（`article_score`/`decision`/`threshold`）必须一致
- 键名保持英文稳定

## 评分原则

- 不让语言分掩盖制度链硬伤
- 不让修行爽点掩盖证链空心
- 不让情感戏分掩盖角色越线
- 不让单章热闹掩盖总母案掉线
- 不让"会写气氛"替代"真写到案、卷、名、判、脉"
- 不让破境高光掩盖体系虚化
