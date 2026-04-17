---
name: chapter-outline
description: >
  写《九州罪证簿》章节大纲。用于新写、重做，或流水线进入 outline 阶段。
---

# 章节大纲阶段

> 输出 `manuscript/chapters/chXXX/outlines/outline_vN.md` + `outline_vN-context.md`（snapshot）。不进入正文、清洗、评审或摘要。

## 输入

- 读取协议与 snapshot 产出规范：`chapter-outline/read-protocol.md`（planning/summaries 读取范围、角色卡筛选、snapshot 结构、shell 机械拼接规则）
- 上一章定稿末尾 500-800 字（仅核衔接，不读前章全文，不做全文 `rg`/`sed`/`cat`）
- 本章出场角色卡：按 read-protocol 的角色读取规则补读
- 执行硬数字（字数、场景节拍、推进条、钩子类型）见 `_shared/guardrails.md`；叙事 / 风格 / 修行 / 人物红线在 `CLAUDE.md` §一~§七——**session 启动已自动载入，禁止再用 `cat` / `sed` / `head` 重读该文件**（违反即 failed，reason 填 `redundant_read_claude_md`）

## 写前清单（首次进入本章强制全做）

1. 完整读取 `read-protocol.md`，执行其中 §一~§三 规定的 planning/summaries 读取
2. 补读本章出场角色卡正文
3. 读上一章定稿末尾 500-800 字（如存在）

同章改稿（v2+）不重做清单；沿用 v1 已读内容与 v1 snapshot。只有换章才重跑。

## Step 0：分层 snapshot 重建（硬纪律，跳过即 failed）

本阶段的**第一条 shell 调用**必须是：

```bash
bash .codex/skills/chapter-outline/rebuild_snapshots.sh <chapter_id>
```

该脚本幂等重建：

- `manuscript/snapshots/canon.snapshot.md`（Layer 1，全书硬事实）
- `manuscript/snapshots/<vol>.snapshot.md`（Layer 2，本卷设定 + 近期动态）

并向 stdout 输出三行：

```
CANON_CORE_SHA=<40 hex>
CANON_EXT_SHA=<40 hex>
VOL_SHA=<40 hex>
VOL=<vol1|vol2|...>
```

**必须读取并保留这三个值**，用于步骤 A 写入 Layer 3 头部（见下方字段清单）。

**失败处理**：
- 脚本非 0 退出 → outline 阶段 **failed**，result JSON 的 `reason` 字段填 `rebuild_snapshots_failed:<stderr 首行>`
- 不得尝试手工补齐缺失源文件；不得跳过本步骤直接读 `planning/**` 或 `summaries/**`
- 违反（跳过 Step 0、绕过脚本直读 planning）即 failed，`reason` 填 `skipped_step0_read_planning`

## Step A 头部新增字段（与 read-protocol.md §4.2 同步）

outline LLM 在步骤 A（Write 落盘 snapshot 头部）时，头部元数据字段**必须包含**以下三个新字段，取值即 Step 0 stdout 的对应行：

```
volume: <VOL 去掉 "vol" 前缀的纯数字，例 vol1 -> 1>
canon_core_snapshot_hash: <CANON_CORE_SHA 的值>
canon_ext_snapshot_hash: <CANON_EXT_SHA 的值>
vol_snapshot_hash: <VOL_SHA 的值>
```

这三个字段供下游门禁 `snapshot_gate.sh` 做 hash 漂移校验。缺字段 → 下游 stage 将报 `gate_fail:volume_header_missing` / `gate_fail:canon_snapshot_drift` / `gate_fail:vol_snapshot_drift`。

---

## 输出规则

1. 创建 `manuscript/chapters/chXXX/outlines/` 与 `proses/`
2. 执行上节「写前清单」
3. **先落 snapshot，再写大纲**（完整规范见 `read-protocol.md` §四）：
   - 步骤 A：用 Write 一次性生成 `outline_vN-context.md` 头部（元数据 + `source_manifest` + `warnings` + `---` 分隔符，~1KB）
   - 步骤 B：用 shell `{ echo heading; cat/sed source; echo; echo ---; } >> outline_vN-context.md` 机械拼接正文。**严禁** LLM 把 planning 内容重输出当正文——违者本阶段慢 10x、token 翻倍
4. snapshot 落盘成功后方可进入大纲写作；大纲写作只允许回看已落盘的 snapshot 与上一章尾段，**不得回源 `planning/*` 或 `summaries/*`**
5. **只调用 `cw-brainstorming`** 做脑暴与节拍捕捉；不调用 generic `brainstorming`；不加载任何风格 skill（`writer-chendong` 仅 `chapter-draft` 使用）
6. 写入 `outline_vN.md`（N 从 1 起）。活跃配角修行场面可记"配角修路信号"（展示/成长/代价/裂缝/收束）
7. 大纲末尾附：
   - 「本章出场角色」清单（逐行列）
   - 「建议 segment-map 条目」：`chXXX: master-case/x.md, institutions/y.md, power-system/z.md`（不确定写 `?`）
8. 等待用户决策。修改意见时基于上一版生成 `outline_v(N+1).md`，同步产出 `outline_v(N+1)-context.md`：
   - `cp outline_vN-context.md outline_v(N+1)-context.md`
   - 只改头部 `outline_version` 与 `generated_at`；正文沿用 v1 snapshot，**不重读 planning**
   - 再写 `outline_v(N+1).md`
9. 未经用户明确批准，绝不进入正文阶段

## Canonical 写入纪律

通则见 `_shared/guardrails.md`。补充：

- `outline_vN.md` + `outline_vN-context.md` 同版本同批；先 snapshot 后 outline，只成一个即视为失败
- 两份文件一经落盘即冻结；修改新建 v(N+1)
- snapshot 步骤 B 失败 → 删除已写的 snapshot 头部，outline 不落盘
- snapshot 全成但 outline 写失败 → snapshot 一并删除回滚
- snapshot 落盘后做一次 `wc -c` 或 `tail` 抽查即完成；不做回读循环
