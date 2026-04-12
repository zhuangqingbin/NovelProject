---
name: chapter-review
description: >
  统一评审《九州罪证簿》章节正文。当用户要求 review、审、检查矛盾、
  查设定冲突、查角色偏移、打分、过稿判断时触发。输出一致性风险、
  分项得分、总分、定稿判定和修改优先级。
---

# 章节统一评审

> 本 skill 只服务《九州罪证簿》。
> 它负责把“一致性审查 + 文章评分 + 过稿判断”合成一份统一报告。

## 输入

默认目标评审初稿应是 `manuscript/chapters/chXXX/proses/versionX-review.md`。

先从目标文件路径中提取：
- `chapter_id`：如 `ch005`
- `draft_version`：如 `version2-review.md -> v2`
- 所属卷与章号：优先从本章大纲推断，其次从 `planning/outline.md` 推断

正文默认读取顺序：
1. 目标评审稿正文本体
2. 本章目录下最新一版大纲：`manuscript/chapters/chXXX/outlines/outline_vN.md`（如存在，优先于总大纲）
3. `CLAUDE.md`
4. `planning/canon.md`
5. 上一章定稿末尾 `500-800` 字（如存在）

如果目标评审稿末尾已经 append 过以下区块：
- `## 章节评审报告`
- `## 一致性审查报告`
- `## 文章评分报告`

处理规则是：
- **正文评分只针对正文本体**
- 旧版评审区块只作为辅助证据读取，不当作正文语言、节奏、结构的一部分
- append 新版报告前，先移除末尾旧版评审区块，避免同一份草稿堆积多份报告

如存在上一轮同章评审稿，补读其上一版评审结论，用于输出 `delta`：
- 已修问题
- 未修问题
- 新增问题

可接受一个可选阈值：
- 未指定时默认 `86`
- 若用户明确给出阈值，以用户阈值为准

## 分层读取策略

不要每次机械吃满全部 planning 文档。按以下层级读取：

### 1. 必读层

- 目标评审稿正文本体
- 本章最新本地大纲（如存在）
- `CLAUDE.md`
- `planning/canon.md`
- 上一章定稿末尾 `500-800` 字（如存在）

### 2. 章节定位层

在正式评分前，必须先锚定本章位置：
- 所在卷
- 章号 / `chapter_id`
- `outline` 预定功能
- 上一章末尾状态
- 本章预期推进的卷宗状态
- 本章预期推进的长线

章级定位来源优先级：
1. 本章目录下最新 `outline_vN.md`
2. `planning/outline.md`
3. `planning/master-case.md`
4. `planning/concept.md`

### 3. 按需读取层

根据正文本章内容决定是否补读：
- 有制度场景：读 `planning/institutions.md`
- 有修行、斗法、破境：读 `planning/power-system.md`
- 有关键角色大段戏：只读 `planning/characters.md` 中对应角色段落
- 需要核对卷级目标与长线：读 `planning/master-case.md`
- 需要核对平台节奏与读者体感：读 `planning/concept.md`
- 需要核对州域、势力、资源结构：读 `planning/world-bible.md`

### 4. 辅助层

- `summaries/rolling-summary.md`（逐章摘要，如存在；默认优先回看最近相关章节，跨卷时按需回查更早条目）
- `summaries/continuity-dashboard.md`（如存在；其中长线区用于长线判断，知识状态区作为 `knowledge_leak` 的事实基准，修行 / 能力区作为 `power_system_violation` 的事实基准）

规则：
- `[待补]` 项不能直接算 `canon_break`
- 只有当正文把 `[待补]` 内容硬写死，且与已锁硬事实冲突时，才升级为风险
- 对 `characters.md` 只补读本章实际活跃角色，避免上下文被无关人物冲散
- `rolling-summary.md` 中的“章末状态”可用于衔接判断；若与上一章正文末尾冲突，以正文末尾为准
- `continuity-dashboard.md` 默认视为已校对的连续性事实基准；评审重点是新章节是否与其矛盾，而不是每次从旧正文全量反推
- `planning/` 是稳定设定层，`summaries/` 是正文运行层；若两者冲突，先判定为设定漂移风险，由人工决定是改正文还是手动更新 `planning/`


## 职责边界

- 这个 skill 负责“统一评审 + 风险分级 + 文章分 + 定稿判定 + 修改优先级”。
- 一致性不再是独立前置流程，而是总评审体系中的核心部分。
- 输出不是单独回复，而是 **append 到目标评审稿文件末尾**。

## 评审顺序

1. 识别正文本体，跳过并准备替换旧评审附录
2. 按分层策略读取项目规则与上下文文档
3. 锚定章节位置，提取本章预定功能与预期推进
4. 识别本章功能类型与场景类型
5. 先找 `hard_blockers`
6. 再按风险级别整理 `major_risks` 和 `minor_risks`
7. 再做多维评分
8. 给出 `decision`
9. 输出统一报告与稳定 JSON

## 章节定位与功能豁免

每次评审都必须先声明：
- 所在卷
- `chapter_id`
- `draft_version`
- `outline` 预定功能
- 上一章末尾状态
- 本章识别出的场景类型

常见功能类型示例：
- 破境章
- 卷首衔接章
- 卷尾逼问章
- 听证 / 程序博弈章
- 战斗章
- 暗线 / 暗场章
- 过渡章

评审原则：
- 锚点评分打的是“在该功能定位下完成得如何”
- 不是强求每章面面俱到
- 但以下项目永不豁免：制度链准确度、正典一致性、知识边界、角色不失真、术语不乱换

功能豁免只影响“期望重心”，不影响底线：
- 破境章可放松“显性办案热闹度”，但不能放松破境逻辑
- 战斗章可放松长篇制度讲解，但不能放松主场、短板、克制与视觉化
- 听证 / 程序博弈章可放松战斗写法，但不能放松程序绞杀感与对话质量
- 暗线章可放松明面案件推进，但不能放松知识状态控制、紧张感和长线价值

## Hard Blockers

以下问题任一命中，都不得判定为可定稿：

1. **institution_flow_error**
   - 三司分工、州册 / 总册预审 / 总册库关系、待核 / 落簿 / 封卷 / 焚卷流程写错
   - 把“定案 = 改地”的制度后果写虚，或把制度压迫写成空话

2. **canon_break**
   - 与 `canon.md`、`outline.md`、`master-case.md` 已坐实内容正面冲突
   - 把已定死的卷级推进、势力归属、人物定位写反
   - 本书术语乱换，尤其以下硬术语不得随意替换：
     - `归真炁`
     - `核卷修`
     - `总册预审`
     - `总簿`
     - `总册库`
     - `州册`
     - `落簿`
     - `待核`
     - `校痕 / 还名 / 驳判 / 追脉 / 覆州 / 定天`
   - 若正文出现 `3` 次及以上关键术语替换，或关键节点把术语替换成错误说法，可直接升为 blocker

3. **power_system_violation**
   - 五条修路主场、六境三档、核卷修升级公式、破境代价或能力边界写错
   - 把宁无咎写成离案离卷也能正面碾压，或把“校正现实”写成普通刷数值升级

4. **breakthrough_logic_violation**
   - 仅在本章包含破境、破境前后关键节点或明确“摸到下一境”场景时激活
   - 未满足“前段埋感知 → 中段有撬动 → 后段完成改写”
   - 未同时满足“原始锚点 / 真正校正 / 足够返流 / 明确代价”四条件
   - 把破境写成想明白了就升级、热血一冲就升级、或只靠战斗数值飙升

5. **knowledge_leak**
   - 角色知道了当前不该知道的信息
   - 把推测写成坐实，把高层真相提前说穿
   - 把总册预审、父案、旧契、归属链的更深层答案抢跑

6. **character_break**
   - 宁无咎、卫听雪或关键角色明显失真，已经破坏人物根基
   - 例如把宁无咎写成全能嘴炮型神探，把卫听雪写成纯顺从的护卫

7. **longline_detachment**
   - 章节被写成和总母案脱钩的普通单元案
   - 四条贯穿线完全不在场，或者本章推进与整卷目标正面背离
   - 情感段落完全脱离卷宗、身份、改判、取舍，形成“停案谈恋爱”式脱案

8. **draft_incomplete**
   - 存在明显占位、断场、待补、重复段、未写完、章节功能缺失

规则：
- `hard_blockers > 0` 时，`decision` 只能是 `revise`
- 即便命中 `hard_blockers`，`article_score` 仍正常计算，不封顶

## 多维评分

每个维度先打 **锚点评分 `0-5`**，允许 `0.5` 步长，再换算成加权分。

换算公式：

`weighted_score = round(anchor_score / 5 * weight)`

### 锚点定义

- `5`：完整成立，几乎不需要改
- `4`：基本成立，只有轻微毛边
- `3`：可用，但需要定向修改
- `2`：明显发虚，已经影响章节
- `1`：大面积失手
- `0`：该维度基本失效或反向出错

### 评分维度与权重

1. **制度链与正典一致性** `18`
   - 三司、州册、总册预审、总册库、待核、落簿、焚卷等是否写准
   - 是否真正写出“卷宗决定生死与归属”的制度压迫
   - 是否和 `canon.md` / `institutions.md` / `master-case.md` 对得上

2. **修行体系与能力边界** `13`
   - 是否守住“发现错判 → 校正现实 → 归真返流 → 残卷炼化 → 境界提升”
   - 五条修路的主场、绝活、短板、克制关系是否写准
   - 是否把升级和案件推进绑死，而不是飘成一般玄幻爽点
   - 若本章含破境，是否为后续 `breakthrough_logic_violation` 提供充足正面证据

3. **知识状态与信息揭示控制** `13`
   - 谁知道什么，是否越级
   - 本章揭示量是否合适，是否守住“总有下一层”
   - 是否把公开层、证据层、推断层、深层真相分清

4. **角色声音与关系逻辑** `14`
   - 宁无咎、卫听雪及本章关键人物是否仍是他们自己
   - 关系推进是否顺着当前立场、亏欠与张力方向走
   - 是否保留“结果派”和“证据派”的互相校正感

5. **案感与实质推进** `10`
   - 本章是否真在办案、核卷、追证，而不是空转说明
   - 是否完成至少一轮有效推进、翻面或对抗
   - 是否完成了 `outline` 预定功能中的核心任务

6. **章节结构与钩子** `8`
   - 开场是否抓人
   - 章节中段是否清晰，不乱、不塌、不反复绕圈
   - 章尾钩子是否有效，是否把“下一步必须追”立住

7. **长线推进与卷宗状态价值** `10`
   - 是否推进四条贯穿线中的至少一条，最好两条
   - 是否推进证据线、卷宗状态线、人物立场线
   - 是否让本章对总母案和当前卷目标有实质价值

8. **节奏与成长感知** `6`
   - 是否符合“主线可以深，单章体感必须快”
   - 是否提供可感知成长、小释放、或明确压制后的反弹准备
   - 是否避免长时间只压不放、只说不动

9. **语言质感与类型贴合** `8`
   - 是否保住诡案感、制度感、压迫感、人被写死的寒意
   - 是否有明显 AI 腔、玄幻套话、空泛抒情、现代口感失真
   - 是否符合《九州罪证簿》而不是普通探案文或普通升级文
   - 场景写法是否匹配：
     - 案场：具体证物、具体墨痕、具体错位，推理拆步骤
     - 卷场：规则博弈、程序绞杀，对话短、硬、少废话
     - 战场：碰撞、声音、身体反馈，不同修路打出不同主场感
     - 暗场：紧张、价格、互相试探，每一句带风险

## 判定规则

### 默认阈值

- `pass_threshold = 86`

### 通过门槛

只有同时满足以下条件，才可判为 `pass`：

1. `hard_blockers = 0`
2. `article_score >= threshold`
3. `制度链与正典一致性 >= 15 / 18`
4. `修行体系与能力边界 >= 10 / 13`
5. `知识状态与信息揭示控制 >= 10 / 13`
6. `角色声音与关系逻辑 >= 11 / 14`
7. `案感与实质推进 >= 7 / 10`

说明：
- `章节结构与钩子`、`长线推进与卷宗状态价值`、`节奏与成长感知` 允许因章节功能定位而出现一档浮动
- 但报告中必须明确解释为何浮动仍可接受
- 卷首、卷尾、破境章、公开听证章的钩子与状态变化要求应从严，不应拿“功能豁免”规避

### 结果标签

- `pass`：达到定稿门槛，可进入定稿或只做极小修
- `revise`：未达门槛，按建议继续改

### 风险分级

- `hard_blockers`：直接阻断定稿的问题
- `major_risks`：不一定阻断，但已经明显拉低成章质量的问题
- `minor_risks`：可后修的毛边，不单独决定是否过稿

### 校准约束

- `v1` 粗稿通常不应轻易打到 `82+`
- `v2` 修订稿通常不应轻易打到 `88+`
- `90+` 只留给几乎可以定稿的章节
- 若存在两个以上 `major_risks`，即便无 `hard_blockers`，也不建议直接给 `90+`
- 若上一版 `top_actions` 中有核心项未修，本轮分数不应虚高
- 不让语言分掩盖制度链、术语、知识边界、破境逻辑的硬伤

## 输出格式

将统一报告 **append 到目标评审稿文件末尾**，以分隔线和标题隔开：

```markdown
---

## 章节评审报告

（以下为评审内容）
```

报告主体先输出人可读结论，再输出固定键名 JSON。

### 章节定位

- 所在卷
- `chapter_id`
- `draft_version`
- `outline` 预定功能
- 上一章末尾状态
- 本章识别出的场景类型
- 是否卷首 / 卷尾 / 破境章

### 上一版变化

- 已修问题
- 未修问题
- 新增问题

若无上一版可对照，明确写：
- `无上一版可对照`

### 一致性与风险

- `Hard Blockers`
- `Major Risks`
- `Minor Risks`

每条问题都尽量包含：
- `code`
- `evidence`
- `impact`
- `fix`

### 评分与过稿判定

- 文章分：`88/100`
- 定稿判定：`pass`
- 使用阈值：`86`
- Hard Blockers：`0`
- Major Risks：`1`
- Minor Risks：`3`

- 分项得分表
- 优先修改建议

### Machine Readable

```json
{
  "schema_version": 2,
  "skill": "chapter-review",
  "metadata": {
    "chapter_id": "ch005",
    "volume": "第一卷·河妖卷",
    "volume_index": 1,
    "draft_version": "v2",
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
  "hard_blockers": [],
  "major_risks": [],
  "minor_risks": [],
  "dimension_scores": {
    "institution_and_canon_consistency": {
      "weight": 18,
      "anchor_score": 4.5,
      "weighted_score": 16
    },
    "power_system_and_boundary": {
      "weight": 13,
      "anchor_score": 4,
      "weighted_score": 10
    },
    "knowledge_state_and_reveal_control": {
      "weight": 13,
      "anchor_score": 4.5,
      "weighted_score": 12
    },
    "character_voice_and_relationship_logic": {
      "weight": 14,
      "anchor_score": 4,
      "weighted_score": 11
    },
    "casefeel_and_substantive_progress": {
      "weight": 10,
      "anchor_score": 4.5,
      "weighted_score": 9
    },
    "chapter_structure_and_hook": {
      "weight": 8,
      "anchor_score": 4.5,
      "weighted_score": 7
    },
    "longline_and_dossier_progress": {
      "weight": 10,
      "anchor_score": 4.5,
      "weighted_score": 9
    },
    "pacing_and_growth_signal": {
      "weight": 6,
      "anchor_score": 5,
      "weighted_score": 6
    },
    "language_and_genre_fit": {
      "weight": 8,
      "anchor_score": 5,
      "weighted_score": 8
    }
  },
  "top_actions": [
    "动作1",
    "动作2",
    "动作3"
  ]
}
```

要求：
- `schema_version` 升级后，本版 JSON 键名保持英文稳定，不再随意改名
- `metadata` 必填
- `draft_version` 尽量从文件名自动提取
- `top_actions` 最多 `3` 条，只保留最影响过稿结果的动作
- `hard_blockers`、`major_risks`、`minor_risks` 中的证据尽量落到具体句子、段落、行为，不写空泛判断
- `previous_review_delta` 若无上一版，也要稳定输出空数组
- 人读版与 JSON 里的核心结论必须一致，尤其是 `article_score`、`decision`、`threshold`

## 评分原则

- 不让语言分掩盖制度链硬伤
- 不让修行爽点掩盖证链空心
- 不让情感戏分掩盖角色越线
- 不让单章热闹掩盖总母案掉线
- 不让“会写气氛”替代“真的写到了案、卷、名、判、脉”
- 不让破境高光掩盖“没有锚点 / 没有代价 / 没有真正校正”的体系虚化
- 文章分先看完成度，定稿判定另看是否真正能过《九州罪证簿》的门禁
