---
name: chapter-summary
description: >
  在《九州罪证簿》章节定稿后，增量更新 rolling summary、
  continuity dashboard、stable facts dashboard 与 `chapters_info.tsv`。
---

# 章节归档与摘要更新

> 维护共享连续性上下文，服务后续写作与评审；只处理定稿正文，不处理草稿。

## 共享基线兜底

本阶段不直接读 `_shared/context-baseline.md`。planning/summaries 的硬边界在 `outlines/outline_vN-context.md`（snapshot）里已完整抄录。默认主输入只有 snapshot + 批准版 `versionX-anti.md` + `versionX-review.md` + 现有 `summaries/*`。

**不回源**：即便批准版缺少必要字段、或 `summaries/*` 与 snapshot 内容出现冲突信号，也不得直接读 `planning/*` 或原始 `summaries/*` 之外的文件——把冲突写入 review revise 结论或作为 summary 的 warn 反馈给用户；由用户决定是否回 outline 重拉 snapshot。

**兼容探测**：若 snapshot 不存在（旧章 ch001-ch005），回退到旧规则——按 `_shared/context-baseline.md` §一~§三 做定点局部读取。ch006+ 若 snapshot 缺失，视为前置 outline 阶段未完成，不允许走 fallback。

## 本 skill 专属输入

- snapshot：`outlines/outline_vN-context.md`（planning/summaries 硬边界来源；其中包含本章卷号、制度术语、canon 硬约束、角色卡、summaries 现状等）
- 批准版正文冻结稿：`manuscript/chapters/chXXX/proses/versionX-anti.md`（**唯一正文来源**，含标题；写 `chXXX.md` 定稿正文直接从此文件复制）
- 批准版评审稿：`manuscript/chapters/chXXX/proses/versionX-review.md`（**只含评审报告 + JSON**，自 review 骨架变更后不再含 anti 正文）
- 从批准版 review 中只需读取以下核心字段（review.md 本身已短；整读即可，无需 fast-path 切片）：
  `metadata.chapter_id`、`metadata.volume`、`metadata.draft_version`、`metadata.body_word_count`、
  `article_score`、`decision`、`threshold`、`hard_blockers_total`、`major_risks_total`、`minor_risks_total`、
  `top_actions`、`metadata.outline_function`（供 one_line_summary 参考）
- `summaries/rolling-summary.md`、`summaries/continuity-dashboard.md`、`summaries/stable-facts-dashboard.md`、`summaries/chapters_info.tsv`（按存在情况增量读取）
- 同章旧版 `versionY-review.md`、旧 `revise` 报告与历史评审附录默认不是输入；除非批准版缺失、损坏或关键字段缺失，否则不得回退读取

## 输入流程

1. 读取 snapshot `outlines/outline_vN-context.md`；snapshot 缺失时走兼容探测（见 `## 共享基线兜底`）
2. 默认读取批准版 `versionX-anti.md`（正文+标题）、`versionX-review.md`（评审+JSON）与现有 `summaries/*`；正文与标题只从 anti 取，评分/metadata 只从 review.md 的 JSON 块取
3. review.md 自新骨架起只含评审报告 + JSON，结构短（~5KB），整读一次即可；**不要再用 `rg`/分段 `sed` 去切 JSON 块**，避免 shell quoting 触发循环失败
4. **严禁**直接读 `planning/*` 或原始 `summaries/*` 之外的任何文件；批准版缺少必要字段或冲突信号出现时，写入 warn 交给用户，不自行回源
5. `chapters_info.tsv` 缺失时按流程创建
6. 本 skill 不定义 review JSON schema；字段定义以 `chapter-review` 为准
7. 输入文件各只读取一次；在内存中整理四份 dashboard + 定稿 `chXXX.md` 的最终文本后，用一次 `apply_patch` 一次性写回。三份 snapshots **不在 `apply_patch` 里**——在 dashboard 落盘完成后，改用 3 条 `cp` 命令从刚落盘的 dashboard 复制生成
8. 写 `manuscript/chapters/chXXX.md` 定稿正文时，内容**直接从 `versionX-anti.md` 复制**，不经 review.md；**严禁**读取前章 `chXXX-1.md` 或任何前章产物"参考格式"，定稿文件结构固定（标题行 + 正文段落，无附录）

Fast-path 补充：
- 归档只消费当前批准版 `versionX-anti.md` 与 `versionX-review.md`；同章旧版 `versionY-*` 与旧 `revise` 结果默认一律忽略
- 独立 `summary` invocation 的默认输入只包括批准版 `versionX-anti.md`、`versionX-review.md` 与现有 `summaries/*`；共享基线与 `planning/*` 只保留兜底定点回查
- **严禁在 fast-path 成立时读取**：任何 `rolling-summary-snapshots/snapshot-after-ch*.md` / `continuity-snapshots/snapshot-after-ch*.md` / `stable-facts-snapshots/snapshot-after-ch*.md`（snapshots 只用于人工历史回查，不参与当前章归档）；任何前章定稿正文 `manuscript/chapters/ch*.md`、前章 `proses/version*-{raw,anti,review}.md`（前章内容已由 `rolling-summary.md` 近章详细与前情压缩代偿）；前章 anti/review 即便为"参考格式"也不允许读

### 禁读清单（fast-path 严格模式）

本阶段在 fast-path 成立时，**禁止读取**以下文件，违反即视为过度回读：

- 任何 `summaries/rolling-summary-snapshots/snapshot-after-ch*.md`
- 任何 `summaries/continuity-snapshots/snapshot-after-ch*.md`
- 任何 `summaries/stable-facts-snapshots/snapshot-after-ch*.md`
- 任何前章定稿正文 `manuscript/chapters/ch*.md` 或前章 `proses/version*-raw|anti|review.md`
- 任何当前章旧版 `versionY-review.md`（Y != 批准版 X）
- `planning/*`（**严禁直接读**；冲突信号一律写入 warn 交给用户，不自行回源。见 `## 共享基线兜底`）

snapshots 只用于人工历史回查，不参与增量归档。前章正文已由 `summaries/rolling-summary.md` 的"近章详细"与"前情压缩"代偿。

**当前章 `versionX-anti.md` 与 `versionX-review.md` 不在禁读范围**：这两份是本 skill 的必读正文/评审来源，按上面 `本 skill 专属输入` 正常读取。写 `manuscript/chapters/chXXX.md` 定稿正文时，body 直接从 `versionX-anti.md` 复制；不读前章 `chXXX-1.md` 做格式参考。

门禁：只处理已批准且 `hard_blockers = 0` 的定稿。与 `planning/` 冲突的 blocker 未解决时立即停止。

## Canonical 写入纪律

通则见 `_shared/guardrails.md`。补充：
- 五份核心产物（rolling-summary、continuity-dashboard、stable-facts-dashboard、chapters_info.tsv、定稿 `chXXX.md`）全部在内存中整理完成后再用**一次 `apply_patch`** 一次性落盘
- 三份 snapshots **不走 `apply_patch`，不由模型生成内容**：dashboard 落盘完成后，用 `cp` 从刚落盘的三份 dashboard 分别复制到对应 `*-snapshots/snapshot-after-chXXX.md`；等价于 `cp summaries/rolling-summary.md summaries/rolling-summary-snapshots/snapshot-after-chXXX.md` 等 3 条命令。目标目录不存在时先 `mkdir -p`
- 严禁在 `apply_patch` 中写 snapshot 内容（即便"内存里已经有现成文本"）；也严禁在 snapshot cp 落空时回退到"重写一份 snapshot"
- 任一文件落盘后本轮不再做 diff/cmp/tail/回读/二次修补
- snapshot 只是 dashboard 的机械拷贝，不含额外信息；因此 `cp` 失败即报错中断，由人工补救

---

## 输出一：`summaries/rolling-summary.md`

四段式连续性摘要，固定结构如下：

1. `读取约定`
2. `前情压缩`
3. `近章详细`
4. `归档详细`

规则：

- 默认读取区只有 `读取约定`、`前情压缩`、`近章详细`
- `归档详细` 仅在明确回查旧章时按 `chapter_id` 定点读取
- 已定稿章节数 `<= 5` 时，只维护 `近章详细`；若当前章节尚无归档章节，`前情压缩` 标题固定写 `前情压缩（暂无归档章节）`，正文固定写 `当前已定稿章节数未超过 5 章，暂不启用前情压缩。`，`归档详细` 固定写 `当前已定稿章节数未超过 5 章，暂无归档详细。`
- 已定稿章节数 `> 5` 时：
  - 最近 `5` 章进入 `近章详细`
  - 更早章节全部进入 `归档详细`
  - `前情压缩` 覆盖所有归档章节范围，并随每次新增定稿章节同步重写
- 旧章详细不删除，只从默认读取区移出
- `前情压缩` 只保留仍然有效的主线推进、关键反转、活跃伏笔、关系变化、知识边界变化
- `前情压缩` 不得引入正文未坐实的新推论
- 每章保留快照：`rolling-summary-snapshots/snapshot-after-chXXX.md`

---

## 输出二：`summaries/continuity-dashboard.md`

统一维护长线、知识边界、修行状态的"当前状态面板"，并固定拆成热区 / 冷区。

规则：

- 默认读取区只有热区；冷区只在命中旧线索、旧角色状态、旧能力边界时定点回查
- 热区条目：最近 `5` 章内发生过变化，或当前章明确继续追踪
- 冷区条目：仍然成立，但最近 `5` 章内没有新增变化，且不是当前章追踪重点
- 只增量修改受本章影响的条目；无变化区块保持原状
- 每章保留快照：`continuity-snapshots/snapshot-after-chXXX.md`
- 只写当前状态，不承接长期稳定事实（那部分写入 `stable-facts-dashboard.md`）

### 本书 continuity-dashboard 字段

本书 continuity-dashboard 维护以下长线：
- 四条贯穿线（总册预审痕迹 / 被抹掉的人名链 / 被改写的山河归属链 / 宁无咎私人旧案链）当前状态
- 核心角色知识状态
- 宁无咎及关键角色修行 / 能力边界

---

## 输出三：`summaries/stable-facts-dashboard.md`

维护已定稿正文中已成立、长期约束后续写作、但尚未人工接入 `planning/` 的稳定事实暂存项。

收录条件（须同时满足）：
1. 已在定稿正文中明确坐实
2. 已通过 review 的 `planning/` 冲突检验
3. 会长期影响后续写法/身份/卷宗/修行/归属
4. 尚未人工写入 `planning/`

规则：
- 一条事实一个条目；新章补充证据时更新原条目
- 现有文件只读取一次；内存中修订后一次写出
- 每章保留快照：`stable-facts-snapshots/snapshot-after-chXXX.md`
- 人工接入 `planning/` 后移除对应条目；历史由快照保留
- 不收章节流水、单章情绪、短时状态

文档说明：

```md
> 本文件记录已定稿正文中已成立、长期约束后续写作、但尚未人工接入 planning 的稳定事实暂存项。
> 当前版本基于 ch001-chXXX。
```

固定区块：人物/身份 | 制度/卷宗/归属 | 修行/能力/代价

```md
### 人物 / 身份稳定事实

#### 事实标签
- 截至：chXXX
- 来源章节：ch00X, ch00Y
- 事实内容：...
- 对后续约束：...
- 当前状态：待人工接入 planning
- 备注：...
```

---

## 输出四：`summaries/chapters_info.tsv`

全书章节轻量索引，一章一行。

规则：
- 文件不存在时创建（先写表头）；新定稿追加到末尾，不回写旧行
- 现有文件只读取一次；内存中完成后一次写回
- 评分字段只认 review 稳定 JSON，不重新计算；缺失写 `NA`
- `one_line_summary` 15-35 字概括核心动作，不写主观评价
- `longline_focus` 写主推进贯穿线（两条用 `|` 连接）
- `ending_hook` 写章尾钩子类型或最短说明

TSV 列定义：

| 列 | 来源 | 缺失处理 |
| --- | --- | --- |
| `chapter_id` | `metadata.chapter_id`；回退到路径 | — |
| `title` | `versionX-anti.md` 首行 `# 标题` / 大纲 `标题` 字段 | `无标题` |
| `word_count` | `metadata.body_word_count` | 与 `metadata.body_word_count` 同口径：正文本体 Unicode 字符数，去掉所有换行，不含标题行/附录/分隔线/说明文字 |
| `one_line_summary` | summary 生成 | 必填 |
| `volume` | `metadata.volume`；回退到 snapshot 头部 `volume` 字段 | — |
| `final_version` | `metadata.draft_version` | 文件名提取 |
| `article_score` | `article_score` | `NA` |
| `decision` | `decision` | `NA` |
| `threshold` | `threshold` | `NA` |
| `hard_blockers` | `hard_blockers_total` > 数组长度 | `NA` |
| `major_risks` | `major_risks_total` > 数组长度 | `NA` |
| `minor_risks` | `minor_risks_total` > 数组长度 | `NA` |
| `longline_focus` | summary 归纳 | `无` |
| `ending_hook` | 正文章末/大纲钩子 | 最短事实说明 |
| `finalized_at` | 本次定稿时间 `YYYY-MM-DD HH:MM:SS` | — |

表头：

```tsv
chapter_id	title	word_count	one_line_summary	volume	final_version	article_score	decision	threshold	hard_blockers	major_risks	minor_risks	longline_focus	ending_hook	finalized_at
```

本书示例行：

```tsv
ch005	河神借名	4268	宁无咎借校痕拆出河祭假案破口	第一卷·河妖卷	v2	88	pass	86	0	1	3	被抹掉的人名链|总册预审痕迹	名字异常	2026-04-12 10:23:43
```

---

## 非职责范围

不处理 replace / rollback / rebuild_from_chXXX / 快照覆盖恢复 / 自动并入 `planning/`。同章已有旧记录或删章重同步时，应先人工整理 `summaries/`。

## 统一守则

- 不写主观评价；不把猜测写成事实
- `planning/` 是事实性稳定层；`summaries/` 是连续性运行层
- 不自动写回 `planning/core/canon.md`
- rolling-summary 的"正文增量事实"只服务本章回看，不承担长期稳定事实暂存
- continuity-dashboard 只写当前状态
- stable-facts-dashboard 只收已定稿、已过冲突检验、长期约束、未接入 planning 的事实
- chapters_info.tsv 是轻量索引，不承载详细剧情或连续性细节
- 长线没有新推进时不硬写"推进"
- 术语服从 `planning/core/canon.md`、`planning/systems/institutions/`、`planning/systems/power-system/`
