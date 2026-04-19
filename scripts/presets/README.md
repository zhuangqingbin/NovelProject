# Preset Models And Effort Guide

更新时间：2026-04-18

这份说明只覆盖 `run_chapters_core.sh` 这套章节流水线真正会用到的文本模型与 effort。
不覆盖音频、图像、实时、搜索、deep-research、Bedrock/Vertex 专用 ID。

## Preset Contract

每个 preset 都必须把下面 16 个键全部写出来，且建议按这个顺序排：

```conf
OUTLINE_CLI=
OUTLINE_MODEL=
OUTLINE_EFFORT=

DRAFT_CLI=
DRAFT_MODEL=
DRAFT_EFFORT=

HUMANIZE_CLI=
HUMANIZE_MODEL=
HUMANIZE_EFFORT=

REVIEW_CLI=
REVIEW_MODEL=
REVIEW_EFFORT=

SUMMARY_CLI=
SUMMARY_MODEL=
SUMMARY_EFFORT=

MAX_REVIEW_RETRIES=
```

规则：

- 没有全局 `CLI`。
- 没有 stage 之间的继承。
- 想用 provider 默认模型时，也要显式写 `STAGE_MODEL=""`。
- 缺任一键，runner 直接报错。

## Stage Semantics

- `outline`：结构判断、上下文读取纪律、章节功能定位。
- `draft`：长篇中文正文生成，最吃持续表达和人物声音。
- `humanize`：局部重写、去 AI 味、句式自然化。
- `review`：硬冲突、节奏、人物、案件推进、评分与 blocker 判定。
- `summary`：信息抽取、dashboard 增量维护、低风险编辑。

## Effort Reference

### Codex / OpenAI

runner 当前对 `codex` stage 放行：

- `none`
- `low`
- `medium`
- `high`
- `xhigh`

使用建议：

- `none`：只适合非常稳定、非常模板化的抽取或搬运型任务。对这条章节流水线通常不推荐。
- `low`：适合 `humanize`、`summary`，或 smoke run。
- `medium`：适合成本敏感的 `outline`、普通 `draft`。
- `high`：适合正式 `outline`、正式 `review`、难章 `draft`。
- `xhigh`：只在 review 难度高、长线冲突多、或重大改稿前使用。

注意：

- OpenAI 官方对 `gpt-5.4` / `gpt-5.2` 这类 frontier 模型明确列出 `none|low|medium|high|xhigh`。
- 一些 Codex 优化模型页面只明确写了 `low|medium|high|xhigh`。所以 `none` 是否能用，最终仍取决于具体模型后端。

### Claude

runner 当前对 `claude` stage 放行：

- `low`
- `medium`
- `high`
- `xhigh`
- `max`

官方支持差异：

- `claude-opus-4-7`：`low|medium|high|xhigh|max`
- `claude-opus-4-6`、`claude-sonnet-4-6`：`low|medium|high|max`
- `claude-haiku-4-5`：官方模型总览写的是无 adaptive thinking；不建议在本流水线里给它承担高推理 stage

使用建议：

- `low`：`humanize`、`summary`
- `medium`：日常 `draft`
- `high`：正式 `draft`、正式 `review`
- `xhigh`：优先留给 `opus` 级 review / 难章 draft
- `max`：只做一锤定音的疑难 review；不要批量常开

## Claude Models

### Claude CLI aliases

这些 alias 适合交互期快速试，但在批处理 preset 中更推荐写 pinned name，避免 alias 漂移：

| Alias | 官方含义 | 下次什么时候用 | 适合 stage |
| --- | --- | --- | --- |
| `default` | 回到账号默认模型 | 不建议写进 preset；适合临时人工试跑 | 无，避免批处理使用 |
| `best` | 当前最强可用模型，现阶段等价 `opus` | 只在人工临时试跑想偷懒时用 | `draft`, `review` |
| `sonnet` | 最新 Sonnet，日常 coding | 你想吃最新 Sonnet，但接受 alias 漂移 | `draft`, `humanize`, `summary` |
| `opus` | 最新 Opus，复杂推理 | 你想吃最新 Opus，但接受 alias 漂移 | `outline`, `draft`, `review` |
| `haiku` | 最新 Haiku，快且便宜 | 只在便宜优先时用 | `humanize`, `summary` |
| `sonnet[1m]` | 1M context Sonnet | 只有在 snapshot 之外还要吃超长上下文时才用 | 特例 `draft`, `review` |
| `opus[1m]` | 1M context Opus | 同上，但更贵 | 特例 `outline`, `review` |
| `opusplan` | 计划阶段 Opus，执行阶段 Sonnet | 更适合交互式 plan/execution 切换，不是这套单次 stage runner 的首选 | 一般不推荐写进 preset |

### Claude pinned names

| Model | 官方定位 | 下次什么时候用 | 适合 stage |
| --- | --- | --- | --- |
| `claude-opus-4-7` | 最新最强 Opus | 最难的 `draft` / `review`，或者你只想用一把最稳的 Claude | `outline`, `draft`, `review` |
| `claude-opus-4-6` | 上一代强 Opus | 想锁旧版本稳定性，不想跟着 alias 变 | `outline`, `draft`, `review` |
| `claude-sonnet-4-6` | 速度/能力最平衡 | 预算比 Opus 紧，但仍要较好 prose 与工具执行 | `draft`, `humanize`, `summary`，也能做 `outline` |
| `claude-haiku-4-5` | 最快最便宜 | 批量低风险阶段、快速试跑 | `humanize`, `summary`，不建议做最终 `review` |

Claude stage 推荐：

- `outline`：先 `claude-opus-4-7`，次选 `claude-opus-4-6`，预算敏感时 `claude-sonnet-4-6`
- `draft`：先 `claude-opus-4-7`，次选 `claude-sonnet-4-6`
- `humanize`：先 `claude-sonnet-4-6`，极限省钱才上 `claude-haiku-4-5`
- `review`：先 `claude-opus-4-7`，次选 `claude-opus-4-6`
- `summary`：先 `claude-sonnet-4-6`，便宜优先时 `claude-haiku-4-5`

## Codex / OpenAI Models

### Frontier GPT-5 family

| Model | 官方定位 | 下次什么时候用 | 适合 stage |
| --- | --- | --- | --- |
| `gpt-5.4` | 当前 frontier，复杂专业工作最佳 | 你要最稳的一体化 Codex 跑法，不想再区分 stage 能力上限 | `outline`, `draft`, `review`, `summary` |
| `gpt-5.4-mini` | 最强 mini，适合 coding / subagents | 想明显降成本，但不想掉太多质量 | `outline`, `draft`, `humanize`, `summary` |
| `gpt-5.4-nano` | 最便宜的 5.4 级模型 | 只做 smoke run、模板化抽取、低风险 summary | `summary`，勉强 `humanize` |
| `gpt-5.2` | 上一代 frontier | 你要比 5.4 便宜一点，但仍保留完整 reasoning 档位 | `outline`, `review`, 难章 `draft` |
| `gpt-5.1` | 较老旗舰 reasoning | 兼容旧 prompt，或已有经验值都围绕它 | `outline`, `review`, `draft` |
| `gpt-5` | 更老一代 GPT-5 reasoning | 老 preset 迁移期临时保留 | `outline`, `review` |
| `gpt-5-mini` | 旧 mini | 只有在你明确知道它对现有 prompt 足够稳定时再用 | `humanize`, `summary`, 快速 `outline` |
| `gpt-5-nano` | 旧 nano | 不建议新 preset 再用 | 仅 smoke `summary` |

### Codex-optimized family

| Model | 官方定位 | 下次什么时候用 | 适合 stage |
| --- | --- | --- | --- |
| `gpt-5.3-codex` | 目前最强 agentic coding Codex 模型 | 你想把工具调用纪律、长链修改、shell/apply_patch 表现拉满 | `outline`, `review`, `summary`，也能做 `draft` |
| `gpt-5.2-codex` | 长程 agentic coding 强模型 | 想要成熟一点的 Codex 优化行为，且不追最新 5.3 | `outline`, `review`, `summary` |
| `gpt-5.1-codex-max` | 为长任务优化 | 单 stage 会跑很久、工具链很多、你想稳住长程一致性 | `draft`, `review` |
| `gpt-5.1-codex` | 经典 Codex 优化版 | 老配置兼容、成本和能力都比较中庸 | `outline`, `review`, `summary` |
| `gpt-5.1-codex-mini` | 更便宜的小号 Codex | 低风险批量阶段、快速试跑 | `humanize`, `summary`, 快速 `outline` |
| `gpt-5-codex` | 更老的 Codex 优化版 | 只在已有稳定经验值时继续留着 | `outline`, `review` |
| `codex-mini-latest` | 已废弃的 Codex CLI 老模型 | 不要新建 preset 再用，只留作历史识别 | 不推荐 |

Codex stage 推荐：

- `outline`
  - 质量优先：`gpt-5.4` / `gpt-5.3-codex`
  - 性价比：`gpt-5.4-mini`
- `draft`
  - 一体化 Codex 跑法：`gpt-5.4`
  - 更偏工具纪律和长执行：`gpt-5.1-codex-max`
  - 预算敏感：`gpt-5.4-mini`
- `humanize`
  - 稳一点：`gpt-5.4-mini`
  - 便宜一点：`gpt-5.1-codex-mini`
- `review`
  - 首选：`gpt-5.4` / `gpt-5.3-codex`
  - 次选：`gpt-5.2-codex`
- `summary`
  - 首选：`gpt-5.4-mini`
  - 极限成本：`gpt-5.4-nano`

## Practical Pairings

### 1. 全 Codex，稳

```conf
OUTLINE_CLI=codex
OUTLINE_MODEL=gpt-5.4
OUTLINE_EFFORT=high

DRAFT_CLI=codex
DRAFT_MODEL=gpt-5.4
DRAFT_EFFORT=medium

HUMANIZE_CLI=codex
HUMANIZE_MODEL=gpt-5.4-mini
HUMANIZE_EFFORT=low

REVIEW_CLI=codex
REVIEW_MODEL=gpt-5.3-codex
REVIEW_EFFORT=xhigh

SUMMARY_CLI=codex
SUMMARY_MODEL=gpt-5.4-mini
SUMMARY_EFFORT=low

MAX_REVIEW_RETRIES=2
```

### 2. 混合：Claude 写 prose，Codex 守结构

```conf
OUTLINE_CLI=codex
OUTLINE_MODEL=gpt-5.4
OUTLINE_EFFORT=high

DRAFT_CLI=claude
DRAFT_MODEL=claude-opus-4-7
DRAFT_EFFORT=high

HUMANIZE_CLI=claude
HUMANIZE_MODEL=claude-sonnet-4-6
HUMANIZE_EFFORT=low

REVIEW_CLI=codex
REVIEW_MODEL=gpt-5.3-codex
REVIEW_EFFORT=xhigh

SUMMARY_CLI=codex
SUMMARY_MODEL=gpt-5.4-mini
SUMMARY_EFFORT=low

MAX_REVIEW_RETRIES=2
```

### 3. 全 Claude，正文优先

```conf
OUTLINE_CLI=claude
OUTLINE_MODEL=claude-opus-4-7
OUTLINE_EFFORT=high

DRAFT_CLI=claude
DRAFT_MODEL=claude-opus-4-7
DRAFT_EFFORT=high

HUMANIZE_CLI=claude
HUMANIZE_MODEL=claude-sonnet-4-6
HUMANIZE_EFFORT=low

REVIEW_CLI=claude
REVIEW_MODEL=claude-opus-4-7
REVIEW_EFFORT=xhigh

SUMMARY_CLI=claude
SUMMARY_MODEL=claude-sonnet-4-6
SUMMARY_EFFORT=low

MAX_REVIEW_RETRIES=2
```

## Source Notes

本文基于 2026-04-18 可访问到的官方资料整理，主要来源：

- OpenAI models catalog: https://developers.openai.com/api/docs/models
- OpenAI all models: https://developers.openai.com/api/docs/models/all
- OpenAI latest model guide (GPT-5.4): https://developers.openai.com/api/docs/guides/latest-model
- OpenAI model pages:
  - https://developers.openai.com/api/docs/models/gpt-5.4
  - https://developers.openai.com/api/docs/models/gpt-5.4-mini
  - https://developers.openai.com/api/docs/models/gpt-5.4-nano
  - https://developers.openai.com/api/docs/models/gpt-5.2
  - https://developers.openai.com/api/docs/models/gpt-5.3-codex
  - https://developers.openai.com/api/docs/models/gpt-5.2-codex
  - https://developers.openai.com/api/docs/models/gpt-5.1-codex
  - https://developers.openai.com/api/docs/models/gpt-5.1-codex-max
  - https://developers.openai.com/api/docs/models/gpt-5.1-codex-mini
  - https://developers.openai.com/api/docs/models/gpt-5-codex
  - https://developers.openai.com/api/docs/models/codex-mini-latest
- Claude Code model config: https://code.claude.com/docs/en/model-config
- Claude models overview: https://platform.claude.com/docs/en/about-claude/models/overview

如果官方模型目录更新，先更新本 README，再批量改 preset。
