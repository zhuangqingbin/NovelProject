---
name: chapter-summary
description: >
  在《九州罪证簿》章节定稿后，增量更新 rolling summary、
  continuity dashboard、stable facts dashboard 与 `chapters_info.tsv`。
---

# 章节归档与摘要更新

> 维护共享连续性上下文；只处理定稿正文，不处理草稿。

## 本阶段读取硬纪律（最高优先级，违反即 failed）

> 本阶段**主要事实源**是当前章 **批准版** `version<X>-review.md` 的 stable JSON 块与 `version<X>-anti.md`（正文复制用）。
>
> 三层 snapshot 通过 `_shared/snapshot_gate.sh` 门禁访问，**仅用于元数据校验**（head 级），不读正文。`summaries/**` 是本阶段的写入目标，LLM **不直接写**，而是构造 `summary_apply.json` 由 `summary_apply.sh` 机械搬运；`planning/**` 一律禁读。

### 前置自检（任一失败即 failed）

0. **门禁调用**：第一条 shell 必须是 `read CANON_CORE CANON_EXT VOL_CTX CH_CTX < <(bash .codex/skills/_shared/snapshot_gate.sh <chapter_id> v<N>)`；失败填 `reason=gate_fail:<...>`
1. `test -f version<X>-review.md` + `test -f version<X>-anti.md` — 缺失即 failed
2. `rg -n '^```json' -A 200 version<X>-review.md` 截取 stable JSON；`schema_version` / `decision` / `metadata.chapter_id` 字段缺失即 failed

### 允许的读取

**当前章产物（本阶段核心）**
- `version<X>-review.md`：整读允许（文件固定 ~5KB，stable JSON 是本阶段唯一可靠字段源）
- `version<X>-anti.md`：允许 `head -n 3` 取标题 / 字数头；正文只在最终复制到定稿 `chXXX.md` 时一次性读入内存，不做"阅读理解"式重读

**三层 snapshot（仅 head 元数据）**
- `$CANON_CORE` / `$CANON_EXT` / `$VOL_CTX` / `$CH_CTX`：仅 `head -n 20` 做元数据校验（如 `chapter_id` / `volume` / `outline_version`）
- **禁止**整读三者正文段；事实由 review.md 的 stable JSON 覆盖

**summaries 当前状态读取（LLM 只读，不直写；shell 由 summary_apply.sh 更新）**
- `summaries/chapters_info.tsv`：允许 `tail -n 5`
- `summaries/rolling-summary.md`：锚点使用 `## 读取约定` / `## 前情压缩` / `## 近章详细` / `### ch0NN`；只读要增量更新的节尾部 + 本章对应锚点段；**禁止** `sed -n '1,<N>p'`
- `summaries/continuity-dashboard.md`：锚点使用 `## 热区` / `## 冷区`；默认只读 `热区` 尾部，命中旧贯穿线时才局部补读 `冷区`
- `summaries/stable-facts-dashboard.md`：文件较短，允许一次读入内存掌握现状；写由 summary_apply.sh 完成

### 绝对禁止读取的路径

- `planning/**`
- `summaries/rolling-summary-snapshots/**` / `continuity-snapshots/**` / `stable-facts-snapshots/**`（历史快照，仅供人工回查）
- 其他章节的 review / 评分 JSON / snapshot / raw / anti / 定稿正文
- 本章旧版 `version<Y>-review.md`（Y ≠ 批准版 X）
- 未来章节的任何产物

## 输入

- snapshot：`outlines/outline_vN-context.md`（planning/summaries 硬边界来源，含卷号、制度术语、canon 硬约束、角色卡、summaries 现状）
- 批准版正文冻结稿：`manuscript/chapters/chXXX/proses/versionX-anti.md`（**唯一正文来源**，含标题；定稿 `chXXX.md` 直接从此文件复制）
- 批准版评审稿：`manuscript/chapters/chXXX/proses/versionX-review.md`（评审报告 + JSON）
- 从批准版 review 读取：`metadata.chapter_id`、`metadata.volume`、`metadata.draft_version`、`metadata.body_word_count`、`metadata.outline_function`、`article_score`、`decision`、`threshold`、`hard_blockers_total`、`major_risks_total`、`minor_risks_total`、`top_actions`
- 现有 `summaries/rolling-summary.md`、`summaries/continuity-dashboard.md`、`summaries/stable-facts-dashboard.md`、`summaries/chapters_info.tsv`（按存在情况增量读取）
- 通则见 `_shared/guardrails.md`

snapshot 缺失视为 outline 阶段未完成，报错要求重跑 outline；本阶段不回源 planning/summaries。

**不读**：
- `planning/*`、原始 `summaries/*` 之外的文件 — 冲突信号写入 warn 交给用户，不自行回源
- 任何 `summaries/rolling-summary-snapshots/snapshot-after-ch*.md` / `continuity-snapshots/snapshot-after-ch*.md` / `stable-facts-snapshots/snapshot-after-ch*.md`（仅供人工历史回查）
- 前章定稿正文 `manuscript/chapters/ch*.md`、前章 `proses/version*-{raw,anti,review}.md`（前章已由 rolling-summary 近章详细与前情压缩代偿）
- 当前章旧版 `versionY-review.md`（Y ≠ 批准版 X）
- 其他章节的 review/附录

**门禁**：只处理已批准且 `hard_blockers = 0` 的定稿；与 `planning/` 冲突的 blocker 未解决时立即停止。

## 输出规则

1. **本阶段的第一条 shell 调用必须是门禁**（不是 head/cat/rg 任何 summaries 文件）：

   ```bash
   read CANON_CORE CANON_EXT VOL_CTX CH_CTX < <(bash .codex/skills/_shared/snapshot_gate.sh <chapter_id> v<N>)
   ```

   - 成功：$CANON_CORE / $CANON_EXT / $VOL_CTX / $CH_CTX 四变量就位，继续
   - 失败（非 0 退出）：本阶段 failed，`reason` 填 `gate_fail:<stderr reason>`
   - **严禁**先 `head` / `rg` / `cat` 任何 summaries/** 或 manuscript/** 文件（会触发 `first_shell_not_snapshot_gate` 自检失败）
2. 读取批准版 `version<X>-anti.md`（head 取标题 + 末段用于质检）与 `version<X>-review.md`（整读 ~5KB）；metadata/评分从 review.md stable JSON 块提取
3. review.md **整读一次**（结构短）；**不**用 `rg` / 分段 `sed` 切 JSON（shell quoting 易失败）
4. 现有 `summaries/rolling-summary.md` / `continuity-dashboard.md` / `stable-facts-dashboard.md` 按 head / rg 锚点局部读取当前状态，掌握"本章后应更新哪些条目"
5. 在内存中构造 **summary_apply.json**，字段定义：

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

6. JSON 写到临时文件（`/tmp/summary_apply_<chapter_id>.json`），然后**单次 shell 调用**：

   ```bash
   bash .codex/skills/chapter-summary/summary_apply.sh /tmp/summary_apply_<chapter_id>.json
   ```

7. 成功条件：stdout 出 `summary_apply_ok:<chapter_id>`。失败：stderr 以 `summary_apply_failed:` 开头 → 本阶段 failed，`reason` 填 `summary_apply_failed:<step>:<detail>`

8. **严禁以下行为**（违反即 failed，不得绕过）：
   - 使用 `apply_patch` 编辑 `summaries/**` 或定稿 `chXXX.md`（summary_apply.sh 已做机械搬运）
   - 手工 `cp` / `>>` 任何 summaries 目标或定稿
   - 分多次调用 summary_apply.sh（必须一次性）
   - `summary_apply_failed:` 后用相同或近似内容重试
   - 本阶段完成后再做 `diff` / `cmp` / `tail` / 回读修饰

9. 不处理 replace / rollback / rebuild_from_chXXX / 快照覆盖恢复 / 自动并入 `planning/`；同章已有旧记录或删章重同步时，先人工整理 `summaries/` 再重新触发本阶段

## 输出一：`summaries/rolling-summary.md`

四段式连续性摘要，固定结构：`读取约定` → `前情压缩` → `近章详细` → `归档详细`

- 默认读取区只有 `读取约定`、`前情压缩`、`近章详细`
- `归档详细` 仅在明确回查旧章时按 `chapter_id` 定点读取
- 已定稿 ≤ 5 章时：只维护 `近章详细`；尚无归档章节时 `前情压缩` 标题固定写 `前情压缩（暂无归档章节）`，正文固定写 `当前已定稿章节数未超过 5 章，暂不启用前情压缩。`；`归档详细` 固定写 `当前已定稿章节数未超过 5 章，暂无归档详细。`
- 已定稿 > 5 章时：最近 5 章进 `近章详细`；更早进 `归档详细`；`前情压缩` 覆盖所有归档范围并随新增定稿同步重写
- 旧章详细不删除，只从默认读取区移出
- `前情压缩` 只保留仍然有效的主线推进、关键反转、活跃伏笔、关系变化、知识边界变化；不引入正文未坐实的新推论
- 每章保留快照：`rolling-summary-snapshots/snapshot-after-chXXX.md`

## 输出二：`summaries/continuity-dashboard.md`

长线、知识边界、修行状态的"当前状态面板"，拆热区 / 冷区。

- 默认读取区只有热区；冷区只在命中旧线索、旧角色状态、旧能力边界时定点回查
- 热区条目：最近 5 章内发生过变化，或当前章明确继续追踪
- 冷区条目：仍成立，但最近 5 章无新增变化，且非当前章追踪重点
- 只增量修改受本章影响的条目；无变化区块保持原状
- 只写当前状态，不承接长期稳定事实（那部分写入 `stable-facts-dashboard.md`）
- 每章保留快照：`continuity-snapshots/snapshot-after-chXXX.md`

**本书字段**：
- 四条贯穿线（总册预审痕迹 / 被抹掉的人名链 / 被改写的山河归属链 / 宁无咎私人旧案链）当前状态
- 核心角色知识状态
- 宁无咎及关键角色修行 / 能力边界

## 输出三：`summaries/stable-facts-dashboard.md`

已定稿正文中已成立、长期约束后续写作、但尚未人工接入 `planning/` 的稳定事实暂存项。

**收录条件（须同时满足）**：
1. 已在定稿正文中明确坐实
2. 已通过 review 的 `planning/` 冲突检验
3. 会长期影响后续写法/身份/卷宗/修行/归属
4. 尚未人工写入 `planning/`

**规则**：
- 一条事实一个条目；新章补充证据时更新原条目
- 现有文件只读一次；内存中修订后一次写出
- 人工接入 `planning/` 后移除对应条目；历史由快照保留
- 不收章节流水、单章情绪、短时状态
- 每章保留快照：`stable-facts-snapshots/snapshot-after-chXXX.md`

文档头说明：

```md
> 本文件记录已定稿正文中已成立、长期约束后续写作、但尚未人工接入 planning 的稳定事实暂存项。
> 当前版本基于 ch001-chXXX。
```

固定区块：人物/身份 | 制度/卷宗/归属 | 修行/能力/代价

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

## 输出四：`summaries/chapters_info.tsv`

全书章节轻量索引，一章一行。

- 文件不存在时创建（先写表头）；新定稿追加末尾，不回写旧行
- 现有文件只读一次；内存中完成后一次写回
- 评分字段只认 review 稳定 JSON，不重新计算；缺失写 `NA`
- `one_line_summary` 15-35 字概括核心动作，不写主观评价
- `longline_focus` 写主推进贯穿线（两条用 `|` 连接）
- `ending_hook` 写章尾钩子类型或最短说明

| 列 | 来源 | 缺失处理 |
| --- | --- | --- |
| `chapter_id` | `metadata.chapter_id`；回退到路径 | — |
| `title` | `versionX-anti.md` 首行 `# 标题` / 大纲标题字段 | `无标题` |
| `word_count` | `metadata.body_word_count` | 与 `metadata.body_word_count` 同口径 |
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
