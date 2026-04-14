# 《九州罪证簿》章节流水线重构设计稿

日期：2026-04-14

## 目标

本稿定义《九州罪证簿》章节生产流程的重构方案，把当前隐含在单个大 skill 内的多阶段流程，拆成五个显式阶段 skill，并由一个总控 skill 串行编排。

本轮目标：

- 把现有章节流程拆成可替换、可观察、可断点续跑的阶段化结构
- 保留当前 canonical 文件体系与章节 version 纪律
- 让每个阶段都能独立配置运行参数，但不把业务规则散落到 preset
- 让 `v1` 先在单一主 session 内稳定运行，同时为未来把 `draft / review` 升级成独立 sub-agent 预留接口

---

## 问题定义

当前的章节生产链路虽然已经有清晰的业务顺序：

- 大纲
- 正文原稿
- 去 AI
- 评审
- 摘要与连续性更新

但这些环节目前主要隐含在以下 skill 内：

- [chapter-writer](/Users/qingbin.zhuang/Personal/NovelProject/九州罪证簿/.codex/skills/chapter-writer/SKILL.md)
- [chapter-review](/Users/qingbin.zhuang/Personal/NovelProject/九州罪证簿/.codex/skills/chapter-review/SKILL.md)
- [summary-updater](/Users/qingbin.zhuang/Personal/NovelProject/九州罪证簿/.codex/skills/summary-updater/SKILL.md)

这种写法对人工单次调用是成立的，但有四个明显问题：

1. 阶段边界不够显式，导致调整某一段 prompt 或规则时，容易波及整条链路
2. 无法在阶段级别单独配置 `effort / timeout / retry / confirm`
3. 自动化编排时，难以稳定判断当前停在哪一步、下一步该做什么
4. 想保留未来 sub-agent 升级空间时，现有结构缺少稳定 handoff 契约

一句话总结：

**当前的问题不是章节流程不存在，而是它还没有被显式建模成可编排的流水线。**

---

## 采用方案

采用“`5 个阶段 skill + 1 个总控 skill`”的方案，并明确分两层理解：

- `skill` 是阶段能力定义
- `session` 是运行容器

`v1` 不做五个长期独立 sub-agent 接力，不做全链路并发。  
`v1` 采用 **一个主 session 串行调度五个阶段 skill**。

原因：

- 章节生产本身是强顺序依赖，不适合追求形式上的并行
- 单 session 更容易复用共享上下文，减少重复读取 `planning/`、`summaries/` 和角色卡
- 先把阶段契约做稳，比先把运行时切成多个 agent 更重要

不采用“全 sub-agent 流水线”，原因如下：

- 上下文重复读取成本更高
- handoff 损耗更大
- 调试复杂度明显上升
- 很容易先得到一个更慢、更贵、更脆的系统

本稿的策略是：

- **先完成流程工程化**
- **再保留执行器升级点**

---

## 命名与目录

### 新的 skill 命名

- `chapter-outline`
- `chapter-draft`
- `chapter-humanize`
- `chapter-review`
- `chapter-summary`
- `chapter-pipeline`

### 角色定义

- `chapter-outline`：只负责章节大纲
- `chapter-draft`：只负责正文发布稿
- `chapter-humanize`：只负责去 AI 清洗
- `chapter-review`：只负责评审、打分与判定
- `chapter-summary`：只负责定稿后更新 `summaries/`
- `chapter-pipeline`：自动多阶段入口，负责阶段调度、门禁、版本号、断点续跑和 preset 读取

补充约束：

- `chapter-pipeline` 是整章自动化运行的 canonical 入口
- 五个阶段 skill 仍允许在用户明确指定单阶段任务时直接调用
- `chapter-pipeline` 不替代单阶段 skill 的手动入口，只替代旧的“大而全”章节写作入口

### 目录约定

新增目录：

- `.codex/skills/chapter-outline/`
- `.codex/skills/chapter-draft/`
- `.codex/skills/chapter-humanize/`
- `.codex/skills/chapter-summary/`
- `.codex/skills/chapter-pipeline/`

保留并改造：

- `.codex/skills/chapter-review/`

退场：

- `.codex/skills/chapter-writer/`
- `.codex/skills/summary-updater/`

这里的“退场”指它们不再作为 canonical 入口。若迁移期短暂保留旧文件，也只允许作为重构素材，不再通过 `AGENTS.md` 路由给用户。

---

## 总体架构

### 流程图

固定流程：

`chapter-outline -> chapter-draft -> chapter-humanize -> chapter-review -> chapter-summary`

总控：

`chapter-pipeline`

### 运行方式

- `chapter-pipeline` 在单一主 session 中顺序执行五个阶段
- 每个阶段先写出自己的 canonical 文件，再决定是否进入下一步
- 每个阶段默认都停下来等待人工确认
- 只有当 prompt 或运行参数显式开启跳过确认时，才允许自动继续
- `chapter-review` 若判定 `revise`，默认停下；只有显式开启自动重试时，才允许启动下一版

### 执行器抽象

`chapter-pipeline` 内部不要把阶段执行写死成“在当前会话直接完成”。必须抽象成统一执行接口：

```text
run_stage(stage_name, stage_config, inputs) -> stage_result
```

这条约束的目的不是现在就上 sub-agent，而是保证未来要把 `draft / review` 换成独立执行器时，不需要重写五个 skill 的业务边界。

---

## 配置文件与 Preset

### 配置文件位置

`chapter-pipeline` 读取：

- `.codex/skills/chapter-pipeline/presets.yaml`

### 设计原则

- 单文件
- 多 preset
- 只管运行参数
- 不承载业务规则

推荐结构：

```yaml
version: 1
default_preset: standard

presets:
  fast:
    pipeline:
      confirm_each_stage: true
      auto_retry_on_revise: false
      max_review_retries: 0
    stages:
      outline:
        effort: low
        timeout_ms: 60000
      draft:
        effort: medium
        timeout_ms: 180000
      humanize:
        effort: low
        timeout_ms: 90000
      review:
        effort: medium
        timeout_ms: 120000
      summary:
        effort: low
        timeout_ms: 60000

  standard:
    pipeline:
      confirm_each_stage: true
      auto_retry_on_revise: false
      max_review_retries: 0
    stages:
      outline:
        effort: medium
        timeout_ms: 90000
      draft:
        effort: high
        timeout_ms: 240000
      humanize:
        effort: medium
        timeout_ms: 120000
      review:
        effort: high
        timeout_ms: 180000
      summary:
        effort: medium
        timeout_ms: 90000

  deep-review:
    pipeline:
      confirm_each_stage: true
      auto_retry_on_revise: true
      max_review_retries: 2
    stages:
      outline:
        effort: medium
        timeout_ms: 90000
      draft:
        effort: high
        timeout_ms: 300000
      humanize:
        effort: medium
        timeout_ms: 120000
      review:
        effort: high
        timeout_ms: 240000
      summary:
        effort: medium
        timeout_ms: 90000
```

### 允许进入 preset 的参数

- `effort`
- `timeout_ms`
- `confirm_each_stage`
- `auto_retry_on_revise`
- `max_review_retries`

### 不允许进入 preset 的内容

- review 评分阈值
- 章节字数规则
- 是否跳过 `chapter-humanize`
- 评分 rubric
- `summaries/` 的写法和字段结构
- 正文风格与项目设定红线

这些内容继续留在各自 `SKILL.md` 中，保持“运行参数”和“业务规则”分离。

### 配置覆盖优先级

1. prompt 显式参数
2. preset 配置
3. `default_preset`

---

## 五个阶段 Skill 的输入输出契约

### 一、`chapter-outline`

输入：

- `chapter_id`
- 用户意图：新写 / 续写 / 重做大纲
- 共享基线
- 必要的 `planning/`
- 必要角色卡
- 上一章尾段
- 可选用户补充要求

输出：

- canonical 文件：
  - `manuscript/chapters/chXXX/outlines/outline_vN.md`
- 结构化 metadata：
  - `chapter_id`
  - `outline_version`
  - `outline_path`
  - `status`
  - `next_action`

门禁：

- 未经用户确认，不进入 `chapter-draft`

### 二、`chapter-draft`

输入：

- `chapter_id`
- 已批准的 `outline_vN.md`
- 共享基线
- 必要角色卡
- 上一章尾段
- 可选本轮修改意见

输出：

- canonical 文件：
  - `manuscript/chapters/chXXX/proses/versionX-raw.md`
- 结构化 metadata：
  - `chapter_id`
  - `draft_version`
  - `raw_path`
  - `based_on_outline`
  - `status`
  - `next_action`

门禁：

- 必须已经存在批准版大纲
- 未经用户确认，不进入 `chapter-humanize`

### 三、`chapter-humanize`

输入：

- `chapter_id`
- `versionX-raw.md`

输出：

- canonical 文件：
  - `manuscript/chapters/chXXX/proses/versionX-anti.md`
- 结构化 metadata：
  - `chapter_id`
  - `draft_version`
  - `anti_path`
  - `source_raw_path`
  - `status`
  - `next_action`

门禁：

- 只允许处理 `raw`
- 不得补剧情、补设定、补场景
- 未经用户确认，不进入 `chapter-review`

### 四、`chapter-review`

输入：

- `chapter_id`
- `versionX-anti.md`
- 最新 `outline_vN.md`
- 上一章尾段
- 共享基线
- 默认阈值

输出：

- canonical 文件：
  - `manuscript/chapters/chXXX/proses/versionX-review.md`
- 结构化 metadata：
  - `chapter_id`
  - `draft_version`
  - `review_path`
  - `decision`
  - `hard_blockers`
  - `article_score`
  - `status`
  - `next_action`

门禁：

- `decision = pass` 时，仍需用户明确批准定稿，才允许进入 `chapter-summary`
- `decision = revise` 时：
  - 默认停下等待
  - 只有显式开启 `auto_retry_on_revise`，才允许进入下一版

### 五、`chapter-summary`

输入：

- `chapter_id`
- 已批准的 `versionX-review.md`

输出：

- canonical 文件：
  - `summaries/rolling-summary.md`
  - `summaries/continuity-dashboard.md`
  - `summaries/stable-facts-dashboard.md`
  - `summaries/chapters_info.tsv`
  - 对应 snapshot 文件
- 结构化 metadata：
  - `chapter_id`
  - `approved_version`
  - `updated_files`
  - `status`
  - `next_action`

门禁：

- 只接受 `decision = pass` 且用户明确批准定稿的评审稿
- 不处理未批准草稿

### 契约原则

- 每个阶段 skill 都必须自己写 canonical 文件
- 每个阶段 skill 都必须同时返回最小结构化 metadata
- `chapter-pipeline` 只消费 metadata 和文件路径，不解析正文本体来做流程决策
- 业务事实主要留在文件里，流程决策主要留在 metadata 里

推荐最小 schema：

```json
{
  "chapter_id": "ch012",
  "stage": "review",
  "status": "success",
  "output_path": "manuscript/chapters/ch012/proses/version1-review.md",
  "version": "version1",
  "decision": "pass",
  "next_action": "await_user_confirm"
}
```

---

## `chapter-pipeline` 状态机

建议状态链固定为：

- `init`
- `run_outline`
- `await_outline_confirm`
- `run_draft`
- `await_draft_confirm`
- `run_humanize`
- `await_humanize_confirm`
- `run_review`
- `await_review_confirm`
- `run_summary`
- `completed`
- `failed`

### `review = pass`

- 默认仍停下
- 只有用户明确说“定稿 / 继续归档”，或 prompt 明确跳过该确认，才进入 `run_summary`

### `review = revise`

- 默认停下
- 若 `auto_retry_on_revise = true` 且未超过 `max_review_retries`
- 自动进入：
  - `prepare_next_version`
  - `run_draft(versionX+1)`
  - `run_humanize(versionX+1)`
  - `run_review(versionX+1)`

### 强门禁

- 没有批准版 `outline`，不得进入 `draft`
- 没有 `raw`，不得进入 `humanize`
- 没有 `anti`，不得进入 `review`
- 没有 `review.pass + 用户批准定稿`，不得进入 `summary`

---

## 断点续跑

`chapter-pipeline` 需要支持从指定阶段恢复，但不能绕过前置门禁。

允许：

- 从 `outline` 开始
- 从 `draft` 开始，但必须存在批准版 `outline`
- 从 `humanize` 开始，但必须存在指定 `raw`
- 从 `review` 开始，但必须存在指定 `anti`
- 从 `summary` 开始，但必须存在 `pass` 的 `review` 且用户明确批准定稿

不允许：

- 没有前置产物时强行跳阶段
- 把 `summary` 当作脱离 `review` 的补摘要工具

---

## 用户调用方式

### 最小参数集合

- `chapter_id`
- `preset`
- `from_stage`
- `stop_after`
- `auto_approve_stages`
- `auto_retry_on_revise`
- `max_review_retries`
- `notes`

### 参数含义

- `chapter_id`：目标章节
- `preset`：运行参数集
- `from_stage`：从哪个阶段开始
- `stop_after`：在哪个阶段结束
- `auto_approve_stages`：跳过哪些阶段确认
- `auto_retry_on_revise`：评审不过时是否自动重试
- `max_review_retries`：自动重试上限
- `notes`：本次额外要求

### 自然语言调用示例

- “用 `standard` 跑 `ch012`，从 `outline` 开始”
- “用 `fast` 跑 `ch012` 到 `review` 为止”
- “自动写 `ch012`，跳过 `outline,draft,humanize` 的确认，到 `review` 停”
- “从 `draft` 重跑 `ch012`，保留已批准大纲”
- “用 `deep-review` 跑 `ch012`，review 不过自动重试 2 轮”

### 用户任务路由

重构完成后，路由建议如下：

- “写第 X 章大纲 / 重做大纲” -> `chapter-outline`
- “写第 X 章正文草稿 / 续写草稿” -> `chapter-draft`
- “去 AI / 清洗这一版正文” -> `chapter-humanize`
- “审这一章 / 打分 / 过稿判断” -> `chapter-review`
- “更新摘要 / 更新连续性” -> `chapter-summary`
- “自动跑一章 / 跑流水线 / 用 preset 跑 chXXX” -> `chapter-pipeline`

### 默认行为

当用户只说：

- “跑 ch012”

默认解释为：

- `preset = standard`
- `from_stage = outline`
- `stop_after = await_outline_confirm`
- 不跳过任何确认
- 不自动重试

这套默认值最保守，也最符合本项目当前“每个节点都需确认”的协作习惯。

---

## 迁移策略

本次迁移按“一次切换”执行，而不是新旧双轨长期并存。

### 迁移目标

- `AGENTS.md` 的章节路由切换到五段式新流程
- `chapter-writer` 退场
- `summary-updater` 退场
- `chapter-review` 保留名称，但职责收敛为单阶段 skill

### 推荐顺序

1. 新建五个 skill 目录与 `chapter-pipeline`
2. 抽取并下沉现有 `chapter-writer` 中的：
   - 大纲逻辑到 `chapter-outline`
   - 草稿逻辑到 `chapter-draft`
   - 去 AI 逻辑到 `chapter-humanize`
3. 将现有 `chapter-review` 收敛为纯评审阶段
4. 将现有 `summary-updater` 改写为 `chapter-summary`
5. 更新本书 `AGENTS.md` 的任务路由
6. 用一章样本验证完整流水线
7. 移除旧入口的对外描述

### 迁移期间必须保持不变的内容

- `outline_vN.md`、`versionX-raw.md`、`versionX-anti.md`、`versionX-review.md` 的命名纪律
- 定稿章节正文仍落在 `manuscript/chapters/chXXX.md`
- `summaries/` 输出字段与 canonical 文件集合不变
- `planning/` 仍是事实性稳定层最高基准

---

## 非目标

本稿明确不处理以下事项：

- 不在 `v1` 就实现五个独立 sub-agent 长链路接力
- 不在 preset 中放业务规则
- 不改本书已有世界观、角色、修行、评审标准本身
- 不改变现有章节 canonical 文件体系
- 不把 `chapter-summary` 扩成直接修改 `planning/` 的入口

---

## 风险与应对

### 风险一：阶段拆分后，上下文传递断裂

应对：

- 共享基线读取纪律保留
- `chapter-pipeline` 只以文件与 metadata 做 handoff
- 阶段间不凭记忆续写，不用隐形会话状态替代显式产物

### 风险二：preset 逐渐膨胀成第二套 prompt 系统

应对：

- preset 只允许运行参数
- 业务规则继续归属各阶段 `SKILL.md`

### 风险三：自动重试造成 version 失控

应对：

- 只允许 `review = revise` 时进入下一版
- `max_review_retries` 明确限制自动重试上限
- raw 自校阶段不允许滥增 version

### 风险四：`chapter-summary` 被误解为只写摘要

应对：

- 在 `chapter-summary/SKILL.md` 中把职责写死为：
  - `rolling-summary`
  - `continuity-dashboard`
  - `stable-facts-dashboard`
  - `chapters_info.tsv`
  - snapshots

---

## 定稿结论

本设计采用的不是“先做多 agent”，而是“先做稳定流水线，再预留多 agent 执行器”。

`v1` 的唯一推荐落地方式是：

- `5 个阶段 skill`
- `1 个 chapter-pipeline`
- `1 个主 session 串行调度`
- `每步落盘`
- `每步默认确认`

未来如果需要升级成部分 sub-agent，只替换 `chapter-pipeline` 的阶段执行器，不推翻五个阶段 skill 的边界和契约。
