---
name: new-novel
description: >
  交互式新书脚手架。通过 8 个问题收集书名、题材、原文/大纲、字数区间、主角数量与体系信息，
  从 NovelTemplate 生成完整新书目录结构，并按原文分析填充 planning、OVERRIDE.md 与 CLAUDE.md。
---

# 新书脚手架

> 本 skill 负责从零生成一部新书的完整工作目录。
> 输出对象：`NovelProject/<书名>/`（与 NovelTemplate 同级）。
> 执行前提：必须位于 `NovelProject/` 根目录；NovelTemplate 骨架已存在。

## 交互流程（8 问）

按顺序逐问，不得跳问；每问等待用户答复后再问下一问。不得一次性问完。

**Q1: 书名？**
（用于目录名和全局替换；建议使用中文正式书名，不要带括号、书号或版本号）

**Q2: 题材关键词？**
（如：修仙 / 宫斗 / 悬疑 / 都市 / 科幻 / 历史 / 其他自填；允许组合，例如"诡案修仙"）

**Q3: 原文/大纲在哪？**
- (a) 已放在 `context/origin/`，请分析
- (b) 我现在粘贴
- (c) 没有，从空白开始

**Q4: 预期章节字数区间？**
（默认 3000-5000；直接回车接受默认；自定义格式：下限-上限，单位字）

**Q5: 主角数量？**
- 1（单主角）
- 2（双主角）
- 群像

**Q6: 是否有独立的修行/能力体系需要建模？**（是 / 否）

**Q7: 是否有独立的制度/组织体系需要建模？**（是 / 否）

**Q8: 确认生成？**
展示将创建的文件清单（目录树），用户输入"确认"后执行；输入"取消"则退出。

## Step 1：目录骨架（确定性，Q8 确认后立即执行）

从 `NovelTemplate/` 复制以下结构到 `NovelProject/<书名>/`：

**必建文件：**
- `.codex/skills/chapter-outline/OVERRIDE.md`（空白模板）
- `.codex/skills/chapter-draft/OVERRIDE.md`（空白模板）
- `.codex/skills/chapter-humanize/OVERRIDE.md`（空白模板）
- `.codex/skills/chapter-review/OVERRIDE.md`（空白模板）
- `.codex/skills/chapter-summary/OVERRIDE.md`（空白模板）
- `.codex/skills/chapter-pipeline/OVERRIDE.md`（空白模板）
- `.codex/skills/_shared/context-baseline.md`（骨架预填，planning 清单留 `[待填充]`）
- `.codex/skills/_shared/review-dimensions.md`（空骨架，Step 3 填充维度）
- `planning/core/concept.md`（模板）
- `planning/core/canon.md`（空）
- `planning/core/chapter-segment-map.md`（空表头：`ch_id\tmaster-case\tinstitutions\tpower-system`）
- `planning/story/outline.md`（模板）
- `planning/story/master-case/README.md`（模板）
- `planning/characters/README.md`（模板）
- `planning/characters/CAST_INDEX.md`（空表头）
- `planning/characters/main_roles/`（空目录）
- `planning/characters/templates/`（从 NovelTemplate 复制角色卡模板）
- `planning/systems/`（空目录）
- `summaries/rolling-summary.md`（空）
- `summaries/continuity-dashboard.md`（空）
- `summaries/stable-facts-dashboard.md`（空）
- `summaries/chapters_info.tsv`（表头行）
- `manuscript/chapters/`（空目录）
- `context/origin/`（空目录，用于放置原文材料）
- `scripts/run_chapters.sh`（薄包装，指向 `NovelProject/scripts/run_chapters_core.sh`）
- `AGENTS.md`（骨架，书名替换）
- `CLAUDE.md`（骨架，书名替换，写法规则留 `[待填充]`）

**按答案选建文件：**
- Q6=是 → 创建 `planning/systems/power-system/README.md`（模板）
- Q7=是 → 创建 `planning/systems/institutions/README.md`（模板）

**全局替换：** 所有文件中 `<小说名>` / `<BOOK_NAME>` / 类似占位符替换为 Q1 书名。

## Step 2：内容分析 + 填充（Q3=(a) 或 (b) 时执行）

1. 读取 `context/origin/` 全部文件（Q3=a）或用户粘贴内容（Q3=b）
2. 调用 `story-five-elements` 一次性分析题材 / 梗概 / 人物 / 关系 / 情节点
3. 调用 `story-outliner` + `plot-keypoints` 提炼主线结构、卷级与章级框架
4. 调用 `character-profile` + `character-relationships` 提炼角色卡与关系网
5. 按分析结果填充 planning 各文件；不确定内容标 `[待确认]`
6. Q6=是 → 根据分析结果填充 `planning/systems/power-system/README.md`
7. Q7=是 → 根据分析结果填充 `planning/systems/institutions/README.md`
8. 从原文风格分析（含对白节奏、场景密度、术语密度）生成 `CLAUDE.md`：
   - 写法规则（视角 / 时态 / 场景写法）
   - 术语表（硬约束词汇与禁换）
   - 反 AI 腔清单（本书专属套话）
9. 如果生成的 `power-system` 或 `institutions` 行数 > 200，建议拆分子目录，并提示人工分卷

Q3=(c) 时：跳过 Step 2，所有 planning 文件保留为模板骨架 + `[待填充]`。

## Step 3：覆写片段生成 + baseline 联动

1. 生成 6 份 OVERRIDE.md：
   - `chapter-outline/OVERRIDE.md`：脑暴 skill 默认 `cw-brainstorming`；场景类型表（从原文提炼或按题材默认模板）
   - `chapter-draft/OVERRIDE.md`：写作 skill 默认 `cw-prose-writing`；章节硬要求（从 CLAUDE.md 同步）
   - `chapter-humanize/OVERRIDE.md`：清洗 skill 默认 `humanizer-zh`；本书 AI 腔清单（从 CLAUDE.md §反 AI 腔同步，以指针方式引用而非复制全文）
   - `chapter-review/OVERRIDE.md`：按题材推断的专属 hard blockers；引用 `_shared/review-dimensions.md` 作为维度权威来源；threshold 默认 85（修仙/诡案类建议 86）
   - `chapter-summary/OVERRIDE.md`：continuity 字段定义（从 planning 提炼贯穿线、知识状态键、修行边界键）
   - `chapter-pipeline/OVERRIDE.md`：`default_preset: standard`；上下文预算默认（outline.md 前后 2 章、rolling-summary 只读近章）

2. 填充 `_shared/review-dimensions.md`：
   - 5 个通用基础维度（plot_coherence / character_consistency / pacing_and_rhythm / language_quality / continuity_check，合计 60 分）
   - 按题材推断的书专属维度（合计 40 分）
   - 总和必须 = 100

3. 更新 `_shared/context-baseline.md`：
   - §一 planning 文件清单：填入 Step 1 实际生成的 planning 路径
   - §二 summaries 文件清单：保持默认
   - §六 执行层硬约束：字数区间填入 Q4 数值；其余默认

## 输出

完成后输出：

```
已创建 <书名>/
  planning/: N 个文件（M 个标 [待确认]）
  .codex/skills/: 6 个 OVERRIDE.md + review-dimensions.md + context-baseline.md
  CLAUDE.md: 已填充（K 处 [待确认]）
  AGENTS.md: 已填充

建议下一步：
  1. review planning/ 下标 [待确认] 的内容
  2. review CLAUDE.md 的写法规则和术语表
  3. 确认后跑 scripts/run_chapters.sh ch001 --preset fast 测试
```

## 加载顺序说明（在新书 AGENTS.md 中写入）

各 stage 执行时：
1. 读 `NovelTemplate/.codex/skills/<stage>/SKILL.md`（骨架）
2. 读 `本书/.codex/skills/<stage>/OVERRIDE.md`（覆写）
3. 读 `本书/.codex/skills/_shared/context-baseline.md`
4. 覆写规则 > 骨架规则 > 全局 `NovelProject/CLAUDE.md`

## 禁忌

- 不得跨书复用另一部小说的 planning、角色、术语或 OVERRIDE 内容。
- 未经 Q8 确认不得开始写文件。
- Q3=(c) 时不得强行用分析 skill 生成假内容；planning 文件保留 `[待填充]` 让用户自己补。
- 不得在本 skill 中写入特定书的硬事实（人物、地点、体系名）；所有书专属内容须通过 Step 2/3 动态分析生成。
