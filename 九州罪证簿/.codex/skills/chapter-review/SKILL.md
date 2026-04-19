---
name: chapter-review
description: >
  评审《九州罪证簿》章节正文，输出风险、评分、定稿结论与修改优先级。
---

# 章节统一评审

- 输入：门禁 4 元组（`$CANON_CORE` / `$CANON_EXT` / `$VOL_CTX` / `$CH_CTX`，均为路径变量，是否读内容取决于实际 `cat`/`sed`/`rg`）+ 本章 `proses/version<N>-anti.md` + `outlines/outline_v1.md`（含末尾「前章尾段衔接」，前章衔接唯一来源）；revise v2+ 再加同章 `version<prev>-review.md`
- 输出：`proses/version<N>-review.md`（评审报告 + 单块 stable JSON）
- 不改：raw / anti / 定稿 / summaries

## 硬纪律

1. **第一条 shell 必须是门禁**：`read CANON_CORE CANON_EXT VOL_CTX CH_CTX < <(bash .codex/skills/_shared/snapshot_gate.sh <chapter_id> v<N>)`。`no_gate[未走门禁]`
2. 门禁非 0 退出 → failed，reason `gate_fail:<子码>:<detail>`（子码见 `_shared/snapshot_gate.sh`）。不得以"校验一致性"为由回源 `planning/**` / `summaries/**`；不得手工修补 snapshot 绕 hash 漂移。`gate_fail[门禁失败]`
3. 禁读 `planning/**` / `summaries/**` 原文件；一致性校验只对门禁返回的三层 snapshot 内抄录内容。`other_ch_read[读他章]`
4. 禁读其他章节 `review` / 评分 JSON / 定稿正文（含"风格对标"式读取）。`other_ch_read`
5. **禁读前章任何内容**：前章尾段已由 outline 阶段抄到 `outline_v<N>.md` 「前章尾段衔接」段；review 不直接读 `manuscript/chapters/ch0(N-1).md`、不 `tail -c`、不 rg。`other_ch_read[读他章]`
6. `CLAUDE.md` session 启动已自动载入，禁 `cat`/`sed`/`head` 重读。`claude_reread[重读CLAUDE]`
7. `decision=revise` 时必填 `revise_mode`（`local` / `restructure`），按 §判 revise_mode 判；`decision=pass` 时 `revise_mode=null`；疑似一律判 `restructure`。`mode_mismatch[模式不匹配]`
8. 报告 + JSON 在内存中整理完整后**一次写入** `version<N>-review.md`；写入成功且 decision 确定后立刻结束 invocation，不再 `tail`/`sed`/`cat` 回读。`review_repatch[review回补]`

## 读取边界

**允许**

- `$CANON_CORE` — 整读（canon_break 判定基准 A）
- `$CANON_EXT` — 按需局部读；canon_break 涉及 concept / systems README 字段时 `rg` 锚点 + `sed -n` 局部；禁整读
- `$VOL_CTX` — 整读或锚点局部读（canon_break 判定基准 B）
- `$CH_CTX` — 整读（canon_break 判定基准 C）
- `manuscript/chapters/<chapter_id>/outlines/outline_v1.md`（本章大纲，含「前章尾段衔接」+「本章术语速查」）
- `manuscript/chapters/<chapter_id>/proses/version<N>-anti.md`（评审对象）
- 同章上一轮 `proses/version<prev>-review.md`（revise v2+ 回读，生成 `previous_review_delta`）

**禁读**

- `planning/**` / `summaries/**` 原文件
- `manuscript/snapshots/` 下非门禁返回文件
- `context/`
- 前章 `manuscript/chapters/ch0(N-1).md` 定稿（含 `tail -c` / `head` / `rg`）；前章尾段见 outline 「前章尾段衔接」段
- 其他章节的 `review` / proses / 定稿
- 未来章节任何产物

**辅助层规则**

- `[待补]` 不直接算 `canon_break`；仅 snapshot 内抄录的硬事实与正文正面冲突才升级
- snapshot 内抄录的 rolling-summary 近章详细 / continuity-dashboard 热区 / stable-facts-dashboard 正文为唯一可用版本；**不**读这三份原文件
- snapshot 覆盖不足 → 记入 `major_risks`/`minor_risks` 的"snapshot 覆盖不足"字段，不回源，不升 hard_blocker；交用户决定是否重拉 snapshot
- snapshot 缺失 → 视为 outline 未完成，报错要求重跑 outline

## 执行流程

1. 门禁调用（硬纪律 #1-2）
2. 从路径提取 `chapter_id` / `draft_version` / 卷章号
3. 读 anti + outline_v1（含末尾「前章尾段衔接」+「本章术语速查」，前章衔接唯一来源）；revise v2+ 读 `version<prev>-review.md` 填 `previous_review_delta`；禁直接读前章 `chXXX.md`
4. 锚定章节位置（卷 / chapter_id / draft_version / outline 预定功能 / 上一章末态 / 场景类型 / 是否卷首·卷尾·破境章）
5. 识别功能类型与场景类型（见 §章节定位与功能豁免）
6. 找 hard_blockers（见 §Hard Blockers）
7. 整理 major_risks / minor_risks
8. 多维评分（见 §多维评分）
9. 定 `decision`；`decision=revise` → 按 §判 revise_mode 定 `revise_mode`；`decision=pass` → `revise_mode=null`
10. 报告 + JSON 在内存中整理完整后**一次写入** `version<N>-review.md`
11. 若 `version<N>-review.md` 已存在 → 整份覆盖
12. 写入成功且 decision 确定 → 立刻结束 invocation
13. 结论为 revise → 修改落到 `version<N+1>`

## 评分体系

### 章节定位与功能豁免

常见功能类型：破境章 / 卷首衔接章 / 卷尾逼问章 / 听证程序博弈章 / 战斗章 / 暗线暗场章 / 过渡章

**原则**：锚点评分打"在该功能下完成得如何"，不强求面面俱到。以下**永不豁免**：制度链准确度、正典一致性、知识边界、角色不失真、术语不乱换。

**豁免范围**：

- 破境章：放松办案热闹度；不放松破境逻辑
- 战斗章：放松制度讲解；不放松主场 / 短板 / 克制 / 视觉化
- 听证章：放松战斗写法；不放松程序绞杀感与对话质量
- 暗线章：放松明面推进；不放松知识状态控制与长线价值

### 正文长度裁决

- `chapter-review` 是正文主文长度的**唯一正式计数阶段**
- 计数对象：`version<N>-anti.md` 正文本体；口径与 `metadata.body_word_count` 一致：跳 YAML frontmatter 块 + 跳标题行 + 去所有空白，按 Unicode 字符计数；不含评审报告 / 分隔线 / 附录 / 说明文字
- 计数工具：**唯一方式**调用共享脚本 `bash .codex/skills/_shared/body_chars.sh <anti-file>`；**禁** `awk length()` / `wc -c` / `wc -m` 等任何替代公式（`wc -m` 会把 frontmatter 也算进来）
- 目标区间继承 `_shared/guardrails.md` 的硬规则；本章 `outline_v1.md` 明写不同预估字数或放宽依据时以大纲为准
- 不在区间 → 记 `length_out_of_range` 作为 hard_blockers 首条；不参与文章分换算但直接阻断过稿；无放宽依据时 decision 只能是 `revise`

### Hard Blockers（9 条，任一命中即不可定稿）

1. **length_out_of_range** — 正文主文不在本章目标区间；默认首条；无放宽依据不得豁免
2. **institution_flow_error** — 三司分工 / 州册与总册关系 / 待核·落簿·封卷·焚卷流程写错；"定案=改地"后果写虚
3. **canon_break** — 与 snapshot 内抄录的 `canon.md` / `outline.md` / `outline_volumes/` / `master-case/` 正面冲突；卷级推进 / 势力归属 / 人物定位写反；硬术语乱换（归真炁 / 核卷修 / 总册预审 / 总簿 / 总册库 / 州册 / 落簿 / 待核 / 校痕·还名·驳判·追脉·覆州·定天）；3 次以上关键术语替换可直接升 blocker。**判断基于 snapshot 内容而非原始 planning**；snapshot 未覆盖字段不得凭记忆判定
4. **power_system_violation** — 修路主场 / 六境三档 / 核卷修公式 / 破境代价 / 能力边界写错；宁无咎离案离卷正面碾压
5. **breakthrough_logic_violation**（仅破境章激活）— 未满足"埋感知→撬动→改写"三步或"锚点 / 校正 / 返流 / 代价"四条件；破境写成想明白就升级
6. **knowledge_leak** — 角色越级知道信息；推测写成坐实；深层答案抢跑
7. **character_break** — 宁无咎 / 卫听雪 / 关键角色明显失真
8. **longline_detachment** — 与总母案脱钩；四条贯穿线完全不在场；情感段脱离卷宗形成"停案谈恋爱"
9. **draft_incomplete** — 占位 / 断场 / 待补 / 重复段 / 未写完 / 功能缺失

规则：`hard_blockers > 0` 时 decision 只能是 `revise`；分数仍正常计算。

### Blocker × 维度绑定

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

| 维度键名 | 中文 | 权重 | 说明 |
|---|---|---|---|
| `institution_and_canon_consistency` | 制度链与正典一致性 | 18 | 三司 / 州册 / 总册写准；制度压迫成立；与 planning 一致 |
| `power_system_and_boundary` | 修行体系与能力边界 | 13 | 核卷修公式；五条修路；升级绑死案件；配角修路可感知变化；破境证据 |
| `knowledge_state_and_reveal_control` | 知识状态与信息揭示控制 | 13 | 是否越级；揭示量；公开 / 证据 / 推断 / 深层分清 |
| `character_voice_and_relationship_logic` | 角色声音与关系逻辑 | 14 | 人物不失真；关系顺张力；"结果派"与"证据派"互校 |
| `casefeel_and_substantive_progress` | 案感与实质推进 | 10 | 真在办案 / 核卷 / 追证；完成 outline 核心任务 |
| `chapter_structure_and_hook` | 章节结构与钩子 | 8 | 开场抓人；中段清晰；章尾钩子有效 |
| `longline_and_dossier_progress` | 长线推进与卷宗状态价值 | 10 | 推进贯穿线；推进证据 / 卷宗 / 立场线；对总母案有实质价值 |
| `pacing_and_growth_signal` | 节奏与成长感知 | 6 | 单章体感快；可感知成长；配角高光伴随状态推进 |
| `language_and_genre_fit` | 语言质感与类型贴合 | 8 | 诡案 / 制度 / 压迫感；无 AI 腔；四类场景写法匹配 |

本书专属 metadata：`metadata.breakthrough_chapter`（bool，可选）— 破境或摸境章节标记

### 判定规则

默认阈值 **86**。通过须全部满足：

1. `hard_blockers = 0`
2. `article_score ≥ 86`
3. 制度链与正典一致性 ≥ 15/18
4. 修行体系与能力边界 ≥ 10/13
5. 知识状态与信息揭示控制 ≥ 10/13
6. 角色声音与关系逻辑 ≥ 11/14
7. 案感与实质推进 ≥ 7/10

章节结构 / 长线推进 / 节奏允许因功能定位一档浮动，须明确解释。卷首 / 卷尾 / 破境 / 公开听证章从严。

结果：`pass` / `revise`
风险分级：`hard_blockers`（阻断）/ `major_risks`（明显拉低）/ `minor_risks`（可后修毛边）

### 判 revise_mode（decision=revise 时必填）

`revise_mode` 决定下游 draft 的输入策略：

- `local`：下游以本版 anti 为基做局部修；未 flagged 段落逐字保留
- `restructure`：下游不读 anti，依 outline + review 重写
- `null`：仅 `decision=pass` 时使用

**判 `restructure` 当任一条成立**：

- `hard_blockers_total > 0`
- 任一 `major_risk` 涉及以下维度：
  - `chapter_structure_and_hook`
  - `casefeel_and_substantive_progress`
  - `power_system_and_boundary`（破境 / 修路主场结构层）
  - `institution_and_canon_consistency`（制度结构层，不含单点术语错）
- `top_actions` 含跨场景动作：如"拆重排第 N 场"/"合并两场"/"把推理节奏重新安排"/"章尾钩子整体替换"/"本章功能定位不准"
- `length_out_of_range` 命中（超区间局部修无法救）
- `major_risks_total >= 2`

**否则判 `local`**：所有问题都是单点（某句对白、某条事实、某个术语、某处证据链细节、某处节奏停顿）。

**疑似情况一律判 `restructure`**（保守兜底）。

**校准**：

- v1 首轮 revise 倾向 `restructure`（v1 常有结构性问题）
- v2+ 修订稿若只剩单点 minor → 倾向 `local`
- `revise_mode` 与 `top_actions` 必须自洽：top_actions 全是"改某段某句"时不应判 `restructure`

### 校准约束

- v1 粗稿不应轻易 82+；v2 修订稿不应轻易 88+；90+ 只给几乎可定稿章节
- 两个以上 major_risks 时不建议 90+
- 上一版 top_actions 未修时分数不虚高
- 不让语言分掩盖制度链 / 术语 / 知识边界 / 破境逻辑硬伤

### 评分原则

- 不让语言分掩盖制度链硬伤
- 不让修行爽点掩盖证链空心
- 不让情感戏分掩盖角色越线
- 不让单章热闹掩盖总母案掉线
- 不让"会写气氛"替代"真写到案、卷、名、判、脉"
- 不让破境高光掩盖体系虚化

## 输出格式

`version<N>-review.md` 结构：先人读结论（5 区块按固定顺序），再 Machine Readable JSON。

固定区块顺序：`章节定位` → `上一版变化` → `一致性与风险` → `评分与过稿判定` → `优先修改建议` → `Machine Readable`

**压缩规则**：

- 只保留影响"是否过稿 / 下一步怎么改"的信息
- `章节定位` 4-7 行；`上一版变化` 3 行内（无上一版写 `无上一版可对照`；v2+ 必须对照上轮评审填写）
- `Hard Blockers` ≤ 2 条；`Major Risks` / `Minor Risks` 各 ≤ 3 条
- 风险条目格式：`code | evidence | impact | fix`
- `优先修改建议` ≤ 3 条，必须与 JSON `top_actions` 一致
- 分项得分表保留；被截短时 JSON 的 `*_total` 必须为真实总数

**必含字段**：

- 章节定位：卷 / chapter_id / draft_version / outline 预定功能 / 上一章末态 / 场景类型 / 是否卷首·卷尾·破境章
- 一致性与风险：`Hard Blockers` / `Major Risks` / `Minor Risks` 固定三拆
- 评分与过稿判定：正文字数、文章分、定稿判定、阈值、各级风险总数、分项得分表；字数超区间必须显示 `length_out_of_range`

**Machine Readable JSON** 外层固定：

```json
{ "schema_version": 5, "skill": "chapter-review", "decision": "...", "revise_mode": "local | restructure | null", ... }
```

字段定义 / 口径 / 示例见 `_shared/review-schema.md`，不在此重复。

## Reason 代码表

| 短码 | 中文 | 触发 |
|---|---|---|
| `no_gate` | 未走门禁 | 第一条 shell 不是 `snapshot_gate.sh` |
| `gate_fail` | 门禁失败 | 门禁非 0 退出；`:<子码>:<detail>`，子码见 `_shared/snapshot_gate.sh` |
| `other_ch_read` | 读他章 | 读了其他章节 review / proses / 定稿；或前章做了 rg / 整文 sed；或读了 planning/summaries 原文件 |
| `claude_reread` | 重读CLAUDE | 手工 cat / sed / head 读了 `CLAUDE.md` |
| `mode_mismatch` | 模式不匹配 | `decision=pass` 但 `revise_mode ≠ null`；或 decision=revise 但 revise_mode 不在 {local, restructure} |
| `review_repatch` | review回补 | 写入 review.md 后又 `tail` / `sed` / `cat` 回读或二次补写 |
