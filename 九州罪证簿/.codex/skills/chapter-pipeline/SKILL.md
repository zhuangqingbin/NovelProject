---
name: chapter-pipeline
description: Use when running a full chapter pipeline, resuming a chapter stage, or invoking preset-based chapter automation.
---

# 章节流水线总控

## 职责
`chapter-pipeline` 是整章自动化运行的 canonical 入口，但不替代 `chapter-outline`、`chapter-draft`、`chapter-humanize`、`chapter-review`、`chapter-summary` 的单阶段手动入口。

它负责把五个阶段串成稳定流水线，管理阶段门禁、版本号、确认点、断点续跑与 preset 选择。它只编排流程，不承载章节业务规则，也不直接改写阶段 skill 的写作标准。

## 输入参数
- `chapter_id`：目标章节，例如 `ch012`
- `preset`：运行预设，未显式指定时回退到 `default_preset`
- `from_stage`：从哪个阶段开始执行
- `stop_after`：在哪个阶段暂停
- `auto_approve_stages`：本次调用中允许跳过确认的阶段名单
- `auto_retry_on_revise`：评审为 `revise` 时是否自动重试
- `max_review_retries`：自动重试上限
- `notes`：本次运行的额外说明

## preset 加载与覆盖优先级
- 读取 `.codex/skills/chapter-pipeline/presets.yaml`
- 先解析 `default_preset`
- 再解析 `preset`
- 最后应用 prompt 显式参数覆盖
- 覆盖优先级固定为：prompt 显式参数 > preset 配置 > `default_preset`
- preset 只允许保存运行参数，不允许保存业务规则
- `confirm_each_stage` 只提供该 preset 的默认确认策略，`auto_approve_stages` 只对本次调用中点名的阶段生效
- 对任一阶段，最终是否等待确认按这个公式判断：`needs_confirm(stage) = confirm_each_stage && stage_not_in(auto_approve_stages)`
- 因此，`auto_approve_stages` 只会让名单内阶段跳过确认，不会把名单外阶段也一起跳过；这就是 partial-skip 的唯一规则
- 当 `confirm_each_stage = false` 时，所有阶段都默认自动继续，`auto_approve_stages` 不再额外改变行为

## 状态机
固定状态链如下：

```text
init -> run_outline -> await_outline_confirm -> run_draft -> await_draft_confirm -> run_humanize -> await_humanize_confirm -> run_review -> await_review_confirm -> run_summary -> completed
```

失败时进入 `failed`。

- `review = pass` 时，默认仍停在 `await_review_confirm`
- 只有用户明确要求定稿，或 prompt 明确跳过确认，才进入 `run_summary`
- `review = revise` 时，默认停下
- 只有 `auto_retry_on_revise = true` 且未超过 `max_review_retries`，才进入下一轮
- 下一轮按 `prepare_next_version -> run_draft -> run_humanize -> run_review` 继续

## 阶段执行契约
- 每个阶段都必须先写自己的 canonical 文件，再返回 metadata
- `chapter-pipeline` 只消费 metadata 和文件路径，不解析正文本体来做流程决策
- `outline` 输出 `manuscript/chapters/chXXX/outlines/outline_vN.md`
- `draft` 输出 `manuscript/chapters/chXXX/proses/versionX-raw.md`
- `humanize` 输出 `manuscript/chapters/chXXX/proses/versionX-anti.md`
- `review` 输出 `manuscript/chapters/chXXX/proses/versionX-review.md`
- `summary` 输出 `summaries/rolling-summary.md`、`summaries/continuity-dashboard.md`、`summaries/stable-facts-dashboard.md`、`summaries/chapters_info.tsv` 与对应 snapshot
- 业务事实主要留在文件里，流程决策主要留在 metadata 里

## review 分支规则
- `decision = pass` 时，仍需用户明确批准定稿，才能进入 `summary`
- `decision = revise` 时，默认结束本轮并等待处理
- 只有显式开启 `auto_retry_on_revise`，且未超出 `max_review_retries`，才允许自动进入下一版
- 自动重试只计算 review 分支，不把人工重跑当作自动次数
- review 的评分阈值与判断标准仍由 `chapter-review` 自己负责

## 断点续跑
- 可以从 `outline`、`draft`、`humanize`、`review`、`summary` 任一阶段恢复
- 断点续跑不依赖额外的持久化状态文件；跨 invocation 的恢复判断只看三类来源：目标产物是否存在且路径匹配、产物内记录的阶段 metadata、以及本次调用显式给出的 `from_stage` / `stop_after` / `auto_approve_stages` / `auto_retry_on_revise` / `max_review_retries` / 用户继续执行指令
- 其中，批准状态的唯一来源是对应 canonical 产物里的阶段 metadata 加上本次调用的显式继续指令；不会从会话记忆、文件修改时间或额外状态文件推断批准结果
- 评审通过后的“是否继续归档”不靠会话记忆推断，必须由 `review` 产物里的 metadata 和当前调用的显式继续指令共同决定
- 从 `draft` 开始前，必须存在已批准的大纲产物，且该大纲文件的 metadata 能表明它已经被批准用于起草
- 从 `humanize` 开始前，必须存在指定的 `raw` 产物，且其 metadata 能指向目标草稿版本
- 从 `review` 开始前，必须存在指定的 `anti` 产物，且其 metadata 能指向目标原稿版本
- 从 `summary` 开始前，必须存在 `pass` 的 `review` 产物；如果当前调用没有显式继续归档或等价的自动确认参数，则必须停在 `await_review_confirm`
- 断点续跑只重用已有 canonical 产物，不绕过前置门禁
- 不允许把 `summary` 当作脱离 `review` 的补摘要工具

## 输出 JSON
最小返回应保持下面这个结构：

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

## 用户调用示例
- `用 standard 跑 ch012，从 outline 开始`
- `用 fast 跑 ch012 到 review 为止`
- `自动写 ch012，跳过 outline,draft,humanize 的确认，到 review 停`
- `从 draft 重跑 ch012，保留已批准大纲`
- `用 deep-review 跑 ch012，review 不过自动重试 2 轮`
- `跑 ch012` 默认等价于 `preset = standard`、`from_stage = outline`、`stop_after = await_outline_confirm`，且不跳过确认、不自动重试
