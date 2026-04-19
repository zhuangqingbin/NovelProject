# NovelProject 写作工作区

一个多小说写作工作区。引擎只写一次，每部新书只写差异。

## 三层架构

```
┌─────────────────────────────────────────────────────────────┐
│  Engine 层 · NovelTemplate/.codex/skills/                   │
│  通用骨架：outline / draft / humanize / review / summary    │
│            + pipeline（整章流水线） + _shared（共享基线）    │
│  骨架中用 `> 覆写` 标注注入点，所有书共享一份              │
└─────────────────────────────────────────────────────────────┘
                              ▲
                              │ 覆写规则 > 骨架规则
                              │
┌─────────────────────────────────────────────────────────────┐
│  Novel Override 层 · <书名>/.codex/skills/                  │
│  每个 stage 一份 OVERRIDE.md，只写本书差异：                │
│    - 调用哪个外部 skill（cw-prose-writing / writer-chendong）│
│    - 本书专属 blocker / 维度 / 阈值                         │
│    - 本书术语表、AI 腔清单指针                              │
│  planning/ 存事实性稳定层（人物/世界/母案/分卷）            │
└─────────────────────────────────────────────────────────────┘
                              ▲
                              │ 运行时增量写入
                              │
┌─────────────────────────────────────────────────────────────┐
│  Runtime 层 · <书名>/manuscript + summaries                 │
│  章节工作目录、定稿正文、滚动摘要、连续性面板               │
│  由五阶段流水线自动维护                                     │
└─────────────────────────────────────────────────────────────┘
```

**加载顺序**：读骨架 → 读本书 `OVERRIDE.md` → 读本书 `_shared/context-baseline.md` → 覆写规则生效。
冲突时 **OVERRIDE > 骨架 > 根 `CLAUDE.md`**。

## 仓库目录

```text
NovelProject/
├── README.md                         # 本文件
├── CLAUDE.md                         # 工作区级规则（各小说通用最低约束）
├── AGENTS.md                         # 工作区路由与 shared skills 导航
├── SKILL_LIST.md                     # 根路径 shared skills 清单
├── NOTE.md                           # 临时笔记
├── .codex/skills/                    # 工作区级 skill
│   └── new-novel/SKILL.md            # 交互式新书脚手架
├── NovelTemplate/                    # 通用骨架（引擎）
│   ├── CLAUDE.md                     # 模板级规则
│   ├── AGENTS.md                     # 模板级路由
│   ├── .codex/skills/
│   │   ├── chapter-outline/SKILL.md
│   │   ├── chapter-draft/SKILL.md
│   │   ├── chapter-humanize/SKILL.md
│   │   ├── chapter-review/SKILL.md
│   │   ├── chapter-summary/SKILL.md
│   │   ├── chapter-pipeline/SKILL.md + presets.yaml
│   │   └── _shared/
│   │       ├── context-baseline-skeleton.md
│   │       ├── review-schema-skeleton.md
│   │       └── guardrails-skeleton.md
│   ├── planning/ manuscript/ summaries/ context/ scripts/（均为模板）
├── scripts/                          # 工作区级脚本
│   ├── new_novel.sh                  # 新书骨架复制（Step 1 确定性）
│   ├── run_chapters_core.sh          # 整章自动化运行器核心（5 stage fresh session，snapshot-gate 保隔离）
│   └── test/                         # 运行器测试
├── 九州罪证簿/                       # 示例书 1（诡案修仙）
│   ├── CLAUDE.md                     # 本书写作规则
│   ├── AGENTS.md                     # 本书路由
│   ├── .codex/skills/
│   │   ├── chapter-*/OVERRIDE.md     # 6 份本书覆写
│   │   └── _shared/{context-baseline,review-dimensions,review-schema,guardrails}.md
│   ├── planning/ manuscript/ summaries/ context/ scripts/
└── 掌诏/                             # 示例书 2
    └── （同上结构）
```

## 五阶段流水线

```
chapter-outline  →  chapter-draft  →  chapter-humanize  →  chapter-review  →  chapter-summary
   (大纲)            (原稿)             (去 AI 腔)           (评审过稿)         (归档更新)
```

整章自动化由 `chapter-pipeline` 编排。每阶段都按 骨架 + OVERRIDE 两段式执行。

## 任务路由

| 用户意图 | 调用 |
|---|---|
| 写大纲 / 重做大纲 | `chapter-outline` |
| 写正文草稿 | `chapter-draft` |
| 去 AI / 清洗 | `chapter-humanize` |
| 查 / 审 / 打分 / 过稿判断 | `chapter-review` |
| 更新摘要 / 同步长线 | `chapter-summary` |
| 自动跑一章 / 走流水线 | `chapter-pipeline` |
| 新建一部小说 | `/new-novel` 或 `scripts/new_novel.sh` |

## 如何新建一部小说

有两种方式。

### 方式一：`/new-novel` AI 辅助向导（推荐）

在 Codex 中调用：

```
/new-novel
```

按提示回答 8 个问题：

1. 书名
2. 题材关键词（修仙 / 宫斗 / 悬疑 / 都市 / 科幻 / 其他自填，可组合）
3. 原文/大纲在哪：
   - (a) 已放在 `<书名>/context/origin/` 请分析
   - (b) 现在粘贴
   - (c) 没有，从空白开始
4. 预期章节字数区间（默认 3000-5000）
5. 主角数量（1 / 2 / 群像）
6. 是否有独立的修行/能力体系需要建模
7. 是否有独立的制度/组织体系需要建模
8. 确认生成

向导会依次：
- **Step 1**：从 `NovelTemplate/` 复制完整目录骨架到 `NovelProject/<书名>/`，并做全局书名替换
- **Step 2**（Q3=a/b 时）：调用 `story-five-elements` / `story-outliner` / `plot-keypoints` / `character-profile` / `character-relationships` 分析原文，填充 `planning/`；不确定内容标 `[待确认]`
- **Step 3**：生成 6 份 OVERRIDE.md + `review-dimensions.md`，并更新本书 `_shared/context-baseline.md` 的 planning 清单

完成后按提示 review 标 `[待确认]` 的位置，然后跑一次 `scripts/run_chapters.sh ch001 --preset fast` 测试。

### 方式二：`scripts/new_novel.sh` 骨架复制（确定性）

只想要空白骨架，手工填内容：

```bash
./scripts/new_novel.sh "书名"
```

等价于 `/new-novel` 的 Step 1：复制 `NovelTemplate/` 并替换书名占位符。**不做 AI 分析**，planning 文件全部保留为模板骨架，需人工补充。

适用场景：
- 已经有完整大纲、不需要 AI 再分析
- 只想先占坑建仓库
- 测试骨架完整性

### 创建后的最小工作流

```bash
# 1. 填 planning/
#    - planning/core/concept.md         （题材 / 钩子 / 卖点）
#    - planning/core/canon.md           （跨卷硬事实）
#    - planning/story/outline.md        （分卷与逐章）
#    - planning/characters/*.md         （角色卡，经 CAST_INDEX.md 索引）

# 2. 校对本书规则
#    - <书名>/CLAUDE.md                 （本书写法、术语、红线）
#    - <书名>/.codex/skills/*/OVERRIDE.md（6 份覆写）
#    - <书名>/.codex/skills/_shared/review-dimensions.md（评分维度）

# 3. 写第一章
cd <书名>
scripts/run_chapters.sh ch001 --preset fast   # 或 --preset standard
```

## 进一步阅读

- 工作区级最低约束：`CLAUDE.md`
- 工作区路由与 shared skills：`AGENTS.md`、`SKILL_LIST.md`
- 每部书本地规则：`<书名>/CLAUDE.md`、`<书名>/AGENTS.md`
- 骨架与共享基线：`NovelTemplate/.codex/skills/`
- 泛化方案设计：`docs/superpowers/specs/2026-04-16-novel-framework-generalization-design.md`
- 实施计划：`docs/superpowers/plans/2026-04-16-novel-framework-generalization.md`
