---
name: chapter-draft
description: >
  基于批准版大纲生成《九州罪证簿》正文原稿，仅输出 `versionX-raw.md`。
---

# 章节正文原稿阶段

- 输入：批准版 `outline_v<N>.md`（含末尾「前章尾段衔接」+「本章术语速查」）+ `outline_v<N>-context.md`（snapshot）+ 门禁 4 元组的 `$CANON_CORE` / `$VOL_CTX` / `$CH_CTX`（**`$CANON_EXT` 只拿路径不读内容**）；revise v2+ 再加同章 `version<prev>-review.md`（local 模式再加 `version<prev>-anti.md`）
- 输出：`manuscript/chapters/chXXX/proses/version<N>-raw.md`
- 本阶段为**独立 session**：无 outline 记忆

## 硬纪律

1. **第一条 shell 必须是门禁**：`read CANON_CORE CANON_EXT VOL_CTX CH_CTX < <(bash .codex/skills/_shared/snapshot_gate.sh <chapter_id> v<N>)`。`no_gate[未走门禁]`
2. 门禁非 0 退出 → failed，reason `gate_fail:<xxx>:<detail>`（见 snapshot_gate 的 reason 族）。不得手改 snapshot 或绕过直读 planning。`gate_fail[门禁失败]`
3. **禁读 `$CANON_EXT`**（任何形式：整读 / 锚点局部 / rg 均不允许）；canon-extended 的信息 outline 阶段已按需抄录进 `outline_v<N>.md` 的「本章术语速查」段。`canon_ext_read[读canon_ext]`
4. 禁读 `planning/**` / `summaries/**` 原文件；事实源 = `$CANON_CORE` + `$VOL_CTX` + `$CH_CTX` + `outline_v<N>.md`。`other_ch_read[读他章]` / `gate_fail` 族
5. **禁读前章任何内容**：前章尾段已由 outline 阶段抄录到 `outline_v<N>.md` 「前章尾段衔接」段；draft 不直接读 `manuscript/chapters/ch0(N-1).md`、不 `tail -c`、不 rg 扫前章、不读其他章节 `outlines/**` / `proses/version*-{raw,anti,review}.md` / `chXXX.md` 定稿。`other_ch_read[读他章]`
6. `CLAUDE.md` session 启动已自动载入，禁 `cat`/`sed`/`head` 重读。`claude_reread[重读CLAUDE]`
7. **revise v2+**：必读 `version<prev>-review.md`，按其 stable JSON `revise_mode` 分岔（见 §Revise mode）。local 模式允许读 `version<prev>-anti.md`；restructure 模式禁读 anti / raw。`anti_in_restr[重写读anti]`（违反 restructure）、`local_overscope[局部超界]`（local 行数变动 > 20%）
8. 落盘前在内存中过 §落盘前自查（9 条 hard_blockers + 4 主打维度）。`self_check_skip[跳过自查]`
9. 字数自校最多 5 轮；任一轮落入安全区即停，不得再触发。`self_check_over[自校超轮]`
10. `version<N>-raw.md` 是本轮唯一允许落盘的 raw；当前版 raw 不成立时只能在内存中压缩重排后再写同一份。对应 review 生成前禁开 `version<N+1>-raw.md`。`extra_raw[越轮建raw]`

## 读取边界

**允许**

- `$CANON_CORE` — 整读（Layer 1a ≤ 25KB，canon_break 判定基准）
- `$VOL_CTX` — 整读或 `rg -n '^## '` + `sed -n` 局部读（Layer 2 ≤ 40KB）
- `$CH_CTX`（= `outlines/outline_v<N>-context.md`）— 整读（Layer 3 ≤ 10KB）
- `manuscript/chapters/<chapter_id>/outlines/outline_v<N>.md` — 本章大纲（末尾含「前章尾段衔接」+「本章术语速查」，前章衔接与术语对齐唯一来源）
- `version<prev>-review.md`（revise v2+ 必读）
- `version<prev>-anti.md`（仅 revise v2+ 且 `revise_mode=local`）

**禁读**

- `$CANON_EXT` — **任何形式都禁**（整读 / 锚点 / rg 均不允许）；canon-extended 的信息 outline 已按需抄入「本章术语速查」
- 任何 `planning/**` / `summaries/**` 直读
- `manuscript/snapshots/` 下非门禁返回的文件
- `context/`（作者私有）
- 前章 `manuscript/chapters/ch0(N-1).md` 定稿（含 `tail -c` / `head` / `rg`）；前章尾段见 outline 的「前章尾段衔接」段
- 其他章节的 `outlines/**` / `proses/**` / `chXXX.md` 定稿
- 未来章节任何产物
- `version<prev>-raw.md` / 其他 version（非本轮 raw，非 revise v2+ 的批准版 review/anti）
- `../.codex/skills/**` 的 SKILL.md 整读（`cw-prose-writing` / `writer-chendong` 由 skill 机制自然加载）

**snapshot 不足时**：在 raw metadata 记 `snapshot_insufficient: true` + 原因；不自行回源 planning；交用户决定是否重跑 outline。

## 执行流程

1. 门禁调用（硬纪律 #1-2）——4 元组就位
2. 从大纲「本章出场角色」清单锁角色卡；从 snapshot 抄录的 `planning/characters/` 段读正文（不打开原文件）
3. 读 `outline_v<N>.md` 末尾的「前章尾段衔接」+「本章术语速查」两段作为前章衔接与术语对齐依据（如存在）；禁直接读前章 `chXXX.md`
4. **revise v2+**：读 `version<prev>-review.md`，提取 Hard Blockers / Major Risks / Minor Risks / top_actions / previous_review_delta 为改稿清单；按 `revise_mode` 走 §Revise mode 对应分岔
5. 活跃配角修行戏：自检该角色可感知变化（成长 / 代价 / 裂缝 / 收束）
6. 调 `cw-prose-writing` + `writer-chendong` 做风格指导（两 skill **只在工作区根**；不得先试书级路径再回退）
7. 内存中完成全文预写 + 字数自校（见 §字数自校）+ 落盘前自查（见 §落盘前自查）
8. 全文成形后一次性写入 `proses/version<N>-raw.md`；头部 metadata 加 `self_check_rounds: <1-5>`、`revise_mode_resolved`（revise 时）、`self_check_blocker_hit`（命中未修时）
9. 落盘后只做一次轻量检查；不做写后多轮自校；不在 review 前开 `version<N+1>-raw.md`

**v2+ 定义**：只有上一轮完成 `chapter-review` 并落出 `version<prev>-review.md` 且用户要求继续修改，才开 `version2-raw.md` 等；必须响应上一轮 blocker / 主要风险 / top_actions。

**术语**：`versionX` 是文件前缀，不等于正式评审次数；完成一次 `chapter-review` 才算 1 次正式评审。

## Revise mode 执行规则（version2+）

上一轮 review 的 stable JSON `revise_mode` 字段决定本轮 draft 行为。不自由选择。判定规则见 `chapter-review/SKILL.md` §判 revise_mode。

### local 模式 — 局部修

**读**：`version<prev>-review.md`（改稿清单）+ `version<prev>-anti.md`（**基准稿**，未 flagged 段落逐字保留）

**写**：本版 raw = prev anti 逐段复制 + 对 flagged 段落定向改写
- 总行数变动 ≤ 20%（超过即 `local_overscope[局部超界]`）
- 保持 prev anti 的叙事调门、视角、人物声音
- 不新开场景、不合并场景、不改节拍

**禁**：禁读 `version<prev>-raw.md`；禁脱离 top_actions 做"顺手改"

### restructure 模式 — 重写

**读**：`version<prev>-review.md`（改稿清单）

**写**：依 outline + review 重写整章；场景结构 / 节奏 / 视角可重新安排；所有 blocker 与 major_risk 必须在本版闭环

**禁**：禁读 `version<prev>-anti.md` / `version<prev>-raw.md`（`anti_in_restr[重写读anti]`）

### 字段缺失 / unknown

无 stable JSON / 无 `revise_mode` / 值不属于 `{"local","restructure",null}` → 视为 `restructure`（保守兜底）；不阻断本阶段，但 raw metadata 记 `revise_mode_resolved: restructure_fallback`。

## 字数自校

- **硬目标（来自 `_shared/guardrails.md` §一）**：review 裁决区间 **4000-5500 汉字**
- **draft 安全区间**：**4150-5350 汉字**（两端各向内收 10%，避免压在边界被 review 踢出来）
- **口径**：正文去所有空白 + 跳 YAML frontmatter 块 + 跳标题行，按 Unicode 字符计数；由共享脚本 `.codex/skills/_shared/body_chars.sh` 唯一裁决。**禁** `wc -m` / `wc -c` / `awk length()` 等任何替代公式
- **流程**：
  1. 内存中完成全文预写
  2. 内存中估一次字数；**不在安全区**（< 4150 或 > 5350）→ 在同一响应内补/压
  3. 重复步骤 2 直至字数落入安全区，**最多 5 轮**；每轮必须真正调整正文，不得只"重新估算"不改动
  4. 写 `version<N>-raw.md`
  5. **落盘后允许运行一次精算命令**（guardrails §二）作为落盘锚点：
     ```bash
     bash .codex/skills/_shared/body_chars.sh manuscript/chapters/<chapter_id>/proses/version<N>-raw.md
     ```
  6. 精算值落在 4150-5350 → 完事；落在 4000-4150 / 5350-5500 的"边缘区" → 落盘 metadata 记 `self_check_word_count_gray:<实际值>`（已在 review 硬区间内，可通过）；**超出 4000-5500 硬区间** → 用 `Edit` 做一次定点补/压后再精算一次；再超仍按现状落盘但 metadata 记 `self_check_blocker_hit: ["length_out_of_range:<实际值>"]`，交给 orchestrator 字数门禁 / review 处理
- **每轮调整红线**：补写限于既有场景加细节；压缩限于既有场景删冗句/并句；禁新增场景、删节拍、合并场景
- 精算**每个 raw 文件仅运行一次**（+ 超界修订后最多一次复算），禁循环

## 落盘前自查（9 条 hard_blockers + 4 主打维度）

raw 落盘前在内存中过一遍（与字数自校同批次）。任一条命中 → 在**同一响应内**修订；最多 2 轮自查。2 轮仍命中仍落盘，但 metadata `self_check_blocker_hit` 记命中项（JSON 数组，如 `["canon_break:归真炁 写成归真之力"]`）。

自查是**定点查错改错**，不是重写。发现 hard_blocker 要大改结构时，在 metadata 记 `self_check_structural_issue: true` 按现状落盘，由 review 升级处理；不得借自查之名整章重写脱离 outline。

### 9 条 hard_blockers

1. **length_out_of_range** — 正文字数不在 outline 区间（已由字数自校覆盖，不重复查）
2. **institution_flow_error** — 三司分工 / 州册与总册关系 / 待核·落簿·封卷·焚卷流程写错；"定案=改地"后果写虚
3. **canon_break** — 与 `$CANON_CORE` / `$VOL_CTX` 抄录事实正面冲突；卷级推进 / 势力归属 / 人物定位写反；**硬术语乱换**（归真炁 / 核卷修 / 总册预审 / 总簿 / 总册库 / 州册 / 落簿 / 待核 / 校痕·还名·驳判·追脉·覆州·定天）
4. **power_system_violation** — 修路主场 / 六境三档 / 核卷修公式 / 破境代价 / 能力边界写错；宁无咎离案离卷正面碾压
5. **breakthrough_logic_violation**（仅破境章）— 未满足"埋感知→撬动→改写"三步或"锚点/校正/返流/代价"四条件；破境写成想明白就升级
6. **knowledge_leak** — 角色越级知道信息；推测写成坐实；深层答案抢跑
7. **character_break** — 宁无咎 / 卫听雪 / 关键角色明显失真（声音指纹 / 知识状态 / 动机）
8. **longline_detachment** — 脱钩总母案；四条贯穿线（总册预审痕迹 / 被抹人名链 / 山河归属链 / 宁无咎私人旧案链）完全不在场；情感段脱离卷宗形成"停案谈恋爱"
9. **draft_incomplete** — 占位 / 断场 / 待补 / 重复段 / 未写完 / 功能缺失

### 4 主打维度死线（低于 3.5/5 即 review 大概率判 revise）

- **制度链与正典一致性**（权 18，最重）：三司 / 州册 / 总册写准；制度压迫落到卷宗状态 / 批印 / 焚卷流程
- **角色声音与关系逻辑**（权 14）：主要人物四层（表面 / 动机 / 亏欠 / 转向）不被压扁；结果派（卫听雪）与证据派（宁无咎）互相校正
- **修行体系与能力边界**（权 13）：核卷修公式、五条修路克制、破境证据链
- **知识状态与信息揭示控制**（权 13）：角色视角隔离；公开 / 证据 / 推断 / 深层答案四层分清

## Reason 代码表

| 短码 | 中文 | 触发 |
|---|---|---|
| `no_gate` | 未走门禁 | 第一条 shell 不是 `snapshot_gate.sh` |
| `gate_fail` | 门禁失败 | 门禁非 0 退出；`:<子码>:<detail>`，子码见 `_shared/snapshot_gate.sh` |
| `canon_ext_read` | 读canon_ext | 以任何方式读了 `$CANON_EXT`；所需信息应由 outline「本章术语速查」传递 |
| `other_ch_read` | 读他章 | 读了其他章节 outlines/proses/定稿；或前章做了 rg / 整文 sed |
| `claude_reread` | 重读CLAUDE | 手工 cat / sed / head 读了 `CLAUDE.md` |
| `anti_in_restr` | 重写读anti | restructure 模式读了 `version<prev>-anti.md` / `-raw.md` |
| `local_overscope` | 局部超界 | local 模式总行数变动 > 20% |
| `self_check_skip` | 跳过自查 | raw 落盘前未做 §落盘前自查 |
| `self_check_over` | 自校超轮 | 字数自校超过 5 轮 / 落入区间后仍触发 |
| `extra_raw` | 越轮建raw | review 生成前创建了下一 version 的 raw |
