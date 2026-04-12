---
name: summary-updater
description: >
  Use when a finalized chapter of 《掌诏》 needs continuity files updated,
  when a chapter is revised or rolled back, or when the user asks to sync
  progress, rolling summaries, longlines, knowledge state, or continuity facts.
---

# Continuity Updater

> 本 skill 维护《掌诏》的共享连续性上下文，服务 `chapter-writer` 和 `chapter-review`。
> 只处理定稿正文，不处理草稿。

## 输入

必读：
- 最新定稿章节：`manuscript/chapters/chXXX.md`

如存在则读取：
- `summaries/rolling-summary.md`
- `summaries/continuity-dashboard.md`
- `planning/outline.md`（只用于判定卷边界和下一预期节点）
- `planning/canon.md`、`planning/institutions.md`、`planning/procedure-map.md`（仅作为稳定设定层校对基准，不写回）

若用户是在回退、删章重写、或同章改稿后重同步，先识别操作类型：
- `append`：新增定稿章节
- `replace`：同一 `chXXX` 改稿后替换旧记录
- `rollback`：移除一个已同步章节
- `rebuild_from_chXXX`：中途删章或重写某章后，从该章起重建后续连续性

## 输出一：`summaries/rolling-summary.md`

用途：
- 维护已定稿章节的逐章详细摘要
- 给写作和评审提供最近章节的事实、章末状态和活跃伏笔

规则：
- 一章一个完整区块，不把多个章节混写在同一区块
- `append`：在末尾追加新章区块
- `replace`：先删除旧 `chXXX` 区块，再重写该章区块
- `rollback`：删除对应 `chXXX` 区块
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
- 每个定稿章节都保留一个快照：`summaries/continuity-snapshots/snapshot-after-chXXX.md`
- `snapshot-after-chXXX.md` 表示“定稿到 chXXX 后”的整份连续性面板状态
- 快照是回退时的直接覆盖基线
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

## 回退与删章重写

### 1. 最新章回退

沿用项目当前策略：

1. `rolling-summary.md`：删除对应 `chXXX` 章节块
2. `continuity-dashboard.md`：用 `summaries/continuity-snapshots/snapshot-after-ch{XXX-1}.md` 直接覆盖

### 2. 同章重写

若 `chXXX` 已同步，但后续没有更晚章节：
- 先按“最新章回退”移除旧 `chXXX`
- 再按 `replace` 重新生成新 `chXXX`

### 3. 中途删章或重写旧章

若删除或重写的不是最新章，而是中间章节：

1. 将 `continuity-dashboard.md` 恢复到 `summaries/continuity-snapshots/snapshot-after-ch{XXX-1}.md`
2. `rolling-summary.md` 从 `chXXX` 起全部删除旧区块，而不是只删单章
3. 从重写后的 `chXXX` 开始，按章节顺序重新运行本 skill，直到最新定稿章

规则：
- 中途删章时，不能只删单章摘要而保留后续聚合状态
- 只要后续章节曾引用被删章带来的知识、程序边界、长线推进，就必须从该章起顺序重建

## 统一守则

- 不写主观评价
- 不把猜测写成事实
- 每次更新都要明确区分公开层、底稿层、存疑层
- `planning/` 是人工维护的稳定设定层；`summaries/` 是自动维护的运行层
- `summary-updater` 不自动写回 `planning/canon.md`
- `rolling-summary.md` 中的“正文增量事实”用于记录已定稿正文带来的新增事实、设定补充或需人工接入 `planning/` 的候选项
- `continuity-dashboard.md` 中的知识状态区与程序 / 权限边界区是写作与评审的事实基准，除非与稳定设定层直接冲突，否则不反向推翻
- 长线没有新推进时，不硬写“推进”，只维护仍然成立的当前状态
- 所有术语服从 `planning/canon.md`、`planning/institutions.md`、`planning/procedure-map.md`
