# 《九州罪证簿》skill 上下文预算与 summaries 分层重构设计稿

日期：2026-04-15

## 目标

本稿只处理《九州罪证簿》现有本地 skill 的上下文预算问题，不做 NovelTemplate 抽象，不做跨小说统一改造。

本轮目标：

- 降低 `chapter-draft` / `chapter-review` / `chapter-pipeline` 的默认上下文体积
- 重构 `summaries/` 的运行层结构，让历史信息保留但不再默认全量喂给模型
- 把高重复的 guardrails 收回共享层，减少多份 skill 的规则膨胀
- 在不改 `planning/` 人工稳定层的前提下，提升读取纪律的一致性和可维护性

---

## 问题定义

当前链路的核心问题不是流程方向错误，而是默认上下文读取过宽、规则重复过多。

主要症状：

1. `_shared/context-baseline.md` 仍把 `planning/story/outline.md` 与三个 `summaries/*.md` 视为平面共享输入
2. `chapter-summary` 仍把 `rolling-summary.md` 维护成“一章一区块、永久线性追加”的文件
3. `chapter-draft` / `chapter-review` / `chapter-pipeline` 没有对 `summaries/` 的“默认读取层”和“回查层”做硬约束
4. 长度控制、canonical 写入纪律、写后禁止回读循环等 guardrails 分散在多份 skill 中重复出现

一句话总结：

**当前真正需要优化的不是业务流程，而是 skill 的默认读取范围和共享规则组织方式。**

---

## 本轮边界

### 处理范围

- `.codex/skills/_shared/context-baseline.md`
- 新增 `.codex/skills/_shared/guardrails.md`
- `.codex/skills/chapter-summary/SKILL.md`
- `.codex/skills/chapter-draft/SKILL.md`
- `.codex/skills/chapter-review/SKILL.md`
- `.codex/skills/chapter-pipeline/SKILL.md`
- 必要时最小同步 `chapter-outline` / `chapter-humanize`
- `summaries/rolling-summary.md`
- `summaries/continuity-dashboard.md`
- 新增 `summaries/rolling-summary-snapshots/`

### 明确保留不动

- `planning/` 全部文件
- `stable-facts-dashboard.md` 主结构
- `chapter-review` 的评分体系与 JSON schema
- 章节 canonical 文件路径与 version 语义
- 五阶段顺序：`outline -> draft -> humanize -> review -> summary`

### 明确不做

- 不抽 NovelTemplate 通用骨架
- 不做跨小说模板化
- 不拆 review schema 到新共享文件
- 不把 `stable-facts-dashboard.md` 改成热区 / 冷区
- 不改变 review 门禁、版本号语义或阶段职责

---

## 采用方案

采用“`summaries` 分层 + 共享读取契约收紧 + guardrails 共享化”的平衡重构方案。

方案包含三根主线：

1. `rolling-summary.md` 与 `continuity-dashboard.md` 改成有默认读取层和非默认读取层的结构
2. `_shared/context-baseline.md` 改成分层读取总契约，明确 `outline` 与 `summaries` 的默认读取范围
3. 新增 `_shared/guardrails.md`，把跨 stage 的重复禁止项和 canonical 写入纪律统一收口

不采用“只改 `chapter-summary` 的补丁方案”，因为那样产物结构虽变，下游 skill 仍可能沿用旧的平面读取方式，token 收益不稳定。

不采用“继续拆更多共享文件”的激进方案，因为当前目标是降低上下文和清理重复，不是做模板化架构工程。

---

## summaries 结构方案

## 一、`rolling-summary.md` 改成单文件四段式

目标：保留历史，但把“默认上下文”和“回查上下文”硬分层。

目标结构：

```md
# 滚动摘要

> 本文件承接正文定稿后的连续性摘要，由 `chapter-summary` 增量维护。
> 默认只读取「前情压缩」与「近章详细」。
> 「归档详细」仅在明确回查旧章时定点读取，不作为常规上下文。

## 读取约定
- 默认读取区：前情压缩 + 近章详细
- 非默认读取区：归档详细
- 近章详细固定保留最近 5 章
- 当前章节总范围：ch001-chXXX

## 前情压缩（ch001-ch0YY）
[压缩后的连续摘要]

## 近章详细（最近 5 章）
### ch0YY+1
...

## 归档详细（非默认读取区）
### ch001
...
```

维护规则：

- 已定稿章节数 `<= 5` 时，只维护“近章详细”；“前情压缩”与“归档详细”保留占位说明
- 已定稿章节数 `> 5` 时：
  - 最近 `5` 章进入“近章详细”
  - 更早章节全部进入“归档详细”
  - “前情压缩”覆盖所有归档章节范围，并随每次新增定稿章节同步重写

关键约束：

- 旧章详细不删除，只从默认读取区移出
- “前情压缩”只保留仍然有效的主线推进、关键反转、活跃伏笔、关系变化、知识边界变化
- “前情压缩”不得引入正文未坐实的新推论

## 二、`rolling-summary` 新增快照

新增目录：

```text
summaries/
├── rolling-summary.md
└── rolling-summary-snapshots/
    ├── snapshot-after-ch001.md
    └── ...
```

规则：

- 每次 `chapter-summary` 更新完 `rolling-summary.md` 后，立即写出对应完整快照
- 快照保存的是更新后的完整文件文本
- 快照不作为默认输入，只用于留档和回查结构变化

## 三、`continuity-dashboard.md` 改成热区 / 冷区

目标：把真正活跃的连续性条目和仍然成立但近期未动的条目分开。

目标结构：

```md
# 连续性面板

> 本文件按“当前状态”聚合，记录已定稿章节推进到的连续性信息。
> 默认只读取热区；冷区仅在命中旧线索、旧角色状态、旧能力边界时定点回查。
> 当前版本基于 ch001-chXXX。

## 热区
### 四条贯穿线
### 核心角色知识状态
### 修行 / 能力边界

## 冷区
### 四条贯穿线
### 核心角色知识状态
### 修行 / 能力边界
```

热冷判定：

- 热区条目：
  - 最近 `5` 章内发生过变化，或
  - 当前章明确继续追这条线 / 这个角色状态 / 这个能力边界
- 冷区条目：
  - 仍然成立，但最近 `5` 章内没有新增变化，且不是当前章追踪重点

首次迁移策略：

- 当前已有条目默认进入热区
- 后续由 `chapter-summary` 按章节推进自然迁移到冷区

## 四、`stable-facts-dashboard.md` 本轮不改主结构

维持现有职责：

- 只记录已定稿、长期成立、尚未人工接入 `planning/` 的稳定事实
- 不引入热区 / 冷区
- 不和 `rolling-summary` 或 `continuity-dashboard` 混职责

---

## 共享读取契约

## 一、`planning/story/outline.md` 定点读取

`planning/story/outline.md` 不再作为默认整读文件使用。

默认允许读取范围：

- 当前章对应条目
- 前后各 `2` 章条目
- 当前卷卷首概述段

只有以下情况才允许补读更远范围：

- 用户明确要求跨卷回查
- 当前章逻辑无法靠上述范围完成定位或核验

补充约束：

- `chapter-review` 仍优先读取本章 `outline_vN.md`
- `planning/story/outline.md` 只负责卷级定位和邻章校准，不再承担平面全书大纲角色

## 二、`summaries/` 分层读取

`rolling-summary.md`：

- 默认只读：`读取约定`、`前情压缩`、`近章详细`
- 禁止默认整读 `归档详细`
- 命中旧伏笔核验时，必须按 `chapter_id` 定点读取归档区

`continuity-dashboard.md`：

- 默认只读热区
- 命中旧贯穿线、旧知识状态、旧能力边界时，才允许定点读取冷区

`stable-facts-dashboard.md`：

- 仍可整读
- 只补长期稳定约束，不替代 `planning/`

## 三、同章复用规则收紧

同一章节内，一旦某个共享文件已经按允许范围读取完成，后续 stage 不得扩大读取范围重读。

后续只允许两种动作：

- 沿用已读结果
- 命中条件时做更小范围的定点补读

这条规则既约束单 session 内的 stage 连续执行，也约束外层 runner 拆 invocation 后的读取纪律描述。

---

## guardrails 共享化方案

新增 `_shared/guardrails.md`，集中所有跨 stage 共享的禁止项和写入纪律。

建议固定四组：

## 一、长度与计数

- `draft` / `humanize` 不运行 `wc`、`awk`、Python 计数字数脚本
- 正式长度裁决只归 `chapter-review`
- 不因“疑似偏长 / 偏短”触发写后循环

## 二、canonical 写入纪律

- 同阶段对同一 canonical 文件：一次整稿写入 + 最多一次定点 patch
- 落盘后只允许一次轻量检查
- 不做整文件 `diff` / `cmp` / `tail` / 回读循环

## 三、跨阶段边界

- 未进入某阶段前，不预创建该阶段 canonical 文件
- `review` 不改正文主文
- `summary` 不回写 `planning/`

## 四、读取纪律

- 同章共享输入一次整读、后续定点回查
- 不把 `summaries/` 反当稳定事实层
- 不因当前输出落盘结果重新整读共享基线

设计目的：

- `context-baseline.md` 只负责“读什么、怎么读”
- `guardrails.md` 只负责“哪些事不能做”
- 阶段 skill 不再各自重复抄写长禁止清单

---

## 各 skill 改造要点

## 一、`chapter-summary`

这是本轮变动最大的 skill。

新增职责：

- 维护 `rolling-summary.md` 的四段式结构
- 当章节数 `> 5` 时重写“前情压缩”
- 更新“近章详细（最近 5 章）”
- 把旧详细块放入同文件“归档详细”
- 维护 `continuity-dashboard.md` 的热区 / 冷区迁移
- 新增 `rolling-summary-snapshots/snapshot-after-chXXX.md`

保留不变：

- 只消费批准版 `versionX-review.md`
- 不自动回写 `planning/`
- `stable-facts-dashboard.md` 仍按现有主结构维护

## 二、`chapter-draft`

只改读取纪律，不改产出职责。

默认上下文收敛为：

- `_shared/context-baseline.md`
- 当前章批准版 `outline_vN.md`
- `planning/story/outline.md` 的当前章 ±2 + 当前卷概述
- `rolling-summary.md` 的前情压缩 + 近章详细
- `continuity-dashboard.md` 热区
- 需要的角色卡
- 上一章尾段

只有当前章明确续追很旧的伏笔时，才允许查 `rolling-summary` 归档详细或 `continuity-dashboard` 冷区。

## 三、`chapter-review`

保留原有分层读取思路，但与新的 `summaries/` 结构对齐。

重点改动：

- 明确 `planning/story/outline.md` 不整读，只做卷级 / 邻章定位
- 明确 `rolling-summary.md` 默认不进入归档区
- 明确 `continuity-dashboard.md` 默认只读热区

目标：保持连续性核验能力，但不为单章评审吞入整本连续性运行层。

## 四、`chapter-pipeline`

`chapter-pipeline` 不改业务门禁，只升级总控约束。

新增内容应覆盖：

- 各 stage 默认可读取哪些层
- 何时允许升级到定点回查
- 同章连续运行时不得放大读取范围重来

目标：即使外层 runner 拆 invocation，skill 内部仍然有稳定的上下文预算纪律。

## 五、`chapter-outline` / `chapter-humanize`

本轮只做必要同步：

- 引用新的 `_shared/context-baseline.md`
- 引用新的 `_shared/guardrails.md`

不借机重写其深层结构或扩展职责。

---

## 实施顺序

建议按以下顺序落地：

1. 新增 `_shared/guardrails.md`
2. 重写 `_shared/context-baseline.md`
3. 改 `chapter-summary/SKILL.md`
4. 迁移 `rolling-summary.md`、`continuity-dashboard.md` 到新结构，并新增 `rolling-summary-snapshots/`
5. 改 `chapter-draft/SKILL.md`、`chapter-review/SKILL.md`、`chapter-pipeline/SKILL.md`
6. 最后对 `chapter-outline` / `chapter-humanize` 做最小同步

理由：

- 先立共享规则，再改产物，再改消费方
- 避免出现“下游按新规则读，上游还没产出新结构”的半迁移状态

---

## 风险控制

本轮风险控制原则：先保证不丢信息，再追求默认上下文变薄。

具体约束：

- 只动《九州罪证簿》本地 skill 和 `summaries/` 运行层，不碰 `planning/`
- `rolling-summary.md` 旧逐章块不删除，只重排到“归档详细”
- 前 `5` 章不做真实压缩，全部保留在“近章详细”
- `continuity-dashboard.md` 首次迁移时，现有条目默认全进热区
- `stable-facts-dashboard.md` 不做结构扩张
- `chapter-pipeline` 不改变阶段顺序、review 判定逻辑、版本号语义

---

## 验证方式

本轮验证重点不是业务测试，而是 skill 契约一致性。

## 一、结构一致性检查

- 所有相关 skill 对 `rolling-summary.md` 的理解必须一致，不能残留“一章一区块线性追加”描述
- 所有相关 skill 对 `continuity-dashboard.md` 的理解必须一致，不能同时存在“热区 / 冷区”和旧平面模板说明

## 二、读取纪律检查

以下默认范围必须在 `context-baseline`、`draft`、`review`、`pipeline` 四处保持一致：

- `planning/story/outline.md`：当前章 ±2 + 当前卷概述
- `rolling-summary.md`：前情压缩 + 近章详细
- `continuity-dashboard.md`：热区

只有命中条件时，才允许回查 `rolling-summary` 归档详细或 `continuity-dashboard` 冷区。

## 三、重复规则清理检查

重点确认以下旧表述是否被清理或收口：

- “`rolling-summary` 一章一区块追加到末尾”
- 对 `rolling-summary` 的平面读取描述
- 分散在多个 skill 中重复出现的长度计数禁止项、落盘后回读循环禁止项

目标不是绝对零重复，而是避免同一条 guardrail 在多个阶段 skill 中反复展开。

---

## 完成标准

完成本稿后，后续实施应达到以下状态：

- `rolling-summary.md` 有稳定的默认读取区和非默认读取区
- `continuity-dashboard.md` 有热区 / 冷区
- `chapter-summary` 能维护上述新结构和对应快照
- `chapter-draft` / `chapter-review` / `chapter-pipeline` 只消费默认读取层，按条件定点回查
- `_shared/guardrails.md` 承担共享禁止项，相关 skill 的重复规则显著减少

一句话定义完成态：

**历史信息仍在，但默认上下文不再随着章节数线性失控。**
