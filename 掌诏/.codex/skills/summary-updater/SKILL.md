---
name: summary-updater
description: >
  Use when a newly finalized chapter of 《掌诏》 needs rolling summary
  and continuity files incrementally updated after approval.
---

# Continuity Updater

> 本 skill 维护《掌诏》的共享连续性上下文，服务 `chapter-writer` 和 `chapter-review`。
> 只处理定稿正文，不处理草稿。

## 迁移冻结

- 连续性运行层当前唯一有效命名是：
  - `summaries/rolling-summary.md`
  - `summaries/continuity-dashboard.md`
  - `summaries/chapters_info.tsv`
  - `summaries/continuity-snapshots/`
- 角色静态设定只参考 `planning/characters/` 目录树；旧 `planning/characters.md` 已废弃。
- 历史运行日志、旧 prompt、旧工作稿中若出现旧路径，只视为迁移前产物。

## 输入

必读：
- 最新定稿章节：`manuscript/chapters/chXXX.md`
- 本次批准版评审稿：`manuscript/chapters/chXXX/proses/versionX-review.md`
- 本 skill 只处理**新增定稿章节**的增量更新，不处理回退、替换、删章重建

如存在则读取：
- `summaries/rolling-summary.md`
- `summaries/continuity-dashboard.md`
- `summaries/chapters_info.tsv`
- `planning/outline.md`（只用于判定卷边界和下一预期节点）
- `planning/canon.md`、`planning/institutions.md`、`planning/procedure-map.md`（仅作为稳定设定层校对基准，不写回）
- 本 skill 不定义 review JSON schema；字段生产定义以 `chapter-review` 为准，这里只声明读取和落表关系。

## 输出一：`summaries/rolling-summary.md`

用途：
- 维护已定稿章节的逐章详细摘要
- 给写作和评审提供最近章节的事实、章末状态和活跃伏笔

规则：
- 一章一个完整区块，不把多个章节混写在同一区块
- 新章区块追加到末尾
- 默认按章节顺序维护，不负责插回中途章节
- 默认保留全书逐章历史
- 字段无变化时写 `无`，不要留空

模板：

```md
## chXXX：[标题]

**摘要**：
[3-5 句概括本章核心事件]

**程序推进**：
- [...]

**权力推进**：
- [...]

**关系推进**：
- [...]

**真相层次变化**：
- 公开层：...
- 底稿层 / 存疑层：...

**知识状态变化**：
- 谢知微：本章新知 [...]
- 萧景衡：明确仍未知 [...]

**程序 / 名分边界变化**：
- 当前可动用层级：...
- 本章变化：...
- 当前不可越过边界：...

**章末状态**：
- 场景：...
- 悬而未决：...
- 情绪基调：...

**活跃伏笔**：
- [ch003 埋][预计卷二中收] ...
- [本章收] ...

**正文增量事实**：
- [...]

**评审标注**：
- 无 / [需保留的 review 结论]
```

## 输出二：`summaries/continuity-dashboard.md`

用途：
- 统一维护长线、知识边界、程序 / 权限边界三类“当前状态面板”
- 作为 `chapter-writer` 和 `chapter-review` 的共享事实基准

规则：
- 只增量修改受本章影响的条目；无变化的区块保持原状
- 每个新增定稿章节都保留一个快照：`summaries/continuity-snapshots/snapshot-after-chXXX.md`
- `snapshot-after-chXXX.md` 表示“追加到 chXXX 后”的整份连续性面板状态
- 快照用于留档与后续人工核对；本 skill 不负责基于快照执行回退或重建
- 文档开头固定写说明，再进入三大区块正文

文档说明：

```md
> 本文件按“当前状态”聚合，记录当前已定稿章节推进到的连续性信息。
> 当前版本基于 ch001-chXXX。
```

### A. 长线区

固定维护四条线：
- 废储旧案与失次链
- 第一行 / 第一眼争夺链
- 双主相持与名分解释权链
- 谢知微执笔成长与去留链

每条线模板：

```md
### 废储旧案与失次链
- 当前揭示深度：...
- 当前状态：...
- 本卷推进次数：...
- 相关章节索引：ch00X, ch00Y
- 最近推进：chXXX：...
- 已坐实：...
- 待追问题：...
- 下一预期节点：...
- 卷级进展：
  - 卷一：...
  - 卷二：...
```

### B. 知识状态区

规则：
- 只记录正文已明确呈现的“已知 / 新知 / 明确仍未知”
- 不替角色脑补“应该知道”
- 只更新本章受影响角色

模板：

```md
### 角色名
- 截至：chXXX
- 已坐实掌握：...
- 最近新增：...
- 明确仍未知：...
- 相关章节：ch00X, ch00Y
```

### C. 程序 / 权限边界区

规则：
- 维护谢知微及关键角色当前可动用的程序层级、文书权限、名分解释权边界、当前不可回退限制
- 若本章涉及职位、授意、签押、留痕方式、可上纸层级或不可回退限制变化，则必须更新
- 无变化时不造新条目，只维持已有状态

模板：

```md
### 谢知微
- 截至：chXXX
- 当前位置 / 可动用程序：...
- 最近变化：...
- 当前不可越过边界：...
- 公开层可写到：...
- 相关章节：ch00X, ch00Y
```

## 输出三：`summaries/chapters_info.tsv`

用途：
- 维护全书章节的轻量索引，一章一行
- 给写作、评审和回顾时快速查看章节编号、标题、字数、一句话简介和定稿评分

规则：
- 文件不存在时创建，并先写表头
- 新定稿章节默认追加到末尾；不负责插回中途章节
- `volume` 优先读取批准版 `versionX-review.md` 稳定 JSON 中的 `metadata.volume`；若缺失，再回退到 `planning/outline.md` 推断
- 评分字段只认批准版 `versionX-review.md` 末尾稳定 JSON，不重新计算，不从人读版结论反推
- 若稳定 JSON 缺失或字段不全，评分相关列写 `NA`，但不得编造数值
- `one_line_summary` 用 `15-35` 字概括本章核心动作，不写主观评价
- `longline_focus` 写本章主推进的贯穿线；若有两条，用 `|` 连接
- `ending_hook` 写章尾“下一步必须追”的钩子类型或最短说明

TSV 列读取定义：

| TSV 列 | 优先来源 | 生成方式 | 缺失时处理 |
| --- | --- | --- | --- |
| `chapter_id` | `metadata.chapter_id` | 直接读取 review JSON | 缺失时回退到文件路径提取 |
| `title` | 定稿章节标题 / 本章大纲标题 | 从 `manuscript/chapters/chXXX.md` 的标题行或大纲标题提取 | 缺失时写 `无标题` |
| `word_count` | `metadata.body_word_count` | 直接读取 review JSON | 缺失时按同口径统计正文主文 |
| `one_line_summary` | 定稿正文 + 大纲 + review 定位信息 | 由 `summary-updater` 生成 `15-35` 字一句话简介 | 不得留空，必要时人工概括 |
| `volume` | `metadata.volume` | 直接读取 review JSON | 缺失时回退到 `planning/outline.md` 推断 |
| `final_version` | `metadata.draft_version` | 直接读取 review JSON | 缺失时回退到文件名提取 |
| `article_score` | `article_score` | 直接读取 review JSON | 缺失时写 `NA` |
| `decision` | `decision` | 直接读取 review JSON | 缺失时写 `NA` |
| `threshold` | `threshold` | 直接读取 review JSON | 缺失时写 `NA` |
| `hard_blockers` | `hard_blockers` | 读取数组长度 | 缺失时写 `NA` |
| `major_risks` | `major_risks` | 读取数组长度 | 缺失时写 `NA` |
| `minor_risks` | `minor_risks` | 读取数组长度 | 缺失时写 `NA` |
| `longline_focus` | 定稿正文 + `rolling-summary.md` + 长线判断 | 由 `summary-updater` 归纳本章主推进贯穿线 | 不得编造，无法判断时写 `无` |
| `ending_hook` | 章末正文 + 大纲钩子 | 由 `summary-updater` 提炼章尾“下一步必须追” | 无明确钩子时写最短事实说明 |
| `finalized_at` | 当前定稿时间戳 | 用本次定稿落摘要时的本地时间写入，格式固定为 `YYYY-MM-DD HH:MM:SS` | 不回看旧时间、不编造 |

表头：

```tsv
chapter_id	title	word_count	one_line_summary	volume	final_version	article_score	decision	threshold	hard_blockers	major_risks	minor_risks	longline_focus	ending_hook	finalized_at
```

示例行：

```tsv
ch012	引纸不署	4876	谢知微借引纸试出门下不肯落笔的缺口	第一卷·雪泥诏	v2	88	pass	86	0	1	3	废储旧案与失次链|双主相持与名分解释权链	一纸退回	2026-04-12 10:23:43
```

## 非职责范围

- 不处理 `replace`
- 不处理 `rollback`
- 不处理 `rebuild_from_chXXX`
- 不负责基于快照执行覆盖式恢复
- 若同章已存在旧记录、或中途删章后需重同步，应先人工整理 `summaries/`，再继续使用本 skill

## 统一守则

- 不写主观评价
- 不把猜测写成事实
- 每次更新都要明确区分公开层、底稿层、存疑层
- `planning/` 是人工维护的稳定设定层；`summaries/` 是自动维护的运行层
- `summary-updater` 不自动写回 `planning/canon.md`
- `rolling-summary.md` 中的“正文增量事实”用于记录已定稿正文带来的新增事实、设定补充或需人工接入 `planning/` 的候选项
- `continuity-dashboard.md` 中的知识状态区与程序 / 权限边界区是写作与评审的事实基准，除非与稳定设定层直接冲突，否则不反向推翻
- `chapters_info.tsv` 是轻量索引，不承载详细剧情、完整风险说明或连续性细节
- 长线没有新推进时，不硬写“推进”，只维护仍然成立的当前状态
- 所有术语服从 `planning/canon.md`、`planning/institutions.md`、`planning/procedure-map.md`
