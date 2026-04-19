---
name: chapter-review
description: >
  统一评审《掌诏》章节正文。当用户要求 review、审、检查矛盾、
  查设定冲突、查角色偏移、打分、过稿判断时触发。输出一致性风险、
  分项得分、总分、定稿判定和修改优先级。
---

# 章节统一评审

> 本 skill 只负责评审阶段。
> 它读取 `versionX-anti.md`，输出 `versionX-review.md`，不直接改写 `raw`、`anti`、定稿正文或 `summaries/`。

## 共享基准输入

- `.codex/skills/_shared/context-baseline.md`
- 先确认共享基线是否仍可复用；只有失效时，才重新读取并按其中定义的共享读取规则建立本章评审上下文
- 同章内必须遵守共享基线的“一次整读、后续只做定点回查”规则；不得为评审方便再次整读已读过的共享文件

## 本 skill 专属输入

- 目标评审输入正文：`manuscript/chapters/chXXX/proses/versionX-anti.md`
- 本章目录下最新 `outline_vN.md`（如存在，优先于总大纲做章节定位）
- 上一章定稿末尾 `500-800` 字（如存在）
  仅用于核对衔接；仅读上一章定稿正文尾段，不得读取前章全文或其他文件，也不得用 `rg`、全文 `sed`、全文 `cat` 扫描。
- 跨章节默认不得读取其他章节的 `versionX-review.md`、旧评审附录或评分 JSON；只有用户明确要求做历史评审对照时才可补读。
- 同章默认也不得回读旧版 `versionY-review.md`、旧 `revise` 附录或历史 machine-readable JSON；只有用户明确要求做本章多版评审对照时才可补读。
- 若当前评审的是同章 `version2+`，则同章上一轮 `versionX-review.md` 属于必读输入，用于生成 `上一版变化` 与 `previous_review_delta`；此时不得写 `无上一版可对照`。

## 输入

1. 先确认 `.codex/skills/_shared/context-baseline.md` 定义的共享基线是否仍可复用；只有命中其中定义的重读条件时，才重新完整读取本文件并执行其中定义的全部共享读取规则。
2. 再读取本 skill 专属输入，建立本章评审上下文。
3. 默认评审输入应是 `manuscript/chapters/chXXX/proses/versionX-anti.md`；默认输出文件应是 `manuscript/chapters/chXXX/proses/versionX-review.md`。
4. 从输入文件路径提取 `chapter_id`、`draft_version` 与所属卷 / 章号；卷章优先从本章大纲推断，其次从 `planning/outline.md` 推断。
5. 若输出文件末尾已有旧评审区块，先移除旧区块再 append 新报告；正文评分只针对输入正文主文。
6. 可接受一个可选阈值；未指定时默认 `86`，若用户明确给出阈值，以用户阈值为准。
7. 若当前评审的是同章 `version2+`，必须读取同章上一轮 `versionX-review.md` 的中文评审正文、问题清单与 `top_actions`，用于本轮 Delta 对照。

同章评审复用规则：
- 同一章节任务的连续评审轮次内，默认复用已经读入的共享基线与共享文件，不重复逐文件读取。
- 只有命中 `.codex/skills/_shared/context-baseline.md` 中定义的重读条件时，才重新执行这份输入清单。

## 版本冻结与评审输入边界

- 本 skill 只以 `manuscript/chapters/chXXX/proses/versionX-anti.md` 的正文本体为评审对象。
- 同一 version 的 `versionX-raw.md` 视为更上游冻结产物，不属于当前评审输入，也不得在评审阶段回头改写。
- 评审阶段不得把 `raw` 的 diff 当作默认输入；若需核对正文，只认 `versionX-anti.md` 的正文本体。
- 本 skill 对输出文件的写入，仅限“移除旧评审附录并 append 新评审报告”；不改写 `raw`、`anti` 或本轮正文主文。
- 若评审结论为 `revise`，修改动作必须落到下一轮 `versionX+1`，而不是回写当前 version 的 `raw` / `anti` / `review` 正文主文。
- 在 `review = pass` 且获得继续归档授权之前，不得提前创建或改写 `manuscript/chapters/chXXX.md` 或任何 `summaries/*` 文件。

## Canonical 文件写入纪律

- 目标 `versionX-review.md` 视为本阶段唯一 canonical 输出文件。
- 评审前先在内存中整理完整的人读报告与稳定 JSON，再一次性完成“移除旧附录 + append 新附录”；不得先 append 半份报告再继续补丁。
- 评审阶段的常规核对只允许围绕正文本体、上一章尾段和必要的大纲 / 共享基线进行；不得把目标评审稿在写后反复 `diff`、整文件回读、再重写。
- 若附录结构、分数字段或 JSON 字段在首次写入前仍不确定，应继续在内存中修整；不要用对 `versionX-review.md` 的多次试写来完成调试。
- 若首次写入后仍发现正文层问题，结论应是开启下一版，而不是继续在当前 `versionX-review.md` 上打补丁。
- 当前 `versionX-review.md` 一旦写入成功且 `decision` 已确定，必须立刻结束当前 invocation；不得再对当前版或旧版 review 执行 `tail`、`sed`、`cat`、整文件回读、附录抽样或“再确认一遍”式自检。

## 分层读取策略

评审按“共享基线层 + 本 skill 专属层 + 按需补读层”处理，不在本 skill 重复展开共享 `planning/` 与共享 `summaries/` 的读取明细。

### 1. 必读层

- `.codex/skills/_shared/context-baseline.md`，并执行其中定义的全部共享读取规则
- 本 skill 专属输入中的目标评审输入正文、本章大纲、上一章定稿末尾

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

根据正文本章内容决定是否继续补读：
- 有关键角色大段戏：补读对应角色卡
- 需要核对朝局空间、派系与世界底盘：读 `planning/world-bible.md`

### 4. 辅助层

规则：
- `[待补]` 项不能直接算 `canon_break`
- 只有当正文把 `[待补]` 内容硬写死，且与已锁硬事实冲突时，才升级为风险
- `rolling-summary.md` 中的“章末状态”可用于衔接判断；若与上一章正文末尾冲突，以正文末尾为准
- 上一章衔接与定稿风险判断，不得借读其他章节的评审稿替代正文或摘要
- `continuity-dashboard.md` 默认视为已校对的连续性事实基准；评审重点是新章节是否与其矛盾，而不是每次从旧正文全量反推
- `stable-facts-dashboard.md` 只补充那些尚未人工接入 `planning/`、但已经对后续章节形成长期约束的事实；它不覆盖 `planning/`
- `planning/` 是正文定稿前唯一事实性稳定层基准；新章节只要与其正面冲突，一律按最高优先级 `hard_blocker` 处理，不得进入定稿或写入 `summaries/`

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
10. 将完整附录一次写入目标评审稿，并立刻结束当前评审；停止对当前 `versionX-review.md` 的进一步试写、回读与历史回放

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

## 正文长度裁决

- `chapter-review` 是正文主文长度的唯一正式计数阶段。
- 计数对象固定为 `versionX-anti.md` 的正文本体，口径与 `metadata.body_word_count` 完全一致：不含 Markdown 标题行，不含评审报告、分隔线、附录、说明文字。
- `metadata.body_word_count` 必须按 UTF-8 文本的 Unicode 字符数统计，不计标题行，不把字节数当字数；禁止使用 `awk length()`、`wc -c` 等按字节口径统计中文正文。
- 默认目标区间继承本书章节硬规则：普通章节 `4500-5500` 字；卷末的后面 `2` 章 `5000-6500` 字。
- 若本章最新 `outline_vN.md` 明确写了不同的预估字数或放宽依据，以该大纲为准；若要豁免，必须在章节定位或风险说明里写明依据，不能默默放过。
- 只要 `metadata.body_word_count` 不在本章目标区间内，默认记为 `length_out_of_range`，并作为 `hard_blockers` 的首条输出。
- `length_out_of_range` 不参与文章分换算，但会直接阻断过稿；除非本章已有明确放宽依据，否则命中后 `decision` 只能是 `revise`。

## Hard Blockers

以下问题任一命中，都不得判定为可定稿：

1. **length_out_of_range**
   - `chapter-review` 统一计数后的正文主文不在本章目标区间内
   - 默认目标区间为普通章节 `4500-5500` 字；卷末的后面 `2` 章 `5000-6500` 字；若本章大纲明确放宽，以大纲为准
   - 命中后默认作为 `hard_blockers` 首条输出；除非已在章节定位中明确写出放宽依据，否则不得豁免

2. **procedure_error**
   - 尚制局 / 中书 / 门下 / 宗正 / 王府 / 御前权限、顺序、文种、留痕方式写错
   - 分层、分路、分名、立门立闸、先递程序、另封留真等关键动作写虚或写反

3. **canon_break**
   - 与 `canon.md`、`outline.md`、`master-case.md` 已坐实内容正面冲突
   - 只要与任一已锁 `planning/` 稳定设定条目正面冲突，即视为最高优先级 blocker；不得留待摘要阶段再处理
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

4. **phase_violation**
   - 撞了 `planning/procedure-map.md` 的当前阶段不可回退限制
   - 把谢知微写回更早阶段，或把已经锁死的程序选择、去留阶段、退手状态写回头

5. **knowledge_leak**
   - 角色知道了当前不该知道的信息
   - 把推测写成坐实
   - 把旧案深层责任链、先看之人、底稿层真相提前说穿

6. **truth_layer_mix**
   - 公开层程序、底稿层真相、可用之真、不能先上纸之真写混
   - 把底稿层内容直接写成公开判断，或让公开层替底稿层先行定案

7. **character_break**
   - 谢知微、萧景衡、皇帝或关键配角明显失真，已经破坏人物根基
   - 例如把谢知微写成情绪外放、只会恋爱的人，把萧景衡写成温软无害的护人男主

8. **longline_detachment**
   - 章节被写成和废储旧案、第一行 / 第一眼、双主相持、谢知微去留脱钩的普通桥段
   - 本章推进与整卷目标正面背离
   - 情感段落完全脱离程序、名分、去留与解释权，形成“停局谈情”式脱局

9. **draft_incomplete**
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

报告主体先输出**短版人读结论**，再输出固定键名 JSON。

人读版压缩规则：
- 人读版只保留会直接影响“是否过稿 / 下一步怎么改”的信息，避免长解释重复正文。
- `章节定位` 压到 `4-6` 行；`上一版变化` 压到 `3` 行内；无上一版时只写 `无上一版可对照`。
- `Hard Blockers` 最多展开 `2` 条、`Major Risks` 最多展开 `3` 条、`Minor Risks` 最多展开 `3` 条；若实际更多，只保留最高优先级条目。
- 每条问题尽量压成单条：`code | evidence | impact | fix`。
- `分项得分表` 保留；`top_actions` 最多 `3` 条，每条一句。
- 完整问题总数不要丢；若问题条目被截短，必须在 JSON 中额外输出 `hard_blockers_total`、`major_risks_total`、`minor_risks_total` 保留真实总数。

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
- 若当前是 `version2+`，则这里必须对照同章上一轮 `versionX-review.md` 的中文评审正文、问题清单与 `top_actions` 填写，不得写成 `无上一版可对照`。

无上一版时直接写：
- `无上一版可对照`

### 一致性与风险

- `Hard Blockers`
- `Major Risks`
- `Minor Risks`

每条问题尽量压成一行：
- `code | evidence | impact | fix`

### 评分与过稿判定

- 正文字数：`4876`（由 review 统一计数；若偏离目标区间，记为 `length_out_of_range` blocker）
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
  "schema_version": 4,
  "skill": "chapter-review",
  "metadata": {
    "chapter_id": "ch012",
    "volume": "第一卷·雪泥诏",
    "volume_index": 1,
    "draft_version": "v2",
    "body_word_count": 4876,
    "outline_function": "谢知微借引纸试探门下卡口，逼出第一处不可直书的缺口",
    "scene_types_detected": ["值房", "程序博弈", "对峙"],
    "chapter_function": "程序博弈推进章",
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

### Stable JSON Schema

以下字段由 `chapter-review` 负责生产；下游如 `chapter-summary`、脚本或统计工具只读取，不在下游重复定义 schema。

公共字段：

| 字段 | 类型 | 必填 | 含义 | 生产要求 | 下游用途 |
| --- | --- | --- | --- | --- | --- |
| `schema_version` | integer | 是 | 当前 review JSON 结构版本号 | 字段结构变化时递增 | 让下游判断是否能按当前字段表解析 |
| `skill` | string | 是 | 固定为 `chapter-review` | 不得改成别名 | 供下游校验来源 |
| `metadata.chapter_id` | string | 是 | 章节编号，如 `ch012` | 优先从目标评审稿路径提取 | 供摘要、索引、快照校验更新对象 |
| `metadata.volume` | string | 是 | 卷名，如 `第一卷·雪泥诏` | 优先从本章大纲或总大纲锚定 | 供索引表写入 `volume`、供卷级统计 |
| `metadata.volume_index` | integer | 是 | 卷序号，如 `1` | 与 `metadata.volume` 保持一致 | 供脚本或下游排序校验 |
| `metadata.draft_version` | string | 是 | 本轮评审稿版本，如 `v2` | 尽量从文件名稳定提取 | 供定稿时写入 `final_version` |
| `metadata.body_word_count` | integer | 是 | 正文主文的 Unicode 字符数 | 不含 Markdown 标题行，不含评审报告、分隔线、附录、说明文字 | 供人读版显示 `正文字数`，供索引表写入 `word_count` |
| `metadata.outline_function` | string | 是 | 本章大纲预定功能 | 与本章最新大纲或总大纲一致 | 供下游理解章节职责、辅助摘要 |
| `metadata.scene_types_detected` | string[] | 是 | 本章识别出的主要场景类型 | 用稳定中文标签数组输出 | 供摘要、分类、检索参考 |
| `metadata.chapter_function` | string | 是 | 本章功能标签，如“程序博弈推进章” | 用一句可复用短标签概括 | 供下游摘要措辞与聚类 |
| `metadata.volume_boundary` | boolean | 是 | 是否卷边界章节 | 卷首 / 卷尾等关键章如实标记 | 供下游判断卷级节点 |
| `threshold` | integer | 是 | 本次评审采用的通过阈值 | 与人读版保持一致 | 供索引表写入 `threshold` |
| `article_score` | integer | 是 | 本次总分 | 与人读版保持一致 | 供索引表写入 `article_score` |
| `decision` | string | 是 | 定稿判定，通常为 `pass` / `revise` | 与人读版保持一致 | 供索引表写入 `decision` |
| `previous_review_delta.fixed` | array | 是 | 相比上一轮已修问题 | 无上一版时输出空数组 | 供人工追修回看 |
| `previous_review_delta.unresolved` | array | 是 | 相比上一轮未修问题 | 无上一版时输出空数组 | 供人工追修回看 |
| `previous_review_delta.new` | array | 是 | 本轮新增问题 | 无上一版时输出空数组 | 供人工追修回看 |
| `hard_blockers_total` | integer | 是 | 本轮 `hard_blockers` 真实总数 | 即使人读版或数组只保留高优先级条目，也写完整总数 | 供索引表与统计稳定取数 |
| `major_risks_total` | integer | 是 | 本轮 `major_risks` 真实总数 | 即使人读版或数组只保留高优先级条目，也写完整总数 | 供索引表与统计稳定取数 |
| `minor_risks_total` | integer | 是 | 本轮 `minor_risks` 真实总数 | 即使人读版或数组只保留高优先级条目，也写完整总数 | 供索引表与统计稳定取数 |
| `hard_blockers` | array | 是 | 阻断定稿的问题列表 | 无则输出空数组；若问题过多，可只保留最高优先级前 `2` 条 | 供人工快速定位最要命问题 |
| `major_risks` | array | 是 | 主要风险列表 | 无则输出空数组；若问题过多，可只保留最高优先级前 `3` 条 | 供人工快速定位主要风险 |
| `minor_risks` | array | 是 | 次要风险列表 | 无则输出空数组；若问题过多，可只保留最高优先级前 `3` 条 | 供人工快速定位次要风险 |
| `dimension_scores` | object | 是 | 各维度评分明细 | 键名稳定、结构稳定 | 供人工复盘和后续脚本分析 |
| `top_actions` | string[] | 是 | 最关键的修改动作 | 最多 `3` 条 | 供人工追修回看 |

本书当前无额外独占的 review JSON 字段；如后续新增小说特有字段，应在本节另列，不要混进公共字段表。

要求：
- `schema_version`、`metadata` 保持稳定输出，不要中途删改
- `schema_version = 4` 起，`*_total` 记录真实问题总数，数组允许只保留高优先级条目
- `metadata` 至少稳定包含：`chapter_id`、`volume`、`volume_index`、`draft_version`、`body_word_count`、`outline_function`、`scene_types_detected`、`chapter_function`、`volume_boundary`
- `metadata.body_word_count` 必填，口径固定为“正文本体的 Unicode 字符数”，不含 Markdown 标题行，不含评审报告、分隔线、附录、说明文字
- 若使用脚本统计 `metadata.body_word_count`，默认使用 `python3` 按 UTF-8 读取后计数字符；不要使用 `awk length()`、`wc -c` 或其他字节口径命令
- 人读版必须同步显示 `正文字数：XXXX`，且与 `metadata.body_word_count` 使用同一口径
- 字数由 `chapter-review` 统一正式计数；不参与文章分换算，但会决定是否命中 `length_out_of_range` 过稿 blocker
- JSON 键名保持英文稳定，不要中途改名
- `previous_review_delta` 若无上一版，也保持空数组结构，方便下游稳定读取
- 若当前 `draft_version` 不是首轮且同章上一轮评审存在，`previous_review_delta` 必须基于上一轮真实评审填写；人读版 `上一版变化` 不得写 `无上一版可对照`
- `top_actions` 最多 `3` 条，只保留最影响过稿结果的动作
- `hard_blockers`、`major_risks`、`minor_risks` 中的证据尽量落到具体句子、段落、行为，不写空泛判断；如数组被截短，必须保证 `*_total >= 数组长度`
- 人读版与 JSON 里的核心结论必须一致，尤其是 `article_score`、`decision`、`threshold`
