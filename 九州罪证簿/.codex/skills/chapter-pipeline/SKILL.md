---
name: chapter-pipeline
description: Use when looking up chapter-stage contracts (产物路径、版本语义、JSON schema、revise 链、session 拓扑) or when manually triggering a single stage inside a Codex session. Multi-chapter batching is owned by `scripts/run_chapters_core.sh`, not this SKILL.
---

# 章节流水线阶段契约

本 SKILL **不再承载批处理编排**。外层 runner `scripts/run_chapters_core.sh` 负责：
- 阶段状态机（outline → draft → humanize → review → summary）
- 版本号管理（`outline_v1` 固定；`versionN` 随 revise 递增）
- revise 重试上限（`--max-review-retries`）
- 每阶段独立的 `model` / `effort` 配置
- session 拓扑（主 session 复用；humanize 沙盒）
- token / 时长统计与报告

本文件只定义各阶段之间的契约，供：
- 外层 runner 查契约
- Codex 会话里人工触发某阶段时（例："帮我重跑 ch012 的 review"）
- 人工排障时回查产物路径与 JSON schema

## 五阶段

| 阶段 | SKILL | 输入 | 产物 | 版本号 |
|------|-------|------|------|--------|
| outline | `.codex/skills/chapter-outline/SKILL.md` + `read-protocol.md` | `planning/` + `summaries/`（按 segment-map 白名单） | `outlines/outline_v1.md` + `outlines/outline_v1-context.md` | 固定 v1 |
| draft | `.codex/skills/chapter-draft/SKILL.md` | `outline_v1.md` + `outline_v1-context.md`（snapshot）；revise 时额外读上一版 `versionN-1-review.md` | `proses/versionN-raw.md` | v1, v2, ... |
| humanize | `.codex/skills/chapter-humanize/SKILL.md` | `versionN-raw.md`（唯一输入） | `proses/versionN-anti.md` | 跟随 draft |
| review | `.codex/skills/chapter-review/SKILL.md` + `.codex/skills/_shared/review-schema.md` | `versionN-anti.md` + `outline_v1-context.md`；revise 时额外读 `versionN-1-review.md` | `proses/versionN-review.md`（含单块 stable JSON） | 跟随 draft |
| summary | `.codex/skills/chapter-summary/SKILL.md` | 批准版 `versionN-review.md` + `versionN-anti.md` + 现有 `summaries/` 三件套 | 5 份（apply_patch）：`rolling-summary.md`、`continuity-dashboard.md`、`stable-facts-dashboard.md`、`chapters_info.tsv`、`manuscript/chapters/chXXX.md`；外加 `../scripts/archive_chapter.sh . chXXX` 生成 3 份 snapshot | 匹配批准版 |

## 版本号语义

- `outline_v1` 对一章稳定；外层 runner 不会自动再跑 outline v2。人工重新 outline 时显式删除 `outlines/` 再触发。
- `versionN-raw` / `versionN-anti` / `versionN-review` 三件套必须同版本号共存：
  - `N = 1` 首轮
  - `N = N + 1` 当 review 给出 `decision=revise` 且外层 runner 未达重试上限时
- 同章同版本不得重写：一旦 `versionN-review.md` 落盘且 decision 确定，该版本冻结。

## 每阶段 JSON 合同（stage 输出的最终 JSON）

每阶段 invocation 的最后一行必须是**单行 JSON**，不加任何额外解释或附录。schema：

```json
// outline
{"chapter":"chNNN","stage":"outline","status":"completed|failed","version":"v1","reason":"null 或失败原因"}

// draft
{"chapter":"chNNN","stage":"draft","status":"completed|failed","version":"vN","reason":"null 或失败原因"}

// humanize
{"chapter":"chNNN","stage":"humanize","status":"completed|failed","version":"vN","reason":"null 或失败原因"}

// review（decision 决定 revise 链走向）
{"chapter":"chNNN","stage":"review","status":"completed|failed","version":"vN","decision":"pass|revise","article_score":N,"threshold":N,"hard_blockers_total":N,"reason":"null 或失败原因"}

// summary
{"chapter":"chNNN","stage":"summary","status":"completed|failed","version":"vN","archived":true|false,"reason":"null 或失败原因"}
```

`status="failed"` 含义：本阶段前置不满足、canonical 产物损坏、约束违反（如 humanize 越读）、或本阶段规则上确实无法继续。**质量问题（字数偏离、节奏不稳、结构问题）不映射为 `failed`；它们属于 review 的 `decision=revise` 分支。**

## Revise 链

**`status` 优先于 `decision`**。runner 看到 `status != "completed"` 就立即终止整章，**不会**进入 revise 循环——`decision` 字段在本阶段失败时不可信（例：`snapshot_gate` 漂移或 `chapter_context_missing` 时 review 阶段会落 `status=failed` + `decision=revise`，runner 必须认前者）。

```
status != "completed"
  → 整章立即 failed（reason=<stage>_v<N>_failed）；不进下一版本、不进 summary
status == "completed" + decision == "pass"
  → 外层 runner 进入 summary 阶段（使用当前 versionN）
status == "completed" + decision == "revise"
  → 外层 runner 检查重试上限
    未达上限 → versionN+1：draft → humanize → review
    已达上限 → 整章 failed（reason=review_retry_limit_reached）
status == "completed" + decision ∉ {pass, revise}
  → 整章 failed（reason=review_decision_unexpected:<value>）
```

## Gate 硬契约

`_shared/snapshot_gate.sh` 是 draft / review / summary **每阶段的第一条 shell 调用**（outline 自己产 L3，不过门禁）。Gate 参数 `<chapter_id> <version>`：

- `<version>` 是 **prose version**（v1 / v2 / …，随 revise 递增），仅用于日志/自检
- **不用来拼 outline context 路径** —— outline 固定 v1，gate 内部硬编码读 `outlines/outline_v1-context.md`
- 若 gate 非 0 退出，本阶段 JSON `status=failed`、`reason=gate_fail:<detail>`，整章按上一节 "status 优先" 规则终止

同章 revise 进入下一版 draft 时：
- **必读**上一版 `versionN-1-review.md`
- 中文评审正文 + stable JSON 的 `hard_blockers` / `major_risks` / `minor_risks` / `top_actions` / `previous_review_delta` **全部**落实到 `versionN-raw.md`
- 不得把 `revise` 当成自由重写

## Session 拓扑（外层 runner 负责，各阶段需要感知）

```
[main session: codex exec new ... → resume chain]
  outline → draft → review → summary
    │       │       │        │
    │       │       │        └─ resumed，batch memory 可复用
    │       │       └─ resumed，outline + draft 推理仍在
    │       └─ resumed，outline 产物仍在内存
    └─ new session，首阶段

[humanize sandbox: codex exec new ... → 丢弃 session]
  只读 versionN-raw.md；无前置阶段记忆；
  SKILL 明令禁读 planning / summaries / outlines / 其他章节产物 / ../ 跨目录
```

**各阶段 prompt 内的读取硬纪律与 session 拓扑强相关**：
- outline：主 session 首阶段；按 read-protocol 读 planning/summaries
- draft / review / summary：resume 主 session；**禁止重复整读 snapshot / planning 长文件**；仅允许定点 `rg` 定位具体条目
- humanize：独立 session；禁读除 `versionN-raw.md` 之外的任何文件

## 手动触发示例（在 Codex 会话里）

用户口头："跑 ch012 的 outline"
→ 调用 `chapter-outline` SKILL，按 read-protocol 读 planning，落两份 v1 产物，输出 outline JSON。

用户口头："给 ch012 已批准的 v2 做归档"
→ 调用 `chapter-summary` SKILL，读 `version2-review.md` + `version2-anti.md`，apply_patch 5 份 + `../scripts/archive_chapter.sh . ch012`。

用户口头："重做 ch012 的 humanize"
→ 注意：humanize 设计为沙盒。人工重做时请**开新会话/context**，不要在主会话里顺手改；否则会让 review 误判 draft 推理。

## 跨 invocation 产物继承

当 runner 拆成多次 invocation 时：
- 各 invocation 只消费 canonical 文件 + 上一阶段 review 稳定 JSON + 本次调用参数
- 不从隐藏 metadata / 文件时间戳 / 会话记忆推断批准
- 外层 runner 控制 session 复用；SKILL 侧不要假设"前一阶段一定在同一 session 内完成"，只保证"前置产物已在磁盘落定"

## 失败分类

| 失败类型 | 归属 | 举例 |
|---------|------|------|
| outline snapshot 缺失 / segment-map 越界未自曝 | 阶段 failed | outline 阶段 |
| humanize 读了 planning / 跨 ../ | 阶段 failed（自证违规路径） | humanize 阶段 |
| review JSON 字段缺失 / hard_blockers_total 与数组长度不符 | 阶段 failed | review 阶段 |
| summary archive_chapter.sh 非零退出 | 阶段 failed | summary 阶段 |
| review decision=revise 超过重试上限 | 整章 failed，不是阶段 failed | 外层 runner |
| 字数偏离目标区间 / 节奏失衡 / 结构问题 | 不是 failed，由 review 的 revise 分支处理 | review 阶段 |
