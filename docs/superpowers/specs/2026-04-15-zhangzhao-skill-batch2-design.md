# 《掌诏》skills 第二批优化设计

## 背景

第一批已经收紧了《掌诏》章节技能链路的流程边界：

1. 共享基线在单章内改为整文件只读一次，后续只允许定点回查。
2. `chapter-draft` 与 `chapter-humanize` 不再提前接管正式字数裁决，也不再允许因长度问题形成写后循环。
3. `chapter-pipeline` 为 `effort` / `timeout_ms` 补上了 controller 级运行语义。

第二批不再处理流程边界，而是只处理 `chapter-review` 的评审一致性问题。

当前《掌诏》不需要像《九州罪证簿》那样处理 outline 阶段的风格 skill 负担，因为：

- `chapter-outline` 已经只使用 `cw-brainstorming`
- 默认链路里没有 `writer-chendong`
- 当前真正不稳定的点集中在 `chapter-review`

具体问题有两类：

1. 人读版虽然已经有结构，但模板强度还不够，区块顺序、风险条目写法、修改建议位置仍可能漂。
2. `Hard Blockers` 和评分维度仍是两套松耦合系统，容易出现“已命中 blocker，但对应维度仍给高锚点分”的不一致。

## 目标

- 把 `chapter-review` 的人读版输出收紧为强模板、弱文案的固定结构。
- 为语义直接对应的 `Hard Blockers` 增加“维度映射 + 粗分档上限”，提升评分一致性。
- 保持 `chapter-review` 的 JSON schema、维度名称、权重和通过阈值稳定，不破坏下游读取。

## 非目标

- 不改 `chapter-outline`、`chapter-draft`、`chapter-humanize`、`chapter-pipeline`。
- 不改 `chapter-review` 的维度名称、总权重、默认阈值和 JSON 键名。
- 不把 blocker 扣分写成精细公式。
- 不改 `length_out_of_range` 的定位；它仍主要作为门禁 blocker，不强绑某个评分维度。

## 设计范围

本批次只改一个文件：

- `掌诏/.codex/skills/chapter-review/SKILL.md`

## 方案选择

本批采用“固定模板 + 粗约束映射”的最小方案。

不采用更激进方案的原因：

- 不把人读版改成强表格 / 强表单，避免牺牲阅读流畅度。
- 不把 blocker 约束写成细粒度计算规则，避免评审退化成机械算表。
- 不顺手扩写其他 skill，避免把第二批从一致性优化膨胀成流程重构。

## 详细设计

### 1. `chapter-review` 人读版模板收紧

第二批会把《掌诏》的短版人读结论收紧成固定顺序的六区块输出：

1. `章节定位`
2. `上一版变化`
3. `一致性与风险`
4. `评分与过稿判定`
5. `优先修改建议`
6. `Machine Readable`

其中约束如下：

- 六个区块必须按上述顺序出现。
- 前五个区块属于人读版结论；`Machine Readable` 仍是尾部固定 JSON 区块。
- `章节定位` 必须包含：
  - 所在卷
  - `chapter_id`
  - `draft_version`
  - `outline` 预定功能
  - 上一章末尾状态
  - 本章识别场景类型
- `上一版变化` 只允许输出：
  - `已修`
  - `未修`
  - `新增`
- 无上一版时固定写：
  - `无上一版可对照`
- `一致性与风险` 必须固定拆成：
  - `Hard Blockers`
  - `Major Risks`
  - `Minor Risks`
- 风险条目固定格式为：
  - `code | evidence | impact | fix`
- `评分与过稿判定` 必须固定包含：
  - 正文字数
  - 文章分
  - 定稿判定
  - 阈值
  - 各级风险总数
  - 分项得分表
- 若字数超区间，必须明确显示 `length_out_of_range`
- `优先修改建议` 独立成区，不再混在评分段尾部；最多 `3` 条，且必须与 JSON 的 `top_actions` 保持一致。
- 若风险列表因展开上限被截短，JSON 仍必须保留真实总数：
  - `hard_blockers_total`
  - `major_risks_total`
  - `minor_risks_total`

这条设计的目标是提升评审输出的稳定性，而不是把人读版改成完全机械表格。

### 2. `Hard Blockers` 与评分维度绑定

第二批会在《掌诏》的 `chapter-review` 中新增一张显式映射表，并加粗分档上限约束。

设计原则：

- 只绑定语义直接对应的 blocker。
- 只给出粗分档上限，不写细公式。
- 只对绑定维度设置强制上限。
- 其他维度如有独立证据，仍可正常下调，但不得仅因 blocker 命中而自动连坐。
- `length_out_of_range` 仍主要作为门禁 blocker，不强绑评分维度。

建议绑定关系如下：

- `procedure_error`、`canon_break`
  - 对应维度：`程序与设定一致性`
  - 锚点评分上限：`2.5 / 5`

- `phase_violation`、`knowledge_leak`
  - 对应维度：`阶段限制与知识状态`
  - 锚点评分上限：`2.5 / 5`

- `truth_layer_mix`
  - 对应维度：`真相层次与信息控制`
  - 锚点评分上限：`2.5 / 5`

- `character_break`
  - 对应维度：`角色声音与关系逻辑`
  - 锚点评分上限：`2.5 / 5`

- `longline_detachment`
  - 对应维度：`长线推进与权斗价值`
  - 锚点评分上限：`2.5 / 5`

这条规则的含义是：

- 命中上述 blocker 时，对应维度锚点评分不得高于映射表中的上限。
- 不直接联动无关维度。
- 但如果同一章节在其他维度上也有独立问题，评审仍可以继续下调其他维度。

### 3. 与现有通过门槛的关系

第二批不改《掌诏》现有的：

- `pass_threshold = 86`
- 各维度权重
- 各维度最低通过分
- `pass / revise` 判定规则

新增的 blocker 映射，只负责防止“已命中硬伤，但对应维度仍漂高分”的情况，不替代原有过稿门槛。

### 4. 与 JSON 契约的关系

第二批不会修改现有 JSON schema。

保持不变的内容包括：

- `schema_version`
- `metadata.*`
- `previous_review_delta`
- `hard_blockers` / `major_risks` / `minor_risks`
- `dimension_scores`
- `top_actions`

变化只发生在人读版输出约束和评分解释规则上，不新增 JSON 键名。

## 预期结果

实施后，第二批应带来两类收益：

1. `chapter-review` 的人读版更稳定
   - 区块顺序固定
   - 风险项格式固定
   - 修改建议与 `top_actions` 对齐

2. 评分一致性更强
   - 命中直接对应的 blocker 时，不再出现对应维度高分漂移
   - `Hard Blockers` 与评分维度之间建立清晰语义桥接

## 风险与控制

### 风险 1：模板过硬，导致人读版变得机械

控制方式：

- 固定区块和字段，不强行把所有内容做成表格。
- 保留简短自然语言说明空间，只收紧结构，不收紧句式。

### 风险 2：评分绑定过硬，导致评审僵化

控制方式：

- 只对语义直接对应的 blocker 设置粗分档上限。
- 不写复杂公式，不联动无关维度。

### 风险 3：功能豁免被误读为可以绕过 blocker 绑定

控制方式：

- 明确“功能豁免只影响期望重心，不影响底线”。
- blocker 映射只在 blocker 已命中时生效，不与正常功能豁免相冲突。

## 验证方式

实施后，验证重点是结构和契约是否收紧：

1. `chapter-review` 的人读版必须明确出现六个固定区块。
2. 风险条目必须固定为 `code | evidence | impact | fix`。
3. `Hard Blockers` 与评分维度的映射表与 `2.5 / 5` 上限规则必须落文。
4. `length_out_of_range` 仍只作为门禁 blocker，不强绑评分维度。
5. JSON schema、维度名称、权重和默认阈值不变。

## 后续留待处理项

以下议题不在第二批内：

- `chapter-review` 的 JSON schema 扩展或键名调整
- `chapter-outline` / `chapter-draft` 的进一步精简
- `chapter-pipeline` 与外层 runner 的更深层分段执行契约
