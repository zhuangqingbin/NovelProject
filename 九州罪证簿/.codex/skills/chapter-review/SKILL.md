---
name: chapter-review
description: >
  评审《九州罪证簿》章节正文，输出风险、评分、定稿结论与修改优先级。
---

# 章节统一评审

> 读取 `versionX-anti.md`，输出 `versionX-review.md`（评审报告 + JSON）。不改写 raw、anti、定稿或 summaries。

## 本阶段读取硬纪律（最高优先级，违反即 failed）

> 本阶段的**第一条 shell 调用**必须是门禁：
>
> ```bash
> read CANON_CORE CANON_EXT VOL_CTX CH_CTX < <(bash .codex/skills/_shared/snapshot_gate.sh <chapter_id> v<N>)
> ```
>
> 门禁成功 → `$CANON` / `$VOL_CTX` / `$CH_CTX` 三变量为一致性判定的 ground truth。
> 门禁失败 → 本阶段 failed，result JSON 的 `reason` 填 `gate_fail:<stderr 中 reason>`；**不得**以"校验一致性"为由回源 `planning/**` 或 `summaries/**`，也不得手工修补任一 snapshot 绕过 hash 漂移。

### 允许读取的路径

- `$CANON_CORE`（Layer 1a）：整读，canon_break 判定基准 A（硬事实/贯穿线/稳定事实）
- `$CANON_EXT`（Layer 1b）：**按需局部读**；canon_break 涉及 concept/systems README 字段时 `rg` 锚点 + `sed -n` 局部；禁整读
- `$VOL_CTX`（Layer 2）：整读或锚点局部读，canon_break 判定基准 B
- `$CH_CTX`（Layer 3）：整读，canon_break 判定基准 C
- `manuscript/chapters/<chapter_id>/outlines/outline_vN.md`（本章大纲）
- 评审对象 `manuscript/chapters/<chapter_id>/proses/versionX-anti.md`
- 同章上一轮 `proses/versionX-review.md`（version2+ 回读）
- 上一章定稿末尾 500-800 字（仅核衔接；不读前章全文；不做全文 `rg`/`sed`/`cat`）

### 绝对禁止读取的路径

- 任何 `planning/**` 直读：一致性校验只对照门禁返回的三层 snapshot 内抄录内容，不回源原文件
- 任何 `summaries/**` 直读：事实源由 `$CANON` / `$VOL_CTX` 覆盖
- `manuscript/snapshots/` 下的**非门禁返回**的文件
- `context/`（作者私有）
- 其他章节的 review / 评分 JSON / 定稿正文（包括"风格对标"式读取）
- 未来章节的任何产物

## 输入

- snapshot：`outlines/outline_vN-context.md`（planning/summaries 语境唯一来源；结构见 `chapter-outline/read-protocol.md` §四）
- 评审对象：`proses/versionX-anti.md`
- 章节级功能定位：本章批准版 `outlines/outline_vN.md`
- 上一章定稿末尾 500-800 字（仅核衔接；不读前章全文；不做全文 `rg`/`sed`/`cat`）
- （version2+）同章上一轮 `versionX-review.md`（生成 `上一版变化` 与 `previous_review_delta`，不得写成"无上一版可对照"）
- 通则与执行硬数字见 `_shared/guardrails.md`；红线在 `CLAUDE.md` §一~§七——**session 已自动载入，禁 `cat`/`sed`/`head` 重读**（违反即 failed，reason 填 `redundant_read_claude_md`）

**不读**：`planning/*`、`summaries/*`、其他章节 review/附录/评分 JSON。snapshot 覆盖不足时记入 `major_risks`/`minor_risks` 的"snapshot 覆盖不足"字段，不回源，不升级为 hard_blocker（降级为 risk 让用户决定是否重拉 snapshot）。snapshot 缺失视为 outline 阶段未完成，报错要求重跑 outline；本阶段不回源 planning/summaries。

**辅助层规则**：
- `[待补]` 不直接算 `canon_break`；仅 snapshot 内抄录的硬事实与正文正面冲突才升级
- snapshot 内抄录的 rolling-summary 近章详细 / continuity-dashboard 热区 / stable-facts-dashboard 正文为唯一可用版本；不读这三份原文件
- 上一章衔接不得借读其他章节评审稿
- snapshot 内抄录 planning 内容是唯一事实性基准；正面冲突一律 `hard_blocker`

## 输出规则

1. 从路径提取 `chapter_id`、`draft_version`、卷/章号；识别正文本体
2. 读取 snapshot；snapshot 缺失即报错；同章连续轮次复用已读上下文
3. 读取 anti + outline_vN + 上一章尾段
4. 若 `versionX-review.md` 已存在，整份覆盖
5. 若当前是 `version2+`：读取同章上一轮 `versionX-review.md`，填充 `上一版变化` 与 `previous_review_delta`
6. 锚定章节位置（卷、chapter_id、draft_version、outline 预定功能、上一章末态、场景类型、是否卷首/卷尾/破境章）
7. 识别功能类型与场景类型
8. 找 hard_blockers
9. 整理 major_risks 和 minor_risks
10. 多维评分
11. 给出 decision
12. 报告 + JSON 在内存中整理完整后一次写入 `versionX-review.md`；不先写半份再补丁
13. 写入成功且 `decision` 确定后立刻结束 invocation；不得再对当前版或旧版做 `tail`/`sed`/`cat`/回读/历史 JSON 回放
14. 结论为 `revise` 时修改落到 `versionX+1`

## 评分体系

### 章节定位与功能豁免

常见功能类型：破境章 / 卷首衔接章 / 卷尾逼问章 / 听证程序博弈章 / 战斗章 / 暗线暗场章 / 过渡章

原则：锚点评分打"在该功能下完成得如何"，不强求面面俱到。以下永不豁免：制度链准确度、正典一致性、知识边界、角色不失真、术语不乱换。

功能豁免只影响期望重心，不影响底线：
- 破境章可放松办案热闹度，不放松破境逻辑
- 战斗章可放松制度讲解，不放松主场/短板/克制/视觉化
- 听证章可放松战斗写法，不放松程序绞杀感与对话质量
- 暗线章可放松明面推进，不放松知识状态控制和长线价值

### 正文长度裁决

- `chapter-review` 是正文主文长度的唯一正式计数阶段
- 计数对象：`versionX-anti.md` 正文本体，口径与 `metadata.body_word_count` 一致：去所有换行 + 去标题行，按 Unicode 字符计数；不含评审报告/分隔线/附录/说明文字
- `body_word_count` 按 UTF-8 文本 Unicode 字符数统计；禁止 `awk length()`、`wc -c` 等字节口径
- 目标区间继承本书章节硬规则（见 `_shared/guardrails.md`）；本章最新 `outline_vN.md` 明确写了不同预估字数或放宽依据时以大纲为准
- 不在区间时记 `length_out_of_range` 作为 `hard_blockers` 首条；不参与文章分换算，但直接阻断过稿；无明确放宽依据时 `decision` 只能是 `revise`

### Hard Blockers（9 条，任一命中即不可定稿）

1. **length_out_of_range** — 正文主文不在本章目标区间；默认首条；无放宽依据不得豁免
2. **institution_flow_error** — 三司分工、州册/总册关系、待核/落簿/封卷/焚卷流程写错；"定案=改地"后果写虚
3. **canon_break** — 与 snapshot 内抄录的 `canon.md`/`outline.md`/`outline_volumes/`/`master-case/` 正面冲突；卷级推进/势力归属/人物定位写反；硬术语乱换（归真炁/核卷修/总册预审/总簿/总册库/州册/落簿/待核/校痕·还名·驳判·追脉·覆州·定天）；3 次以上关键术语替换可直接升 blocker。判断基于 snapshot 内容而非原始 planning；snapshot 未覆盖字段不得凭记忆判定
4. **power_system_violation** — 修路主场/六境三档/核卷修公式/破境代价/能力边界写错；宁无咎离案离卷正面碾压
5. **breakthrough_logic_violation**（仅破境相关章节激活）— 未满足"埋感知→撬动→改写"三步或"锚点/校正/返流/代价"四条件；破境写成想明白就升级
6. **knowledge_leak** — 角色越级知道信息；推测写成坐实；深层答案抢跑
7. **character_break** — 宁无咎/卫听雪/关键角色明显失真
8. **longline_detachment** — 与总母案脱钩；四条贯穿线完全不在场；情感段脱离卷宗形成"停案谈恋爱"
9. **draft_incomplete** — 占位/断场/待补/重复段/未写完/功能缺失

规则：`hard_blockers > 0` 时 decision 只能是 `revise`；分数仍正常计算。

### Blocker 与评分维度绑定

只对语义直接对应的 blocker 设维度上限；其他维度有独立证据仍可正常下调，但不得仅因 blocker 命中自动连坐降分。`length_out_of_range` 仅作门禁，不强绑维度。

| Blocker | 绑定维度 | 锚点上限 |
|---|---|---|
| `institution_flow_error` / `canon_break` | 制度链与正典一致性 | 2.5/5 |
| `power_system_violation` / `breakthrough_logic_violation` | 修行体系与能力边界 | 2.5/5 |
| `knowledge_leak` | 知识状态与信息揭示控制 | 2.5/5 |
| `character_break` | 角色声音与关系逻辑 | 2.5/5 |

### 多维评分

锚点 0-5（步长 0.5），`weighted_score = round(anchor_score / 5 * weight)`。
锚点定义：5=几乎不需改 / 4=轻微毛边 / 3=需定向修改 / 2=明显发虚 / 1=大面积失手 / 0=基本失效

9 个维度（权重合计 100）：

| 维度键名 | 中文名称 | 权重 | 说明 |
| --- | --- | --- | --- |
| `institution_and_canon_consistency` | 制度链与正典一致性 | 18 | 三司/州册/总册是否写准；制度压迫成立；与 planning 一致 |
| `power_system_and_boundary` | 修行体系与能力边界 | 13 | 核卷修公式；五条修路；升级绑死案件；配角修路可感知变化；破境证据 |
| `knowledge_state_and_reveal_control` | 知识状态与信息揭示控制 | 13 | 是否越级；揭示量；公开/证据/推断/深层分清 |
| `character_voice_and_relationship_logic` | 角色声音与关系逻辑 | 14 | 人物不失真；关系顺张力；"结果派"与"证据派"互校 |
| `casefeel_and_substantive_progress` | 案感与实质推进 | 10 | 真在办案/核卷/追证；完成 outline 核心任务 |
| `chapter_structure_and_hook` | 章节结构与钩子 | 8 | 开场抓人；中段清晰；章尾钩子有效 |
| `longline_and_dossier_progress` | 长线推进与卷宗状态价值 | 10 | 推进贯穿线；推进证据/卷宗/立场线；对总母案有实质价值 |
| `pacing_and_growth_signal` | 节奏与成长感知 | 6 | 单章体感快；可感知成长；配角高光伴随状态推进 |
| `language_and_genre_fit` | 语言质感与类型贴合 | 8 | 诡案/制度/压迫感；无 AI 腔；四类场景写法匹配 |

本书专属 metadata：`metadata.breakthrough_chapter`（bool，可选）— 破境或摸境章节标记

### 判定规则

默认阈值 **86**。通过须全部满足：

1. hard_blockers = 0
2. article_score ≥ 86
3. 制度链与正典一致性 ≥ 15/18
4. 修行体系与能力边界 ≥ 10/13
5. 知识状态与信息揭示控制 ≥ 10/13
6. 角色声音与关系逻辑 ≥ 11/14
7. 案感与实质推进 ≥ 7/10

章节结构/长线推进/节奏允许因功能定位一档浮动，须明确解释。卷首/卷尾/破境/公开听证章从严。

结果：`pass` / `revise`
风险分级：`hard_blockers`（阻断）/ `major_risks`（明显拉低）/ `minor_risks`（可后修毛边）

### 校准约束

- v1 粗稿通常不应轻易 82+；v2 修订稿通常不应轻易 88+；90+ 只留给几乎可定稿章节
- 两个以上 major_risks 时不建议 90+
- 上一版 top_actions 未修时分数不虚高
- 不让语言分掩盖制度链/术语/知识边界/破境逻辑硬伤

### 评分原则

- 不让语言分掩盖制度链硬伤
- 不让修行爽点掩盖证链空心
- 不让情感戏分掩盖角色越线
- 不让单章热闹掩盖总母案掉线
- 不让"会写气氛"替代"真写到案、卷、名、判、脉"
- 不让破境高光掩盖体系虚化

## 输出格式

`versionX-review.md` 结构：先人读结论（5 区块按固定顺序），再 Machine Readable JSON。

固定区块顺序：`章节定位` → `上一版变化` → `一致性与风险` → `评分与过稿判定` → `优先修改建议` → `Machine Readable`

**压缩规则**：
- 只保留影响"是否过稿/下一步怎么改"的信息
- `章节定位` 4-7 行；`上一版变化` 3 行内（无上一版写 `无上一版可对照`；version2+ 必须对照上轮评审正文填写）
- `Hard Blockers` 最多 2 条、`Major Risks` / `Minor Risks` 各最多 3 条
- 风险条目写法：`code | evidence | impact | fix`
- `优先修改建议` 最多 3 条，必须与 JSON `top_actions` 一致
- 分项得分表保留；被截短时 JSON 的 `hard_blockers_total` / `major_risks_total` / `minor_risks_total` 必须为真实总数

**各区块必含字段**：
- 章节定位：卷 / chapter_id / draft_version / outline 预定功能 / 上一章末态 / 场景类型 / 是否卷首·卷尾·破境章
- 一致性与风险：固定拆 `Hard Blockers` / `Major Risks` / `Minor Risks`
- 评分与过稿判定：正文字数、文章分、定稿判定、阈值、各级风险总数、分项得分表；字数超区间必须显示 `length_out_of_range`

**Machine Readable JSON** 外层固定：

```json
{ "schema_version": 4, "skill": "chapter-review", ... }
```

字段定义、口径、示例见 `_shared/review-schema.md`，不在此重复。
