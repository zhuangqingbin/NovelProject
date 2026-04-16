---
name: chapter-pipeline
description: Use when running the full chapter pipeline, resuming at a stage, or using preset-based chapter automation.
---

# 章节流水线总控

## 职责

`chapter-pipeline` 是整章自动化的 canonical 入口，串联 `chapter-outline` → `chapter-draft` → `chapter-humanize` → `chapter-review` → `chapter-summary` 五个阶段。它只编排流程和管理门禁/版本号/确认点/断点续跑/preset，不承载章节业务规则。

## 输入参数

| 参数 | 说明 |
| --- | --- |
| `chapter_id` | 目标章节，如 `ch012` |
| `preset` | 运行预设；未指定时回退到 `default_preset` |
| `from_stage` | 起始阶段：`outline`/`draft`/`humanize`/`review`/`summary` |
| `stop_after` | 终止阶段；只接受阶段名 |
| `auto_approve_stages` | 本次允许跳过确认的阶段名单 |
| `auto_retry_on_revise` | 评审 `revise` 时是否自动重试 |
| `max_review_retries` | 自动重试上限 |
| `notes` | 额外说明 |

- `effort` 与 `timeout_ms` 不是独立顶层参数；它们是各 stage 的运行参数
- 默认值来自所选 `preset` 的 `stages.<stage>` 配置
- 调用方可通过 prompt 显式覆盖对应 stage 的 `effort` / `timeout_ms`，覆盖后仍受下文语义约束

## preset 加载

- 读取 `presets.yaml`，按 `default_preset` → `preset` → prompt 显式参数 三层覆盖
- preset 只存运行参数，不存业务规则；运行参数的执行语义见下文
- 确认策略：`needs_confirm(stage) = confirm_each_stage && stage_not_in(auto_approve_stages)`
- `auto_approve_stages` 只让名单内阶段跳过确认，不影响名单外阶段
- `confirm_each_stage = false` 时所有阶段自动继续

## effort 与 timeout 语义

- `effort=low`：只执行该阶段必要动作，不额外展开，不做额外复核
- `effort=medium`：按该阶段既有规则完整执行，是默认标准流程
- `effort=high`：在不增加额外落盘、不增加整文件回读的前提下，多做一次“阶段关键风险”的内存内复核
- `effort` 只影响阶段内复核深度，不改变 canonical 步骤顺序、确认门禁、自动重试门禁或 `chapter-review` 的判定阈值
- `timeout_ms` 仅表示该阶段运行预算或调度提示，不承载质量语义
- 不得因为 `timeout_ms` 较低就跳过 canonical 步骤、弱化门禁、降低评审标准或改变停机条件

## stage-specific effort 例外

- `draft/high`：正文成形后，多做一次内存内复核；重点检查本阶段既有输出要求是否完整成立，以及是否存在明显结构或推进风险；该复核仍不得触发正式字数统计，也不得因为长度问题引发写后循环
- `review/high`：输出前，多复核一次 `hard_blockers`、`decision`、`top_actions` 是否一致，避免 blocker、结论和修改建议错位

## 状态机

```text
init -> run_outline -> await_outline_confirm -> run_draft -> await_draft_confirm -> run_humanize -> await_humanize_confirm -> run_review -> await_review_confirm -> run_summary -> completed
```

失败进入 `failed`。

- `failed` 只用于前置条件缺失、canonical 文件损坏、环境 / 工具异常或当前 invocation 确实无法继续的情况
- 正文字数偏离目标区间、节奏失衡、结构不稳等质量问题，统一视为 `review` 阶段处理的 `revise` 分支，不在 `draft` / `humanize` 阶段直接映射为顶层 `failed`

- `review = pass`：默认仍停在 `await_review_confirm`；用户明确定稿或 prompt 跳过确认才进 `run_summary`
- `review = revise`：默认停下；`auto_retry_on_revise = true` 且未超限时进入 `prepare_next_version -> run_draft -> run_humanize -> run_review`
- 若外层 runner 显式把 `stop_after = review` 作为分段执行策略，则当前 invocation 应在 `review` 产物落盘后立即停止；不要在同一会话里继续自动进入下一版或继续归档
- 为了支持外层 runner 控制 review 轮次，顶层 `status = stopped` 时允许使用稳定 reason code 区分 `review_revise` 与 `review_pass`
- 当外层 runner 采用“review 单独 invocation、summary 单独 invocation”的拆分策略时，从 `summary` 续跑应只消费现有批准版 `versionX-review.md` 与当前调用参数，不回头重跑 `outline` / `draft` / `humanize` / `review`

## 阶段执行契约

- 每阶段先写 canonical 文件；当前 invocation 内可返回 runtime metadata 作为 handoff
- pipeline 只消费运行参数、canonical 路径与 review 决策字段，不解析正文做流程决策
- 产物路径：outline → `outlines/outline_vN.md` + `outlines/outline_vN-context.md`（两份同批） / draft → `proses/versionX-raw.md` / humanize → `versionX-anti.md` / review → `versionX-review.md` / summary → `summaries/` 各文件与三类 snapshots
- outline 阶段两份文件必须同时产出；只有 outline_vN.md 无 outline_vN-context.md 视为 outline 未完成
- `draft` / `humanize` 阶段即使发现正文可能偏离目标区间，也不单独产出顶层 `failed`；长度正式裁决由 `review` 基于 `versionX-anti.md` 处理
- 跨 invocation 恢复不依赖 outline/raw/anti 文件的额外 metadata；只有 review 的稳定 JSON 作为持久化门禁

## 上下文预算契约

- pipeline 只传递 stage 既有的读取预算，不自行放大共享上下文范围
- `chapter-outline` 阶段按 `_shared/context-baseline.md` §一~§三 读 planning/summaries，并按 §四 落盘 `outlines/outline_vN-context.md` snapshot
- `chapter-draft` / `chapter-review` / `chapter-summary` 阶段只读 snapshot + 本阶段专属产物；**不读 `planning/` 或 `summaries/` 原文件**
- `chapter-humanize` 阶段只读 `versionX-raw.md`；**不读 snapshot、不读 planning、不读 summaries**
- 兼容层：snapshot 不存在时（仅 ch001-ch005），下游阶段回退到按 `_shared/context-baseline.md` §一~§三 读原文件；ch006+ snapshot 必须存在
- `summary` 阶段写回 `rolling-summary.md`、`continuity-dashboard.md`、`stable-facts-dashboard.md`、`chapters_info.tsv` 与三类 snapshots 时，不反向触发上游 stage 扩读或重读
- pipeline 不把新落盘的 `summaries/` 文件当作额外流程状态；阶段门禁仍只看 canonical 路径、显式参数与 review 稳定 JSON

## review 分支

- `pass`：仍需用户批准才进 summary
- `revise`：默认结束；显式 `auto_retry_on_revise` + 未超限时自动下一版
- `length_out_of_range`、节奏失衡、结构不稳等质量问题都属于 `review` 的 `revise` 分支；不是顶层执行失败
- 自动重试只计 review 分支，不计人工重跑
- `review = revise` 后进入下一版时，新的 `draft` 不是自由重写；必须先读取同章上一轮 `versionX-review.md`，并以其中中文评审正文作为改稿主输入，再结合 `Hard Blockers`、`Major Risks`、`Minor Risks`、`top_actions` 与 `previous_review_delta` 开启 `versionX+1-raw.md`
- 若 `review = revise` 且 `auto_retry_on_revise = true`，即使 revise 的首要原因是 `length_out_of_range`，也按正常下一版流程继续：`prepare_next_version -> run_draft -> run_humanize -> run_review`
- 若 `stop_after = review`，则不论 `review = pass` 还是 `review = revise`，都应在当前 `versionX-review.md` 落盘后立刻停止；不要在同一 invocation 内继续 summary，也不要在同一 invocation 内继续下一版
- 若 `stop_after = review`，则当前 `versionX-review.md` 一旦落盘且 `reason` 已确定，必须立即返回顶层 JSON；不得再对当前版或旧版 `versionY-review.md` 做 `tail` / `sed` / `cat` / 整文件回看，也不得回放旧 `revise` 附录或历史 machine-readable JSON
- 评分阈值与判断标准由 `chapter-review` 负责

## 断点续跑

- 可从任一阶段恢复
- 恢复判断只看三类来源：canonical 产物是否存在且匹配、review 稳定 JSON 结论、本次调用显式参数
- 不从隐藏 metadata/文件时间/会话记忆推断批准与继续
- 前置门禁：draft 前须有大纲 / humanize 前须有 raw / review 前须有 anti / summary 前须有 pass 的 review
- 若从 `draft` 开始且同章上一轮 `versionX-review.md` 已存在，则该评审稿属于必读输入；续跑 draft 必须先消化上一轮中文评审结论与修改建议，不能跳过 review 直接另起一版
- 不绕过前置门禁；不把 summary 当脱离 review 的补摘要工具

## 输出 JSON

阶段内 handoff 可用丰富 metadata：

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

顶层最终返回收敛到批处理 runner 的单行合同：

```json
{
  "chapter": "ch012",
  "status": "completed|stopped|failed",
  "rounds": 1,
  "skills": ["chapter-pipeline"],
  "reason": "null or stop/fail reason"
}
```

- 当调用方明确要求把 `review` 和 `summary` 拆成多个 invocation 时，顶层 `reason` 推荐使用稳定机器码：
  - `review_revise`：当前 invocation 停在 `review`，且评审结论为 `revise`
  - `review_pass`：当前 invocation 停在 `review`，且评审结论为 `pass`
  - 其他 stop / fail 原因继续按真实阻塞原因填写
- 顶层 `skills` 字段必须填写本次 invocation 实际调用到的 skill，按实际调用顺序列出；至少包含 `chapter-pipeline`，并补上本次真正执行到的 stage skill；不得写死成固定数组；若某后续 stage 因提前 stop / fail 未真正执行，不得写入 `skills`

不允许把阶段 handoff metadata 直接当顶层返回值。

- 顶层 `status = failed` 不用于承载 `review` 产生的质量问题；质量问题应通过 `review` 产物里的 `decision` / blockers 体现，并按 `auto_retry_on_revise` 决定是否进入下一版。

## 用户调用示例

- `用 standard 跑 ch012，从 outline 开始`
- `用 fast 跑 ch012 到 review 为止`
- `自动写 ch012，跳过 outline,draft,humanize 的确认，到 review 停`
- `从 draft 重跑 ch012，保留已批准大纲`
- `用 deep-review 跑 ch012，review 不过自动重试 2 轮`
- `跑 ch012` → 默认 `preset=standard`、`from_stage=outline`，outline 完成后确认点停下
