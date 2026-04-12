---
name: chapter-review
description: >
  统一评审《掌诏》章节正文。当用户要求 review、审、检查矛盾、
  查设定冲突、查角色偏移、打分、过稿判断时触发。输出一致性风险、
  分项得分、总分、定稿判定和修改优先级。
---

# 章节统一评审

> 本 skill 只服务《掌诏》。
> 它负责把“一致性审查 + 文章评分 + 过稿判断”合成一份统一报告。

## 输入

默认目标评审初稿应是 `manuscript/chapters/chXXX/proses/versionX-review.md`。

先从目标文件路径中提取：
- `chapter_id`：如 `ch028`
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
- 本章预期推进的程序 / 权力变化
- 本章预期推进的长线
- 本章预期推进的关系变化或去留变化

章级定位来源优先级：
1. 本章目录下最新 `outline_vN.md`
2. `planning/outline.md`
3. `planning/master-case.md`
4. `planning/concept.md`

### 3. 按需读取层

根据正文本章内容决定是否补读：
- 有机构流程、递卷、封驳、移书、签押：读 `planning/institutions.md`
- 有公开层 / 底稿层分流、程序口、句式锚点、当前不可回退限制：读 `planning/procedure-map.md`
- 有关键角色大段戏：只读 `planning/characters.md` 中对应角色段落
- 需要核对卷级目标、四条长线与旧案推进：读 `planning/master-case.md`
- 需要核对朝局空间、派系与世界底盘：读 `planning/world-bible.md`
- 需要核对平台节奏与卷级功能：读 `planning/concept.md`

### 4. 辅助层

- `summaries/rolling-summary.md`（逐章摘要，如存在；默认优先回看最近相关章节，跨卷时按需回查更早条目）
- `summaries/continuity-dashboard.md`（如存在；其中长线区用于长线判断，知识状态区作为 `knowledge_leak` 的事实基准，程序 / 权限边界区作为 `phase_violation`、`procedure_error` 的事实基准）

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
- 值房 / 卷场章
- 旧案推进章
- 中书 / 门下程序博弈章
- 公开层 / 底稿层分流章
- 对峙 / 问答章
- 情感静场章
- 卷首衔接章
- 卷尾逼问章
- 过渡章

评审原则：
- 锚点评分打的是“在该功能定位下完成得如何”
- 不是强求每章面面俱到
- 但以下项目永不豁免：程序准确度、正典一致性、阶段限制、知识边界、真相分层、角色不失真、术语不乱换

功能豁免只影响“期望重心”，不影响底线：
- 值房 / 卷场章可放松显性外部动作，但不能放松程序物件和句式功能
- 程序博弈章可放松动作热闹度，但不能放松权限顺序、卡口和句子压力
- 旧案推进章可放松表面关系释放，但不能放松责任链推进和可上纸边界
- 情感静场章可放松显性程序热闹度，但不能写成脱局谈情，必须仍和名分、去留、利用、退手绑死
- 过渡章可放松大翻面，但不能无程序变化、无关系变化、无真相边界变化

## Hard Blockers

以下问题任一命中，都不得判定为可定稿：

1. **procedure_error**
   - 尚制局 / 中书 / 门下 / 宗正 / 王府 / 御前权限、顺序、文种、留痕方式写错
   - 分层、分路、分名、立门立闸、先递程序、另封留真等关键动作写虚或写反

2. **canon_break**
   - 与 `canon.md`、`outline.md`、`master-case.md` 已坐实内容正面冲突
   - 把已锁阶段、既定程序选择、人物当前位置、长线推进写反
   - 关键术语乱换，尤其以下硬术语不得随意替换：
     - `尚制局`
     - `录事女史`
     - `掌印女官`
     - `中书`
     - `门下`
     - `副署`
     - `候覆后行`
     - `别簿`
     - `后附`
     - `引纸`
     - `鱼尾签`
     - `旧成录，不可径援`
     - `候按式同核`
   - 若正文出现 `3` 次及以上关键术语替换，或关键节点把术语替换成错误说法，可直接升为 blocker

3. **phase_violation**
   - 撞了 `planning/procedure-map.md` 的当前阶段不可回退限制
   - 把谢知微写回更早阶段，或把已经锁死的程序选择、去留阶段、退手状态写回头

4. **knowledge_leak**
   - 角色知道了当前不该知道的信息
   - 把推测写成坐实
   - 把旧案深层责任链、先看之人、底稿层真相提前说穿

5. **truth_layer_mix**
   - 公开层程序、底稿层真相、可用之真、不能先上纸之真写混
   - 把底稿层内容直接写成公开判断，或让公开层替底稿层先行定案

6. **character_break**
   - 谢知微、萧景衡、皇帝或关键配角明显失真，已经破坏人物根基
   - 例如把谢知微写成情绪外放、只会恋爱的人，把萧景衡写成温软无害的护人男主

7. **longline_detachment**
   - 章节被写成和废储旧案、第一行 / 第一眼、双主相持、谢知微去留脱钩的普通桥段
   - 本章推进与整卷目标正面背离
   - 情感段落完全脱离程序、名分、去留与解释权，形成“停局谈情”式脱局

8. **draft_incomplete**
   - 存在明显占位、断场、未写完、重复段、待补标记，无法进入定稿门禁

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

1. **程序与设定一致性** `22`
   - 权限、顺序、文种、留痕方式是否准确
   - 是否真正写出“程序吃人”的压力，而不是抽象权谋概论
   - 是否和 `canon.md` / `institutions.md` / `procedure-map.md` 对得上

2. **阶段限制与知识状态** `14`
   - 当前阶段能写到哪一层，是否守住
   - 谁能知道什么，是否越级
   - 是否守住“萧景衡已退手”“公开层先行”等当前限制

3. **角色声音与关系逻辑** `15`
   - 谢知微、萧景衡及核心配角是否仍是他们自己
   - 人物关系推进是否顺着当前关系阶段和张力方向
   - 是否守住“感情必须长在局里”

4. **真相层次与信息控制** `14`
   - 公开层、底稿层、可用之真、未上纸之真是否分得清
   - 揭示量是否合适，是否抢跑或说穿
   - 是否明确“今日能承得住的真”与“日后还能追得回来的真”

5. **章节结构、节奏与钩子** `15`
   - 本章是否有明确功能、推进、转折、章尾钩子
   - 是否存在拖沓、空转、重复解释
   - 是否和上一章气口接得上

6. **长线推进与权斗价值** `8`
   - 是否推动废储旧案、第一行 / 第一眼、双主相持、谢知微去留等长线
   - 是否让本章不只是“补信息”，而是真的改局面

7. **语言质感与类型贴合** `12`
   - 是否有明显 AI 腔、空泛抒情、现代口感失真
   - 是否仍在《掌诏》的古风制度权谋言情轨道上

## 判定规则

### 默认阈值

- `pass_threshold = 86`

### 通过门槛

只有同时满足以下条件，才可判为 `pass`：

1. `hard_blockers = 0`
2. `article_score >= threshold`
3. `程序与设定一致性 >= 18 / 22`
4. `阶段限制与知识状态 >= 11 / 14`
5. `角色声音与关系逻辑 >= 12 / 15`
6. `真相层次与信息控制 >= 11 / 14`
7. `章节结构、节奏与钩子 >= 12 / 15`
8. `长线推进与权斗价值 >= 6 / 8`

### 结果标签

- `pass`：达到定稿门槛，可进入定稿或只做极小修
- `revise`：未达门槛，按建议继续改

### 风险分级

- `hard_blockers`：直接阻断定稿的问题
- `major_risks`：不一定阻断，但已经明显拉低成章质量的问题
- `minor_risks`：可后修的毛边，不单独决定是否过稿

### 校准约束

- 初版粗稿通常不应轻易打到 `85+`
- `90+` 只留给几乎可以定稿的章节
- 若存在两个以上 `major_risks`，即便无 `hard_blockers`，也不建议直接给 `90+`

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
- 本章识别场景类型

### Delta（如存在上一轮）

- `已修问题`
- `未修问题`
- `新增问题`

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
  "skill": "chapter-review",
  "threshold": 86,
  "article_score": 88,
  "decision": "pass",
  "hard_blockers": [],
  "major_risks": [],
  "minor_risks": [],
  "dimension_scores": {
    "procedure_and_canon_consistency": {
      "weight": 22,
      "anchor_score": 4,
      "weighted_score": 18
    },
    "phase_and_knowledge_state": {
      "weight": 14,
      "anchor_score": 5,
      "weighted_score": 14
    },
    "character_and_relationship_logic": {
      "weight": 15,
      "anchor_score": 4,
      "weighted_score": 12
    },
    "truth_layer_and_information_control": {
      "weight": 14,
      "anchor_score": 4,
      "weighted_score": 11
    },
    "structure_pacing_and_hook": {
      "weight": 15,
      "anchor_score": 4,
      "weighted_score": 12
    },
    "longline_and_power_value": {
      "weight": 8,
      "anchor_score": 4,
      "weighted_score": 6
    },
    "language_and_genre_fit": {
      "weight": 12,
      "anchor_score": 5,
      "weighted_score": 12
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
- JSON 键名保持英文稳定，不要中途改名
- `top_actions` 最多 `3` 条，只保留最影响过稿结果的动作
- `hard_blockers`、`major_risks`、`minor_risks` 中的证据尽量落到具体句子、段落、行为，不写空泛判断
- 人读版与 JSON 里的核心结论必须一致，尤其是 `article_score`、`decision`、`threshold`
