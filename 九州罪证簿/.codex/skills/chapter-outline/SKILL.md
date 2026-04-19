---
name: chapter-outline
description: >
  写《九州罪证簿》章节大纲。用于新写、重做，或流水线进入 outline 阶段。
---

# 章节大纲阶段

- 输入：`planning/**` / `summaries/**`（按 `read-protocol.md` 白名单，经 rebuild 过滤）+ 上一章定稿末尾 500-800 字
- 输出：`manuscript/chapters/chXXX/outlines/outline_v<N>.md` 与 `outline_v<N>-context.md`（snapshot）
- 不进入：正文 / 清洗 / 评审 / 摘要

## 硬纪律

1. **第一条 shell 必须是** `bash .codex/skills/chapter-outline/rebuild_snapshots.sh <chapter_id>`；不得先 cat/sed/rg 任何 SKILL.md 或 read-protocol.md。`no_rebuild[未跑rebuild]`
2. rebuild 脚本非 0 退出 → failed，reason 填 `rebuild_fail[rebuild失败]:<stderr 首行>`；不得手工补源或绕过脚本直读 planning。`rebuild_fail`
3. **Layer 3 头部必须严格 flat YAML**：无 `## Meta` 段、无 `- ` 前缀、无 markdown bullet；必填 8 字段：`chapter_id` / `volume:<纯数字>` / `generated_by` / `generated_at` / `outline_version` / `canon_core_snapshot_hash` / `canon_ext_snapshot_hash` / `vol_snapshot_hash`。字段缺失/格式错 → 下游 gate 会报相应漂移。`l3_schema_break[L3schema错]`
4. **Layer 3 正文段（`---` 之后）必须 shell 机械拼接**：`{ echo heading; sed -n 'a,bp' source; echo; echo '---'; } >> snapshot`。禁 `sed -n '1,Np' <file>` 让 LLM 读一遍再凭记忆写回——这是 token 翻倍的元凶。`planning_reread[重读planning]`
5. **前章取读**：仅 `tail -c 1500 manuscript/chapters/ch0(N-1).md`（约 500-800 汉字）；禁前章全文 sed/cat/head、禁 rg 扫前章；禁读其他章节 `outlines/**` / `proses/**`。`other_ch_read[读他章]`
6. `CLAUDE.md` session 启动已自动载入，禁 `cat`/`sed`/`head` 重读。`claude_reread[重读CLAUDE]`
7. 只调 `cw-brainstorming` 做脑暴；不调 generic `brainstorming`；不加载 `writer-chendong`（仅 draft 用）。`wrong_skill[误调skill]`
8. 共享 skill（`cw-brainstorming` / `humanizer-zh` / `writer-chendong` 等工作区级 SKILL.md）由 skill 机制自动加载，**禁手工 `cat`/`sed`/`head`/`rg`/Read** 任何 `/Users/qingbin.zhuang/Personal/NovelProject/.codex/skills/**/SKILL.md` 或跨小说 `../<novel>/.codex/skills/**`。历史教训：22:43 跑手动 cat `cw-brainstorming/SKILL.md` 把 outline 从 89k 推到 172k。`shared_skill_reread[重读共享skill]`
9. `outline_v<N>.md` 必须**一次 Write 落盘**，不得多轮 `apply_patch` / 增量追加大纲本体；允许 Write 后最多一次定点 patch 修错字。迭代式 patch 会把已写内容重复带进上下文，是 outline token 翻倍的直接元凶。`incremental_patch[多轮patch]`

## 读取边界

**允许**（都经 `read-protocol.md` 规定的白名单）

- `planning/**` / `summaries/**` — 按 `chapter-segment-map.md` 白名单 + 角色卡筛选；越界读必须在 snapshot `warnings` 明文自曝
- 上一章 `manuscript/chapters/ch0(N-1).md` — 仅 `tail -c 1500`
- rebuild 脚本的 stdout 三个 SHA + VOL 值

**禁读**

- `planning/**` / `summaries/**` 的**白名单外**路径（若需越界写入 warnings）
- `CLAUDE.md`（已自动载入）
- 其他章节的 `outlines/**` / `proses/**` / `chXXX.md` 定稿
- 未来章节的任何产物
- `manuscript/snapshots/` 下非当卷的 `vol<M>.snapshot.md`
- `context/`（作者私有空间）
- 跨小说 / 跨工作区目录（`../NovelTemplate/**` / 兄弟小说目录等）
- 工作区共享 skill 目录（`/Users/qingbin.zhuang/Personal/NovelProject/.codex/skills/**/SKILL.md` / `../<novel>/.codex/skills/**`）—— skill 机制已自动加载

## 执行流程

### Step 0：rebuild snapshots

```bash
bash .codex/skills/chapter-outline/rebuild_snapshots.sh <chapter_id>
```

脚本幂等重建：

- `manuscript/snapshots/canon-core.snapshot.md`（Layer 1a，全书硬事实）
- `manuscript/snapshots/canon-extended.snapshot.md`（Layer 1b，系统扩展）
- `manuscript/snapshots/<vol>.snapshot.md`（Layer 2，本卷设定 + 近期动态）

stdout 输出四行，agent **必须**读取并保留用于 Step A 头部：

```
CANON_CORE_SHA=<40 hex>
CANON_EXT_SHA=<40 hex>
VOL_SHA=<40 hex>
VOL=<vol1|vol2|...>
```

脚本失败即 failed，reason `rebuild_fail[rebuild失败]:<stderr 首行>`。

### 写前清单（v1 强制；v2+ 沿用 v1 已读内容 + v1 snapshot，不重做）

1. 完整读 `read-protocol.md`，按其 §一~§三 读 planning/summaries
2. 补读本章出场角色卡正文
3. 读上一章定稿末尾 500-800 字（如存在）
4. 只调 `cw-brainstorming` 做脑暴与节拍捕捉

### Step A：Layer 3 头部

Write 一次生成 `outline_v<N>-context.md` 头部（~1KB）——固定 flat YAML + `source_manifest` + `warnings` + `---` 分隔：

```
# chXXX context snapshot

generated_by: chapter-outline
generated_at: <ISO 8601>
outline_version: v<N>
chapter_id: chXXX
volume: <VOL 去 "vol" 前缀的纯数字，例 vol1 → 1>
canon_core_snapshot_hash: <CANON_CORE_SHA 值>
canon_ext_snapshot_hash: <CANON_EXT_SHA 值>
vol_snapshot_hash: <VOL_SHA 值>

source_manifest:
  - <path> (<range 说明>)

warnings:
  - <string>  # 可空数组
```

### Step B：Layer 3 正文段（shell 机械拼接）

每段结构：

```bash
{ echo "## <path> (<range>)"; sed -n '<a>,<b>p' <path>; echo; echo '---'; } >> outline_v<N>-context.md
```

严禁先 `sed -n '1,220p' <file>` 让 LLM 读一遍再凭记忆写回——违反 `planning_reread[重读planning]`。

### Step C：大纲本体

1. 只允许回看已落盘的 snapshot 与上一章尾段；不得回源 `planning/**` / `summaries/**`
2. 写 `outline_v<N>.md`（N 从 1 起）；活跃配角修行场面可记"配角修路信号"（展示/成长/代价/裂缝/收束）
3. 大纲末尾附 4 个固定小节（下游 draft / review 只看 outline_v<N>.md，不再自行读前章 / canon_extended；outline 是这两项信息的唯一入口）：
   - **本章出场角色**：逐行清单
   - **建议 segment-map 条目**：`chXXX: master-case/x.md, institutions/y.md, power-system/z.md`（不确定写 `?`）
   - **前章尾段衔接**（若存在前章）：整段抄 `tail -c 1500 manuscript/chapters/ch0(N-1).md` 的输出；≤ 800 汉字；不做总结或改写，保持原文以便 draft/review 直接对齐上一章末态
   - **本章术语速查**（≤ 1KB，10-15 条）：
     - 本章涉及的**硬术语当前标准说法**（如 `归真炁`（不是归真之力）/ `核卷修` / `待核` / `落簿` / `丙一` 批位等）
     - 本章出场角色的**声音指纹关键词**（每人 1-2 条，如"宁无咎：冷、短句、少主语"）
     - 本章涉及的**制度流程关键节点**（如"本章触发的是待核→落簿卡点，不进焚卷"）
     - 来源：snapshot 抄录的 canon / CAST_INDEX / systems 段（outline 能看到 canon-extended 的局部，draft 看不到，必须在这里显式传递）
4. 等待用户决策。**未经批准不进入正文阶段**

### v2+ 改稿

- 沿用 v1 已读内容与 v1 snapshot
- `cp outline_v<N>-context.md outline_v<N+1>-context.md`；头部只改 `outline_version` 与 `generated_at`
- 再写 `outline_v<N+1>.md`；正文沿用 v1 snapshot，**不重读 planning**

## Canonical 写入纪律（通则见 `_shared/guardrails.md`）

- `outline_v<N>.md` + `outline_v<N>-context.md` 同版本同批：先 snapshot 后 outline，只成一个即视为失败
- 两份文件落盘即冻结；修改新建 v<N+1>
- snapshot 步骤 B 失败 → 删已写头部，outline 不落盘
- snapshot 全成但 outline 写失败 → snapshot 一并删除回滚
- snapshot 落盘后做一次 `wc -c` 或 `tail` 抽查即完成；不回读循环

## Reason 代码表

| 短码 | 中文 | 触发 |
|---|---|---|
| `no_rebuild` | 未跑rebuild | 第一条 shell 不是 `rebuild_snapshots.sh` |
| `rebuild_fail` | rebuild失败 | 脚本非 0 退出；`:<stderr 首行>` 附详情 |
| `l3_schema_break` | L3schema错 | Layer 3 头部不是严格 flat YAML / 缺 8 必填字段 |
| `planning_reread` | 重读planning | 正文段用 `sed -n '1,Np'` 让 LLM 读后写回，未走 shell 机械拼接 |
| `other_ch_read` | 读他章 | 读了其他章节的 outlines/proses/chXXX.md 定稿，或前章做了 rg / 整文 sed |
| `claude_reread` | 重读CLAUDE | 手工 cat / sed / head 读了 `CLAUDE.md` |
| `wrong_skill` | 误调skill | 用了 generic `brainstorming` 或加载了 `writer-chendong` |
| `shared_skill_reread` | 重读共享skill | 手工 cat / sed / head / rg / Read 了 `/Users/qingbin.zhuang/Personal/NovelProject/.codex/skills/**/SKILL.md` 或跨小说共享 skill |
| `incremental_patch` | 多轮patch | `outline_v<N>.md` 通过多轮 `apply_patch` 迭代写入，而不是单次 Write |
