# Outline 阶段读取协议与 Snapshot 产出规范（分层版）

> 本文件定义 `chapter-outline` 阶段在分层 snapshot 架构下的读取规则、Layer 3 产出规范与失败处理。
> 下游 `chapter-draft` / `chapter-review` / `chapter-summary` 通过 `_shared/snapshot_gate.sh` 访问 `$CANON` / `$VOL_CTX` / `$CH_CTX` 三层。
> `chapter-humanize` 既不经门禁也不读三层，仅读 `versionX-raw.md`。

## 一、输入语义（分层 snapshot）

chapter-outline 阶段的 planning / summaries 输入**仅来自分层 snapshot**：

- **Layer 1**：`manuscript/snapshots/canon.snapshot.md`（全书硬事实）
- **Layer 2**：`manuscript/snapshots/<vol>.snapshot.md`（本卷设定 + 近期动态）
- **Layer 3**：`manuscript/chapters/<chapter_id>/outlines/outline_vN-context.md`（本阶段**产出**，见 §三）

Layer 1 / 2 由 Step 0 `rebuild_snapshots.sh` 幂等重建；agent 本阶段**不得**直接读 `planning/**` 或 `summaries/**` 原文件。Layer 3 收录"本章增量"——全局/卷级未覆盖但本章需要的内容（本章出场角色卡、本章额外 segment 文件等）。

## 二、读取规则

1. Step 0 shell 跑完后，先 `cat` Layer 1a（canon-core）+ 读取 Layer 2。读完足以产出 `outline_vN.md` 的本章决策。
2. Layer 1a 体积 ≤ 25KB，**允许整读**（`cat` 或等价）。
3. Layer 1b (canon-extended) 体积 ≤ 45KB，**禁止整读**；只在确实需要 concept/CAST_INDEX/systems README 时按 `rg -n '^## '` 锚点 + `sed -n` 局部读。
4. Layer 2 体积 ≤ 40KB，允许整读；如需锚点定位用 `rg -n '^## '` 取目录后 `sed -n` 局部读。
4. Layer 3 由本阶段**生成**；生成后 `tail` / `head -n 20` 抽查结构，不做阅读理解式回读。
5. **禁读路径（命中即本阶段 failed，必须在 snapshot `warnings` 自曝）**：
   - `CLAUDE.md`（已随 session 自动载入）
   - 任何 `planning/**`、`summaries/**` 原文件（事实源由 Layer 1/2 提供）
   - `NovelProject/.codex/skills/**` 与 `NovelProject/.claude/skills/**`（跨小说通用 skill）
   - `NovelTemplate/**`、兄弟小说目录（如 `掌诏/**`）
   - 未来章节的任何产物
   - `context/`（作者私有空间）
   - `manuscript/snapshots/` 下**非当卷**的 `vol<M>.snapshot.md`

## 三、Layer 3 产出规范

### 3.1 文件位置与命名

- 路径：`manuscript/chapters/chXXX/outlines/outline_vN-context.md`
- 与 `outline_vN.md` 1:1 绑定；outline 换版（v1 → v2）时 context 跟着换版
- **一经落盘下游视为 ground truth**，由下游 `snapshot_gate.sh` 做 hash 漂移校验

### 3.2 文件结构

固定两段：头部元数据 + 正文。

头部字段（全部必填）：

```
# chXXX context snapshot

generated_by: chapter-outline
generated_at: <ISO 8601 timestamp>
outline_version: vN
chapter_id: chXXX
volume: <数字，例 1>
canon_core_snapshot_hash: <Step 0 stdout CANON_CORE_SHA 的值，40 hex>
canon_ext_snapshot_hash: <Step 0 stdout CANON_EXT_SHA 的值，40 hex>
vol_snapshot_hash: <Step 0 stdout VOL_SHA 的值，40 hex>

source_manifest:
  - <Layer 3 收录的文件路径> (<range 说明>)
  - ...

warnings:
  - <string>  # 可能为空数组
```

`source_manifest` 要求：只列本 Layer 3 收录的 planning/** 文件（本章角色卡、segment-map 为本章追加但未进 Layer 2 的分段文件等），**不重复列出 Layer 1 / Layer 2 的源**。

`warnings` 要求：记录读取过程中的异常，如：
- `character card <name> not found`
- `segment-map override: read planning/<path> outside listed entries because <reason>`
- `ch<X> 未登记在 chapter-segment-map，本次全量回退`

### 3.3 正文序列化规则：shell 机械拼接

头部之后（`---` 分隔之后）的文件抄录段**必须通过 shell `cat` / `sed` 命令机械拼接产生**，严禁 LLM 再输出一遍当正文。

每段结构：

```
## <文件路径> (<range 说明>)
<shell 拼接的原文件内容，与原文件逐字节一致>
```

**硬约束**：

1. 每段 heading（`## <文件路径> (<range 说明>)`）由 LLM 通过 `echo` 或 heredoc 写入，与 `source_manifest` 条目**逐字一致**
2. heading 之后内容必须用 `cat <source> >> <snapshot>` 或 `sed -n '<a>,<b>p' <source> >> <snapshot>` 追加；禁止 LLM 重新键入 / 改写 / 缩写
3. 各段之间用 `echo "" >> ...` + `echo "---" >> ...` + `echo "" >> ...` 三行分隔
4. 拼接 cwd 为 `九州罪证簿/`；source 路径用仓库相对路径

### 3.4 Layer 3 收录范围

只装以下内容（全局/卷级不覆盖的本章增量）：

- 本章出场角色卡正文：从 `planning/characters/<name>.md` 拼入 2-4 份（依据 outline 本章出场清单）
- `chapter-segment-map.md` 为本章追加登记但未进 Layer 2 的分段文件（少数越界情况）
- 其他本章专属的 planning 小段引用

**不再装**（已被 Layer 1/2 覆盖）：canon、concept、master-case README/four-lines、CAST_INDEX、systems README、outline 瘦索引、vol overview、vol chapters、stable-facts、rolling-summary 近章详细、continuity 热区。

**Layer 3 目标体积 ≤ 10KB**；`wc -c` 超 15KB 视为收录越界。

### 3.5 两步工作流

**步骤 A：LLM 写头部骨架（~1KB）**

用 `Write` / `apply_patch` 创建 `outlines/outline_vN-context.md`，只写入头部元数据 + `---` 分隔符。头部 `volume` / `global_snapshot_hash` / `vol_snapshot_hash` 三字段**取自 Step 0 stdout 对应行的值**，不得留空或凭记忆填。

**步骤 B：shell 追加正文（~5-10KB，零 LLM 输出）**

对 `source_manifest` 每个条目按顺序一次 shell 命令完成 heading + 内容 + 分隔符的追加。

```bash
{
  echo ""
  echo "## planning/characters/ning-wujiu.md (full)"
  cat planning/characters/ning-wujiu.md
  echo ""
  echo "---"
  echo ""
  # ... 每个 source_manifest 条目一段
} >> manuscript/chapters/chXXX/outlines/outline_vN-context.md
```

### 3.6 共同纪律

- 两份产物（`outline_vN.md` + `outline_vN-context.md`）同版本同批；**先 snapshot 后 outline**
- 步骤 A 用**一次** Write/apply_patch（仅头部，~1KB）；步骤 B 一律用 shell append（`>>`）
- **硬验收**：`outline_vN-context.md` 本阶段允许的 `apply_patch` / `Write` 调用总数 = **1**（步骤 A）；超过即视为失败，删除 snapshot 重做
- 步骤 B 后 `wc -c` / `tail` 抽查；通过即视为 Layer 3 完成

### 3.7 同章改稿 v2+

- `cp outline_vN-context.md outline_v(N+1)-context.md`
- 修头部 `outline_version` / `generated_at` / `global_snapshot_hash` / `vol_snapshot_hash`（后两者需重新跑 Step 0 取值）
- 正文若 Layer 1/2 未变可沿用

### 3.8 失败处理

- Step 0 `rebuild_snapshots.sh` 非 0 → outline 阶段 failed，reason `rebuild_snapshots_failed:<stderr 首行>`；两份产物都不落盘
- 步骤 A 失败（头部写不出）→ outline 阶段 failed；已写部分清除
- 步骤 B 失败（某条 `cat` / `sed` 报错）→ 不 append 任何内容；整阶段失败；已写头部删除
- snapshot 全成但 outline 写失败 → snapshot 一并删除回滚
- 下游门禁检测到 hash 漂移 → 由下游报 `gate_fail:canon_snapshot_drift` / `vol_snapshot_drift`，交用户手动重跑 outline 生成新 Layer 3 头部 hash
