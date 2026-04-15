# 《九州罪证簿》skills 第二批优化设计

## 背景

第一批已经收紧了《九州罪证簿》章节技能链路的三类边界：

1. 共享基线在单章内改为整文件只读一次，后续只允许定点回查。
2. `chapter-draft` 与 `chapter-humanize` 不再提前接管正式字数裁决，也不再允许因长度问题形成写后循环。
3. `chapter-pipeline` 为 `effort` / `timeout_ms` 补上了 controller 级运行语义。

第二批不再处理流程边界，而是处理“评审一致性”和“outline 阶段 skill 加载成本”两个问题：

1. `chapter-review` 已经有基本的人读版区块，但模板执行仍不够硬，风险条目与结论在不同轮次中仍可能漂格式。
2. `Hard Blockers` 和评分维度仍是两套松耦合系统，容易出现“已命中 blocker，但对应维度仍打高分”的不一致。
3. `chapter-outline` 仍默认加载 `writer-chendong`，而这个 skill 的价值更偏语言层与表达层；放在大纲阶段的收益低于成本。

## 目标

- 把 `chapter-review` 的人读版输出收紧为强模板、弱文案的固定结构。
- 为语义直接对应的 `Hard Blockers` 增加“维度映射 + 粗分档上限”，提升评分一致性。
- 将 `writer-chendong` 从 `chapter-outline` 的默认加载链路中移除，只保留在 `chapter-draft` 阶段。
- 保持 `chapter-review` 的 JSON schema 稳定，不破坏下游读取。

## 非目标

- 不改 `chapter-review` 的核心评分维度名称、总权重、阈值和 JSON 键名。
- 不改 `length_out_of_range` 作为门禁 blocker 的地位；它仍主要负责阻断过稿，不强绑某个评分维度。
- 不改 `chapter-draft`、`chapter-humanize`、`chapter-pipeline` 的第一批边界契约。
- 不新增新的共享 skill、辅助脚本或抽象层。

## 设计范围

本批次只改两个文件：

- `九州罪证簿/.codex/skills/chapter-review/SKILL.md`
- `九州罪证簿/.codex/skills/chapter-outline/SKILL.md`

## 方案选择

本批采用“固定模板 + 粗约束映射 + 上游减载”的最小组合方案。

不采用更激进方案的原因：

- 不把 `chapter-review` 改成强表格 / 强表单输出，避免牺牲阅读流畅度。
- 不把 blocker 扣分写成精细公式，避免评审变成机械算表。
- 不在 `outline` 阶段保留 `writer-chendong` 的“按需触发”分支，避免继续让模型在是否加载上摇摆。

## 详细设计

### 1. `chapter-review` 人读版模板收紧

当前 `chapter-review` 已经定义了人读版结构，但区块标题、风险项组织和修改建议位置还不够硬。第二批会把它收紧成固定顺序的强模板：

1. `章节定位`
2. `上一版变化`
3. `一致性与风险`
4. `评分与过稿判定`
5. `优先修改建议`
6. `Machine Readable`

其中约束如下：

- 六个区块必须按上述顺序出现。
- `章节定位` 必须包含：卷、`chapter_id`、`draft_version`、outline 预定功能、上一章末态、场景类型、是否卷首/卷尾/破境章。
- `上一版变化` 只允许输出 `已修 / 未修 / 新增` 三类；无上一版时固定写 `无上一版可对照`。
- `一致性与风险` 必须固定拆成：
  - `Hard Blockers`
  - `Major Risks`
  - `Minor Risks`
- 风险条目固定格式为：
  - `code | evidence | impact | fix`
- `评分与过稿判定` 必须固定包含：正文字数、文章分、定稿判定、阈值、风险总数、分项得分表。
- `优先修改建议` 独立成区，不再混在评分段尾部；最多 3 条，和 `top_actions` 保持一致。
- `Machine Readable` 保持现有 JSON 区块位置和 schema，不变更键名。

这样做的目标是提升评审输出的稳定性，而不是把人读版改成完全机械表格。

### 2. `Hard Blockers` 与评分维度绑定

第二批会在 `chapter-review` 中新增一张显式映射表，并加粗分档上限约束。

设计原则：

- 只绑定“语义直接对应”的 blocker。
- 只给出粗分档上限，不写细公式。
- 只约束对应维度，不联动全部维度。
- `length_out_of_range` 仍主要作为门禁 blocker，不强绑评分维度。

建议绑定关系如下：

- `institution_flow_error`、`canon_break`
  - 对应维度：`制度链与正典一致性`
  - 锚点评分上限：`2.5 / 5`

- `power_system_violation`、`breakthrough_logic_violation`
  - 对应维度：`修行体系与能力边界`
  - 锚点评分上限：`2.5 / 5`

- `knowledge_leak`
  - 对应维度：`知识状态与信息揭示控制`
  - 锚点评分上限：`2.5 / 5`

- `character_break`
  - 对应维度：`角色声音与关系逻辑`
  - 锚点评分上限：`2.5 / 5`

这条规则的含义是：

- 命中上述 blocker 时，对应维度不能再给出高锚点分。
- 但其他维度是否受影响，仍由评审判断，不做连坐式降分。

### 3. `chapter-outline` 移除 `writer-chendong`

`chapter-outline` 当前在默认链路里同时使用 `cw-brainstorming` 与 `writer-chendong`。第二批会把 `writer-chendong` 从 outline 阶段默认加载中移除，只保留：

- `cw-brainstorming`

相应变化：

- `Skill 加载顺序` 中不再出现“未进入大纲阶段前不预读 `writer-chendong`”这类描述。
- `输出规则` 中把：
  - `调用 cw-brainstorming writer-chendong`
  改为：
  - `只调用 cw-brainstorming`
- `chapter-outline` 继续保留风格红线，但不再承担语言层风格 skill 的主动加载。
- `writer-chendong` 继续留在 `chapter-draft` 中承担语言层与表达层约束，不从项目中移除。

这个变化的目标是减少 outline 阶段的加载成本和上下文噪音，而不是否定 `writer-chendong` 在正文阶段的价值。

## 预期结果

实施后，第二批应带来三类收益：

1. `chapter-review` 的人读版更稳定
   - 区块顺序固定
   - 风险项格式固定
   - 修改建议与 `top_actions` 对齐

2. 评分一致性更强
   - 命中直接对应的 blocker 时，不再出现对应维度高分漂移
   - `Hard Blockers` 与评分维度之间建立清晰语义桥接

3. `chapter-outline` 上下文成本下降
   - 少加载一个重风格 skill
   - 大纲阶段更聚焦于节拍、功能和结构，而不是语言风格模仿

## 风险与控制

### 风险 1：模板过硬，导致人读版变得机械

控制方式：

- 固定区块和字段，不强行把所有内容做成表格。
- 保留简短自然语言说明空间，只收紧结构，不收紧句式。

### 风险 2：评分绑定过硬，导致评审僵化

控制方式：

- 只对直接语义对应的 blocker 设置粗分档上限。
- 不写复杂公式，不联动无关维度。

### 风险 3：移除 `writer-chendong` 后，大纲风格感下降

控制方式：

- `chapter-outline` 继续保留本书共享风格红线。
- `writer-chendong` 不删除，只留在 `chapter-draft` 阶段。

## 验证方式

实施后，验证重点是结构和契约是否收紧：

1. `chapter-review` 的人读版模板必须明确出现六个固定区块。
2. 风险条目必须固定为 `code | evidence | impact | fix`。
3. `Hard Blockers` 与评分维度的映射表与上限规则必须落文。
4. `chapter-outline` 中不再默认加载 `writer-chendong`。
5. `chapter-draft` 中仍保留 `writer-chendong`，确保只是阶段迁移，不是整体删除。

## 后续留待处理项

以下议题不在第二批内：

- `chapter-review` 的 JSON schema 扩展或键名调整
- `chapter-draft` 是否还需要进一步压缩说明文字
- `chapter-pipeline` 与外层 runner 的更深层分段执行契约

