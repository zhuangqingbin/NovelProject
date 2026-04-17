---
name: chapter-draft
description: >
  基于批准版大纲生成《九州罪证簿》正文原稿，仅输出 `versionX-raw.md`。
---

# 章节正文原稿阶段

> 以批准版 `outline_vN.md` + `outline_vN-context.md`（snapshot）为唯一输入，输出 `manuscript/chapters/chXXX/proses/versionX-raw.md`。

## 本阶段读取硬纪律（最高优先级，违反即 failed）

> **本阶段是独立 session（新 session 启动，无 outline 记忆）**。outline 阶段的推理链不携带到本阶段；可用的事实源只有：
> 1. 门禁返回的 4 元组（见下方）
> 2. 本章批准版 `outline_vN.md`（整读）
> 3. 上一章定稿末尾 500-800 字
> 4. （revise v2+）同章 `versionX-1-review.md`
>
> 本阶段的**第一条 shell 调用**必须是门禁：
>
> ```bash
> read CANON_CORE CANON_EXT VOL_CTX CH_CTX < <(bash .codex/skills/_shared/snapshot_gate.sh <chapter_id> v<N>)
> ```
>
> 门禁成功 → `$CANON` / `$VOL_CTX` / `$CH_CTX` 三变量为允许读取的 planning/summaries 语境唯一路径。
> 门禁失败（非 0 退出）→ 本阶段 failed，result JSON 的 `reason` 填 `gate_fail:<stderr 中 reason>`；**不得**尝试任何修补（手改 snapshot、绕过 gate 直读 planning 等均视为违规）。

### 允许读取的路径

- `$CANON_CORE`（= `manuscript/snapshots/canon-core.snapshot.md`）：整读允许（Layer 1a 体积 ≤ 25KB），canon_break 判定基准
- `$CANON_EXT`（= `manuscript/snapshots/canon-extended.snapshot.md`）：**禁读整文件**（违反即 `redundant_read_canon_extended` failed）；draft 不需要世界观铺陈
- `$VOL_CTX`（= `manuscript/snapshots/<vol>.snapshot.md`）：整读允许；或 `rg -n '^## '` 取锚点后 `sed -n` 局部读（Layer 2 体积 ≤ 40KB）
- `$CH_CTX`（= `manuscript/chapters/<chapter_id>/outlines/outline_vN-context.md`）：整读允许（Layer 3 体积 ≤ 10KB）
- `manuscript/chapters/<chapter_id>/outlines/outline_vN.md`（本章大纲）
- 上一章定稿末尾 500-800 字（如存在；不读前章全文；不做全文 `rg`/`sed`/`cat`）
- 同章 `proses/versionX-review.md`（revise v2+ 时回读）

### 绝对禁止读取的路径

- 任何 `planning/**` 直读：事实源由门禁提供的 `$CANON` / `$VOL_CTX` 覆盖
- 任何 `summaries/**` 直读：同上
- `manuscript/snapshots/` 下的**非门禁返回**的文件（例如其他卷 snapshot）
- `context/`（作者私有空间）
- 其他章节的 outline / snapshot / raw / anti / review / 定稿正文
- 未来章节的任何产物
- `../.codex/skills/` 下任何 SKILL.md 的整读（风格 skill 如 `cw-prose-writing` / `writer-chendong` 由 skill 机制自然加载，不得 `cat` / `sed` 整读进上下文）

## 输入

- `outlines/outline_vN-context.md`（snapshot；结构见 `chapter-outline/read-protocol.md` §四）— planning/summaries 语境唯一来源
- 本章批准版 `outlines/outline_vN.md`
- 本章出场角色卡：从 snapshot 抄录的 `planning/characters/<name>.md` 段读取，不打开原文件；大纲未列清单时回退到 `CAST_INDEX.md` 按关键词筛选，仍不全量读
- 上一章定稿末尾 500-800 字（如存在；不读前章全文；不做全文 `rg`/`sed`/`cat`）
- （version2+）同章上一轮 `proses/versionX-review.md`（主输入，不可跳过）
- 执行硬数字与叙事/风格/修行/人物红线：`_shared/guardrails.md` 与 `CLAUDE.md` §一~§七——**后者 session 启动已自动载入，禁 `cat`/`sed`/`head` 重读**（违反即 failed，reason 填 `redundant_read_claude_md`）；本阶段通则见 `_shared/guardrails.md`

**不读**：`planning/*`、`summaries/*`、其他章节的 `versionX-review.md` 或其附录；不预读 `chapter-review` / `chapter-summary`。

**snapshot 不足时**：在本阶段产物 metadata 记录 `snapshot_insufficient: true` 与原因；不自行回源；交用户决定是否重跑 outline。snapshot 缺失视为 outline 阶段未完成，报错要求重跑 outline；本阶段不回源 planning/summaries。

## 输出规则

1. 确认批准版 `outline_vN.md` 存在；确认 snapshot `outline_vN-context.md` 可复用（snapshot 缺失即报错；同章连续轮次默认复用已读 snapshot，只有 `outline_vN` 换版才重读新的 `outline_v(N+1)-context.md`）
2. 从大纲「本章出场角色」清单锁定角色卡；从 snapshot 抄录的 `planning/characters/` 段读角色卡正文，不打开原文件
3. 读上一章定稿末尾 500-800 字（如存在）
4. 若当前是 `version2+`：先读同章上一轮 `versionX-review.md`，整理 Hard Blockers / Major Risks / Minor Risks / top_actions / previous_review_delta 为改稿清单；本轮逐项响应，不得只凭大纲自由重写
5. 有活跃配角修行戏时，自检该角色是否有可感知变化（成长/代价/裂缝/收束）
6. 调用 `../.codex/skills/cw-prose-writing/SKILL.md` 与 `../.codex/skills/writer-chendong/SKILL.md` 做风格指导——两个 skill **只存在于工作区根**，书级路径不存在，不得先试书级再回退；多试一次 = 确定性失败的 exec
7. 内存中完成全文预写 + 字数自校：
   - 字数口径：正文去所有换行 + 去标题行，按 Unicode 字符数统计；禁止 `awk length()`、`wc -c` 等字节口径
   - draft 安全区间：review 目标 `[x, y]` → draft `[x + (y-x)*0.1, y - (y-x)*0.1]`（例：`[3800, 5000]` → `[3920, 4880]`）
   - **最多 5 轮内存自校（强化早停闸门）**：每轮按字数口径重新统计；落入区间即视为本章写作完成，**严禁再进入下一轮**
   - 每一轮的触发是**条件闸门**，不是"本次任务的下一步"：
     - Round 1：内存预写完成后必跑
     - Round N（N ≥ 2）：当且仅当 Round N-1 的字数**仍超界**才触发
     - 任一轮字数落入区间 → 立即停止，后续轮次禁止触发；违反即 failed，reason = `self_check_overshoot`
   - 每轮调整红线：补写限于既有场景加细节，不得新增场景或改节拍；压缩限于既有场景删冗句/并句，不得删节拍或合并场景
   - 全部自校在同一次 LLM 响应内完成；**不得先落盘再读回改**（违反 `_shared/guardrails.md` §三 canonical 纪律）
   - 5 轮后仍超界仍正常落盘；由 humanize / review 按原流程处理，review 按 `metadata.body_word_count` 裁决
   - `versionX-raw.md` 头部 metadata 增加 `self_check_rounds: <1-5>`（实际跑了几轮）
8. 全文预写成形后一次性写入 `proses/versionX-raw.md`
9. 落盘后只做一次轻量检查；不做写后多轮自校循环；不因疑似长短在 review 前开 `versionX+1-raw.md` 或追加第二次长度调整
10. `versionX-raw.md` 是本轮唯一允许落盘的 raw 发布稿，不是试错草稿；当前版 raw 不成立时只能在内存中压缩重排后再写同一份；对应 review 生成前不得创建 `versionX+1-raw.md`
11. 只有上一轮完成 `chapter-review` 并落出 `versionX-review.md`、且用户要求继续修改时，才开启 `version2-raw.md` 等新 version；开启 `version2+` 必须响应上一轮 blocker/主要风险/优先修改建议
12. 术语：`versionX` 是文件前缀，不等于正式评审次数；完成一次 `chapter-review` 才算消耗 1 次正式评审；外部"最多 N 轮/N 次审阅/review budget = N"一律解释为最多 N 次正式 `chapter-review`
