---
name: chapter-summary
description: >
  在《九州罪证簿》章节定稿后，增量更新 rolling summary、
  continuity dashboard、stable facts dashboard 与 `chapters_info.tsv`。
---

# 章节归档与摘要更新

- 输入：门禁 4 元组（仅 head 级元数据校验）+ 本章批准版 `version<X>-review.md` / `version<X>-anti.md` + 现有 summaries 三件套 + `chapters_info.tsv`
- 输出：更新 `summaries/rolling-summary.md` / `continuity-dashboard.md` / `stable-facts-dashboard.md` / `chapters_info.tsv`；复制 anti → `manuscript/chapters/chXXX.md`
- 机制：LLM 构造 `summary_apply.json` → `summary_apply.sh` 机械搬运；LLM **不直写** `summaries/**`
- 不改：raw / review / 定稿正文（除 cp anti）

## 硬纪律

1. **第一条 shell 必须是门禁**：`read CANON_CORE CANON_EXT VOL_CTX CH_CTX < <(bash .codex/skills/_shared/snapshot_gate.sh <chapter_id> v<N>)`。`no_gate[未走门禁]`
2. 门禁非 0 退出 → failed，reason `gate_fail:<子码>:<detail>`（子码见 `_shared/snapshot_gate.sh`）。`gate_fail[门禁失败]`
3. 只处理本章批准版：事实源 = `version<X>-review.md` 的 stable JSON + `version<X>-anti.md`（正文复制用）+ summaries 三件套 + `chapters_info.tsv`。`wrong_source[错源]`
4. 禁读前章定稿 `manuscript/chapters/ch*.md`（非本章；前情已由 rolling-summary 代偿）。`other_ch_read[读他章]`
5. 禁读本章旧版 `version<Y>-{raw,anti,review}.md`（Y ≠ 批准版 X）。`old_version_read[读旧版]`
6. 禁读 summaries 历史快照目录：`rolling-summary-snapshots/` / `continuity-snapshots/` / `stable-facts-snapshots/`（仅人工回查用）。`hist_snap_read[读历史快照]`
7. 禁读 `planning/**`；冲突信号写 `warn` 交用户人工决定，不自行回源。`other_ch_read`
8. 三层 snapshot 仅作 head 级元数据校验（`head -n 20`），**禁整读正文段**；事实由 review.md 的 stable JSON 覆盖。`snapshot_body_read[snapshot整读]`
9. 三个 dashboard（rolling-summary / continuity-dashboard / stable-facts-dashboard）**只由 summary_apply.sh 机械搬运**；LLM 不得用 `apply_patch` 或 `cp` / `>>` 直写。`direct_write[直写summaries]`
10. `cp` 定稿正文 + `tsv` 一行 append 由 summary_apply.sh 完成；分多次调用或同 hash 重试即 failed。`apply_retry[apply重试]`
11. `CLAUDE.md` session 启动已自动载入，禁 `cat`/`sed`/`head` 重读。`claude_reread[重读CLAUDE]`
12. **门禁**：只处理已批准且 `hard_blockers = 0` 的定稿；与 `planning/` 冲突的 blocker 未解决时立即停止。`non_pass[非批准稿]`
13. `summary_apply.sh` 脚本本体禁 `cat`/`sed`/`head`/`rg`/Read；只按 §执行流程 6 调一次（历史教训：`sed -n '1,260p' summary_apply.sh` 把 ~10KB 脚本读进 session，把 summary 阶段 token 推到 80k+）。`script_reread[重读脚本]`
14. 本 SKILL.md 已由 skill 机制自动加载，禁手工 `cat`/`sed`/`head`/`rg` 重读；需要对照规则时就地背诵，不回读文件。`skill_reread[重读skill]`

## 读取边界

**允许**

- `version<X>-review.md` — 整读（~5KB，stable JSON 是本阶段唯一可靠字段源）
- `version<X>-anti.md` — `head -n 3` 取标题 / 字数头；正文只在最终 `cp` 到定稿 `chXXX.md` 时一次性读入内存（不做"阅读理解"式重读）
- `$CANON_CORE` / `$CANON_EXT` / `$VOL_CTX` / `$CH_CTX` — 仅 `head -n 20` 元数据校验（`chapter_id` / `volume` / `outline_version` 等）
- `summaries/chapters_info.tsv` — `tail -n 5`
- `summaries/rolling-summary.md` — 锚点局部读（`## 读取约定` / `## 前情压缩` / `## 近章详细` / `### ch0NN`）；只读要增量更新的节尾部 + 本章对应锚点段；**禁** `sed -n '1,<N>p'`
- `summaries/continuity-dashboard.md` — 默认只读 `## 热区` 尾部；命中旧贯穿线时局部补读 `## 冷区`
- `summaries/stable-facts-dashboard.md` — 文件较短，允许一次读入内存

**禁读**

- `planning/**`
- `summaries/rolling-summary-snapshots/**` / `continuity-snapshots/**` / `stable-facts-snapshots/**`
- 其他章节 review / 评分 JSON / snapshot / raw / anti / 定稿正文
- 本章旧版 `version<Y>-{raw,anti,review}.md`（Y ≠ 批准版 X）
- 未来章节任何产物
- 三层 snapshot 的**正文段**（仅允许 head 元数据）
- `.codex/skills/chapter-summary/summary_apply.sh` / `SKILL.md` — 本阶段的脚本和 SKILL 本体禁一切形式的回读

**前置自检**（任一失败即 failed）

- `test -f version<X>-review.md` + `test -f version<X>-anti.md`
- `rg -n '^```json' -A 200 version<X>-review.md` 能截到 stable JSON；`schema_version` / `decision` / `metadata.chapter_id` 字段缺失即 failed

snapshot 缺失 → 视为 outline 未完成，报错要求重跑 outline；本阶段不回源 planning/summaries。

## 执行流程

1. 门禁调用（硬纪律 #1-2）
2. 读 `version<X>-review.md` 整份 + `version<X>-anti.md` head（review **整读一次**；不用 `rg` / 分段 `sed` 切 JSON）
3. 从 review.md stable JSON 提取：`metadata.{chapter_id, volume, draft_version, body_word_count, outline_function}` / `article_score` / `decision` / `threshold` / `hard_blockers_total` / `major_risks_total` / `minor_risks_total` / `top_actions`
4. 按锚点局部读 summaries 三件套，掌握"本章后应更新哪些条目"
5. 在内存中构造 `summary_apply.json`（schema 见下方）；写到 `/tmp/summary_apply_<chapter_id>.json`
6. **单次 shell 调用**：
   ```bash
   bash .codex/skills/chapter-summary/summary_apply.sh /tmp/summary_apply_<chapter_id>.json
   ```
   - 成功：stdout `summary_apply_ok:<chapter_id>`
   - 失败：stderr `summary_apply_failed:<step>:<detail>` → failed，reason `apply_fail[apply失败]:<step>:<detail>`；**禁同 hash 重试**
7. 本阶段完成后禁 `diff` / `cmp` / `tail` / 回读修饰

### 本阶段不处理

replace / rollback / rebuild_from_chXXX / 快照覆盖恢复 / 自动并入 `planning/`。同章已有旧记录或删章重同步 → 先人工整理 `summaries/` 再重新触发。

### summary_apply.json schema

```json
{
  "chapter_id": "ch009",
  "volume": "第一卷",
  "finalized_at": "<YYYY-MM-DD HH:MM:SS>",
  "rolling_summary": {
    "near_detail_entry": "### chXXX\n- 主要事件：...\n- 延续：...\n- 新立：...",
    "prior_compression_override": null
  },
  "continuity_dashboard": {
    "hot_upserts": [
      {"key": "<条目 key，与现有条目的 '- <key>' 前缀精确匹配>", "body": "- <条目 key>：新状态正文"}
    ],
    "cold_downgrades": []
  },
  "stable_facts": {
    "upserts": [
      {"section": "制度 / 卷宗 / 归属", "label": "<标签>", "until": "chXXX", "sources": "ch00A, ch00B", "content": "...", "constraint": "...", "status": "待人工接入 planning", "note": ""}
    ]
  },
  "chapters_info_row": "chXXX\\t<title>\\t<word_count>\\t<one_line_summary>\\t<volume>\\tv<N>\\t<article_score>\\t<decision>\\t<threshold>\\t<hard_blockers>\\t<major_risks>\\t<minor_risks>\\t<longline_focus>\\t<ending_hook>\\t<finalized_at>"
}
```

## 输出一：`summaries/rolling-summary.md`

四段式连续性摘要，固定结构：`读取约定` → `前情压缩` → `近章详细` → `归档详细`

**读取域**：

- 默认读取区只有 `读取约定` / `前情压缩` / `近章详细`；`rebuild_snapshots.sh` 组 Layer 2 vol snapshot 时也只切这三段，`归档详细` 整块丢弃 → **agent 侧永不入 token**
- `归档详细` 仅在人工明确回查旧章时按 `chapter_id` 定点读取

**分段规则**：

- 已定稿 ≤ 5 章：只维护 `近章详细`；`前情压缩` 固定写 `前情压缩（暂无归档章节）` + `当前已定稿章节数未超过 5 章，暂不启用前情压缩。`；`归档详细` 固定写 `当前已定稿章节数未超过 5 章，暂无归档详细。`
- 已定稿 > 5 章：最近 5 章进 `近章详细`；更早进 `归档详细`；`前情压缩` 覆盖所有归档范围并随新增定稿同步重写
- 旧章详细不删除，只从默认读取区移出
- `前情压缩` 只保留仍有效的主线推进 / 关键反转 / 活跃伏笔 / 关系变化 / 知识边界变化；不引入正文未坐实的新推论

**近章详细单章长度**（关键）：

- **每个 `### chNNN` 块目标 ≤ 800 字节**（~250-300 汉字）：四行速写 `主要事件 / 延续 / 新立 / 钩子`，不复述章节情节
- summary_apply.sh 机械计量：> 800 字节 → `warn:rolling_near_entry_exceeds_soft_budget`；> 1200 字节 → `warn:rolling_near_entry_exceeds_hard_budget`
- 超出原因往往是写成"小段复述"——合并近义点、删描述语，保留结论化信号即可
- 影响面：近章详细 × 5 章会被 `rebuild_snapshots.sh` 整段放入 Layer 2 vol snapshot，每次 outline/draft/review 都要吃进热区

**前情压缩长度**：

- 软上限：正文 ≤ 5000 字符（中文汉字一字符）。超限 → warn，但不阻断 summary_apply
- 刻意放宽：前情压缩是**唯一**把归档章节推进经 `rebuild_snapshots.sh` 灌入 outline / draft / review 热区的通道（归档详细整块被剔除，永不入 token）；宁可压缩段更厚也不要让下游 agent 去回查归档详细
- 内容密度目标：每一章节归档应保留一行 90-150 字的推进摘要（主事件 + 落位硬事实 + 关键活跃伏笔），不含场景描述、情绪色彩、逐句复述
- 多卷组织：归档跨越多卷时按卷分段，每卷独立小节：
  ```
  **卷一（ch001-ch0NN）**：…（整卷纪要 + 关键章节行）
  **卷二（ch0NN+1-ch0MM）**：…
  ```

**卷切换触发卷纪要折叠**：

- 本章 `metadata.volume` 与前一章不同（即本章是某卷第 1 章）时：
  - `rolling_summary.prior_compression_override` **必填**
  - 内容是上一卷"卷纪要"段（覆盖上一卷全部归档章节），与更早卷纪要共同组成新的前情压缩
- 压完后上一卷 `### chXXX` 块仍在 `归档详细`，但主文件热区不再占字数
- 连续性检验：卷纪要段必须明确含当卷落位的四条贯穿线最新状态，与 `continuity-dashboard.md` 的 `卷级进展: 卷N: ...` 一致

每章保留快照：`rolling-summary-snapshots/snapshot-after-chXXX.md`（由 summary_apply.sh 写入）

## 输出二：`summaries/continuity-dashboard.md`

长线 / 知识边界 / 修行状态的"当前状态面板"，拆 **热区 / 冷区**。

**读取域**：

- 默认只读热区；冷区只在命中旧线索 / 旧角色状态 / 旧能力边界时定点回查
- 热区条目：最近 5 章内发生过变化，或当前章明确继续追踪
- 冷区条目：仍成立，但最近 5 章无新增变化且非当前章追踪重点

**写入规则**：

- 只增量修改受本章影响的条目；无变化区块保持原状
- 只写当前状态，不承接长期稳定事实（归 `stable-facts-dashboard.md`）

**本书字段**：

- 四条贯穿线（总册预审痕迹 / 被抹掉的人名链 / 被改写的山河归属链 / 宁无咎私人旧案链）当前状态
- 核心角色知识状态
- 宁无咎及关键角色修行 / 能力边界

**字段长度封顶**（防线性胀）：

- `相关章节索引` > 8 章 → 首-尾区间 + 非连续补登：`ch001-ch008(+ch010)`；≤ 8 章逐章列
- `本卷推进次数` 只记当前卷；跨卷按卷重置：`卷一: 10 次 / 卷二: 2 次`
- `最近推进` 只留最近一条（形如 `chNNN: ...`），旧的不堆叠；历史由 `continuity-snapshots/` 保留
- `已坐实` > 8 条时合并相近条目，保留最硬的 6-8 条；细分子项改挂对应贯穿线子条目
- `卷级进展` 每卷正文 ≤ 120 字符

每章保留快照：`continuity-snapshots/snapshot-after-chXXX.md`

## 输出三：`summaries/stable-facts-dashboard.md`

已定稿正文中已成立、长期约束后续写作、但尚未人工接入 `planning/` 的稳定事实**暂存项**。

**收录条件**（须同时满足）：

1. 已在定稿正文中明确坐实
2. 已通过 review 的 `planning/` 冲突检验
3. 会长期影响后续写法 / 身份 / 卷宗 / 修行 / 归属
4. 尚未人工写入 `planning/`

**规则**：

- 一条事实一个条目；新章补充证据时更新原条目
- 现有文件只读一次；内存中修订后一次写出
- 人工接入 `planning/` 后移除对应条目；历史由快照保留
- 不收章节流水 / 单章情绪 / 短时状态

**软阈值**（summary_apply.sh 机械统计；超限只 warn 不 fail）：

- 总条目 > 15 或文件字节 > 15KB → stderr `warn:stable_facts_exceeds_budget:...`
- 单 section 条目 > 8 → stderr `warn:stable_facts_section_exceeds_budget:<section>`
- warn 时本阶段最终 JSON 的 `reason` **仍为 null**（不 fail），由 runner 汇入章报告；用户应人工接入 `planning/` 并清理条目

**结构**：

```md
> 本文件记录已定稿正文中已成立、长期约束后续写作、但尚未人工接入 planning 的稳定事实暂存项。
> 当前版本基于 ch001-chXXX。
```

固定区块：`人物/身份` | `制度/卷宗/归属` | `修行/能力/代价`

条目格式：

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

每章保留快照：`stable-facts-snapshots/snapshot-after-chXXX.md`

## 输出四：`summaries/chapters_info.tsv`

全书章节轻量索引，一章一行。

**规则**：

- 文件不存在时 summary_apply.sh 创建（含表头）；新定稿追加末尾，不回写旧行
- 现有文件只读一次；内存中完成后一次写回
- 评分字段只认 review stable JSON，不重新计算；缺失写 `NA`
- `one_line_summary` 15-35 字概括核心动作，不写主观评价
- `longline_focus` 写主推进贯穿线（两条用 `|` 连接）
- `ending_hook` 写章尾钩子类型或最短说明

**列定义**：

| 列 | 来源 | 缺失处理 |
|---|---|---|
| `chapter_id` | `metadata.chapter_id`；回退到路径 | — |
| `title` | `version<X>-anti.md` 首行 `# 标题` / 大纲标题字段 | `无标题` |
| `word_count` | `metadata.body_word_count` | 同口径 |
| `one_line_summary` | summary 生成 | 必填 |
| `volume` | `metadata.volume`；回退到 snapshot 头部 `volume` | — |
| `final_version` | `metadata.draft_version` | 文件名提取 |
| `article_score` | `article_score` | `NA` |
| `decision` | `decision` | `NA` |
| `threshold` | `threshold` | `NA` |
| `hard_blockers` | `hard_blockers_total` ≥ 数组长度 | `NA` |
| `major_risks` | `major_risks_total` ≥ 数组长度 | `NA` |
| `minor_risks` | `minor_risks_total` ≥ 数组长度 | `NA` |
| `longline_focus` | summary 归纳 | `无` |
| `ending_hook` | 正文章末 / 大纲钩子 | 最短事实说明 |
| `finalized_at` | 本次定稿时间 `YYYY-MM-DD HH:MM:SS` | — |

**表头**：

```tsv
chapter_id	title	word_count	one_line_summary	volume	final_version	article_score	decision	threshold	hard_blockers	major_risks	minor_risks	longline_focus	ending_hook	finalized_at
```

**示例行**：

```tsv
ch005	河神借名	4268	宁无咎借校痕拆出河祭假案破口	第一卷·河妖卷	v2	88	pass	86	0	1	3	被抹掉的人名链|总册预审痕迹	名字异常	2026-04-12 10:23:43
```

## 统一守则

- 不写主观评价；不把猜测写成事实
- `planning/` 是事实性稳定层；`summaries/` 是连续性运行层
- 不自动写回 `planning/core/canon.md`
- rolling-summary 的"正文增量事实"只服务本章回看，不承担长期稳定事实暂存
- continuity-dashboard 只写当前状态
- stable-facts-dashboard 只收已定稿 / 已过冲突检验 / 长期约束 / 未接入 planning 的事实
- chapters_info.tsv 是轻量索引，不承载详细剧情或连续性细节
- 长线没有新推进时不硬写"推进"
- 术语服从 `planning/core/canon.md` / `planning/systems/institutions/` / `planning/systems/power-system/`

## Reason 代码表

| 短码 | 中文 | 触发 |
|---|---|---|
| `no_gate` | 未走门禁 | 第一条 shell 不是 `snapshot_gate.sh`；或先 head/rg/cat 了 summaries/manuscript 文件 |
| `gate_fail` | 门禁失败 | 门禁非 0 退出；`:<子码>:<detail>`，子码见 `_shared/snapshot_gate.sh` |
| `wrong_source` | 错源 | 事实源不是 review.md stable JSON + anti.md，而是回源 planning/summaries 或其他 |
| `other_ch_read` | 读他章 | 读了前章定稿 / 其他章节 review·proses·outlines / `planning/**` 原文件 |
| `old_version_read` | 读旧版 | 读了本章 `version<Y>-{raw,anti,review}.md`（Y ≠ 批准版 X） |
| `hist_snap_read` | 读历史快照 | 读了 `summaries/*-snapshots/` 下的历史快照 |
| `snapshot_body_read` | snapshot整读 | 整读了三层 snapshot 正文（允许 head 元数据） |
| `direct_write` | 直写summaries | LLM 用 apply_patch / cp / `>>` 直写 `summaries/**` 或定稿 |
| `apply_retry` | apply重试 | summary_apply.sh 失败后同 hash 重试；或分多次调用 |
| `apply_fail` | apply失败 | summary_apply.sh 返回非 0；`:<step>:<detail>` 附详情 |
| `claude_reread` | 重读CLAUDE | 手工 cat / sed / head 读了 `CLAUDE.md` |
| `script_reread` | 重读脚本 | 手工 cat / sed / head / rg / Read 读了 `summary_apply.sh`（历史教训：整读脚本烧 10KB+） |
| `skill_reread` | 重读skill | 手工 cat / sed / head / rg 读了本 SKILL.md（已由 skill 机制自动载入） |
| `non_pass` | 非批准稿 | review 不是批准稿（`hard_blockers > 0` 或 `decision != pass`）或 planning 冲突未决 |
