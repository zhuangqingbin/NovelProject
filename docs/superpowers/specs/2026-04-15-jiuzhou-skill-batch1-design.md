# 《九州罪证簿》skills 第一批优化设计

## 背景

当前《九州罪证簿》本地章节技能链路已经完成 `outline -> draft -> humanize -> review -> summary` 的基本分层，并由 `pipeline` 负责总控编排，但第一轮实践里暴露出三个稳定性问题：

1. 共享基线文件在同章流水线内缺少强硬的防重读契约，容易重复整读长文件，放大 token 消耗。
2. `draft` / `humanize` 阶段对“长度问题”的边界还不够硬，模型可能提前运行正式字数统计，把本应归属 `review` 的裁决前移。
3. `chapter-pipeline/presets.yaml` 中的 `effort` / `timeout_ms` 目前更像占位参数，执行语义不够明确。

本设计只处理第一批问题，目标是先收紧边界与成本，不混入评审结构、评分映射、风格 skill 加载优化等第二批议题。

## 目标

- 在单章 pipeline 内，把共享基线文件的整文件读取压缩到一次。
- 防止 `draft` / `humanize` 抢跑正式字数裁决，同时避免因为长度问题形成写后循环。
- 为 `effort` / `timeout_ms` 补上明确但克制的执行语义。
- 保持现有目录结构、阶段顺序、canonical 产物路径不变。

## 非目标

- 不改 `chapter-review` 的评分维度、blocker 映射和人读版结构。
- 不调整 `chapter-outline` 是否加载 `writer-chendong`。
- 不新增新的共享抽象文件，不把第一批做成总重构。
- 不改变 `review` 是长度唯一正式裁决阶段这一总原则。

## 设计范围

本批次只改四个文件：

- `九州罪证簿/.codex/skills/_shared/context-baseline.md`
- `九州罪证簿/.codex/skills/chapter-draft/SKILL.md`
- `九州罪证簿/.codex/skills/chapter-humanize/SKILL.md`
- `九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md`

## 方案选择

本批采用“定向收口，最小重写”方案。

- 只补缺失契约，不重排整份 skill 文档结构。
- 优先引入对运行行为有直接影响的硬规则。
- 第二批再处理 `review` 结构稳定性、评分/ blocker 对齐、`outline` 风格 skill 开销等问题。

不采用“中度整理”或“契约进一步抽离”的原因：

- 第一批目标是快速降低重复读取和边界漂移，过多重排会把风险放大。
- 现在抽离新契约层会额外引入维护成本，不符合本批的克制原则。

## 详细设计

### 1. 共享防重读契约

修改文件：`_shared/context-baseline.md`

新增或改写后的共享读取规则应明确以下语义：

- 单章完整 pipeline 内，`planning/` 与 `summaries/` 共享文件视为稳定输入。
- 任一共享文件一旦作为“整文件输入”读取过一次，后续任何 stage 都不得再次整文件重读。
- 后续只允许按章节标题、角色名、条目名、字段名进行定点局部回查。
- `summary` 阶段即便会对 `summaries/` 写回增量内容，也不反向触发上游共享基线重读。
- 若是用户重新发起一个新任务、换章运行或脱离当前 pipeline 重新开始，视为新的 invocation，不受本条“单章内只整读一次”的约束。

这条规则会直接绑定现有“同章复用”和“共享写前清单”语义，使单章流水线在默认情况下采取：

`单次整读 -> 多阶段复用 -> 定点回查 -> summary 收尾`

而不是：

`每进一个 stage 就重新整读长文件`

### 2. 长度边界与反循环契约

修改文件：`chapter-draft/SKILL.md`、`chapter-humanize/SKILL.md`

#### `chapter-draft` 的新增约束

- 不得运行 `wc`、`awk`、Python 长度脚本等正式字数统计命令。
- 允许在落盘前基于篇幅体感做一次内存内调整，但该估算不得被当作门禁、失败条件或开启写后循环的理由。
- 不得因为“疑似偏长 / 偏短”在 `review` 前新增 `versionX+1-raw.md`。
- 不得因为长度问题对同一份 `raw` 进行写后多轮自校循环。
- 若正文在落盘前仍疑似偏离目标区间，只能保留为当前版进入 `humanize` / `review`，正式裁决继续归 `chapter-review`。

#### `chapter-humanize` 的新增约束

- 延续“不得运行正式字数统计工具”的规则。
- 明确 `humanize` 只做修辞与去 AI 味，不为贴近目标区间而补剧情、删结构、扩解释、压场景。
- 即使模型主观感觉长度偏差明显，也不得把该判断变成回写 `anti` 的结构性修改理由。
- 长度的唯一正式裁决仍然只由 `chapter-review` 基于 `versionX-anti.md` 完成。

这部分设计的目标不是让 `draft` 完全失去长度感知，而是把它限制在“一次性的写前内存判断”，同时堵住：

- 正式计数字数
- 长度抢跑门禁
- 因长度问题引发的写后循环
- `review` 前提早开下一版

### 3. `preset / effort / timeout_ms` 语义

修改文件：`chapter-pipeline/SKILL.md`

#### 全局语义

`effort` 的全局含义定义为：

- `low`：只执行该阶段必要动作，不额外展开，不做额外复核。
- `medium`：按该阶段既有规则完整执行，是默认标准流程。
- `high`：在不增加额外落盘、不增加整文件回读的前提下，多做一次“阶段关键风险”的内存内复核。

`timeout_ms` 的全局含义定义为：

- 仅表示该阶段运行预算或调度提示。
- 不承载质量语义。
- 不得因为 `timeout_ms` 较低就跳过 canonical 步骤、弱化门禁、降低评审标准或改变停机条件。

#### 少量 stage-specific 例外

只补两条高价值例外，避免文档膨胀：

1. `draft/high`
   - 正文成形后，多做一次内存内复核。
   - 重点检查结构完整性、3-5 个场景节拍是否站住、是否明显失衡或推进不足。
   - 该复核仍不得触发正式字数统计，也不得因为长度问题引发写后循环。

2. `review/high`
   - 在输出前，多复核一次 `hard_blockers`、`decision`、`top_actions` 是否一致。
   - 避免出现 blocker 已命中但修改建议没对准，或 `decision=revise` 但人读版收束不够明确的错位。

不为 `outline`、`humanize`、`summary` 单独补例外条款。它们沿用全局 `effort` 语义和各自 skill 的既有 canonical 规则。

## 预期结果

实施后，第一批将带来三类直接收益：

1. token 成本下降
   - 同章 pipeline 不再反复整读长文件。
   - 共享上下文以“单次整读 + 定点回查”为主。

2. 阶段边界更硬
   - `draft` / `humanize` 不再偷偷接管长度裁决。
   - 长度问题在 `review` 才正式成立为 `length_out_of_range`。

3. `preset` 更可执行
   - `effort` 不再只是装饰参数。
   - `timeout_ms` 不再容易被误读为“可以为了赶时间跳步骤”。

## 风险与控制

### 风险 1：防重读规则过硬，导致局部回查不够用

控制方式：

- 规则只禁止“整文件重读”，不禁止定点局部读取。
- 文案中明确允许按章节标题、角色名、条目名、字段名回查。

### 风险 2：长度禁令被误解成“完全不要顾及篇幅”

控制方式：

- 明确保留一次基于篇幅体感的内存内调整。
- 只禁止正式计数与长度驱动的写后循环。

### 风险 3：`effort` 语义写得过多，反而像第二份阶段手册

控制方式：

- 只定义全局语义。
- 只给 `draft/high` 和 `review/high` 两个高价值例外。

## 验证方式

实施后，验证重点应是行为是否收敛，而不是文案是否变长：

1. 单章 pipeline 从 `outline` 跑到 `summary` 时，共享长文件应只整读一次。
2. `draft` / `humanize` 文案中不再给正式字数统计留下灰区。
3. `pipeline` 明确说明 `high` 会多做什么，`timeout_ms` 不会被解释为质量降级开关。
4. 现有 canonical 输出路径、阶段顺序、`review` 门禁和 `summary` 收尾逻辑保持不变。

## 第二批留待处理项

以下议题明确不在本批实现范围内：

- `chapter-review` 人读版结构进一步模板化
- Hard Blocker 与评分维度的显式映射
- `chapter-outline` 是否保留 `writer-chendong`
- 其他可能的评审一致性优化
