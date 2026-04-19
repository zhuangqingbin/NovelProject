# NovelProject 全局规则（Codex）

本文件只定义工作区级别的最小规则。
具体小说的写作流程、风格、设定、术语、输出格式，一律写在该小说目录自己的 `AGENTS.md` 中。

## 1. 适用范围

- 本文件适用于 `NovelProject/` 根目录下的所有小说项目。
- 每部小说是独立一级目录，互不串设定、互不共享人物和世界观。
- 进入某部小说目录后，优先遵守该目录自己的 `AGENTS.md`。

## 2. 优先级

- 当前小说目录下的 `AGENTS.md` 优先于本文件。
- 如同时存在更深层目录规则，离当前工作目录最近的规则优先。
- 本文件只补充“各小说通用”的最低约束，不负责具体创作方法。

## 3. 工作区约定

建议目录结构如下：

```text
NovelProject/
├── AGENTS.md
├── CLAUDE.md
├── .claude/skills/
├── .codex/skills/
├── NovelTemplate/
└── 某部小说/
    ├── AGENTS.md
    ├── CLAUDE.md
    ├── .codex/skills/
    │   ├── chapter-outline/
    │   ├── chapter-draft/
    │   ├── chapter-humanize/
    │   ├── chapter-review/
    │   ├── chapter-summary/
    │   ├── chapter-pipeline/
    │   └── _shared/
    ├── planning/
    │   ├── README.md
    │   ├── core/
    │   ├── story/
    │   ├── systems/
    │   └── characters/
    ├── manuscript/
    │   └── chapters/
    ├── summaries/
    ├── context/
    └── scripts/
```

- 共享 skill 放在根目录技能目录中。
- 小说私有 skill 放在各自目录下；同名时，本地优先。
- 输出文件优先放在当前小说目录内，不写到根目录。
- 新建小说时，优先从 `NovelTemplate/` 复制初始化，不手工从零搭目录。

## 4. `planning/` 目录协议

- 新建小说与后续结构整理统一按本协议执行；存量项目在未迁移前仍以各自本地 `AGENTS.md` 为准。
- 各小说的 `planning/` 骨架统一参照《九州罪证簿》：
  - `planning/README.md`
  - `planning/core/`
  - `planning/story/`
  - `planning/systems/`
  - `planning/characters/`
- `planning/characters/` 的固定骨架如下：
  - `README.md`
  - `CAST_INDEX.md`
  - `main_roles/`
  - `recurring_roles/`
  - `anchor_roles/`
  - `volume_roles/`
  - `templates/`
- `core/`、`story/`、`systems/` 内的文件命名与分工尽量保持稳定，例如：
  - `core/concept.md`
  - `core/canon.md`
  - `story/master-case.md`
  - `story/outline.md`
  - `systems/world-bible.md`
  - `systems/institutions.md`
  - `systems/power-system.md`
- 统一的是目录骨架与职责分区，不统一每个目录下的文件数量。
- 某部小说可以在上述骨架内增减具体 `.md` 文件，也可以补充少量专项文件，但应放在语义正确的分区内，不要把稳定设定重新摊平成 `planning/` 根目录。
- `volume_roles/` 下的 `volXX/` 目录数量按作品实际卷数增减，不要求各书一致。

## 5. 最小协作规则

- 开始任何任务前，先确认当前所在的是哪部小说目录。
- 如果当前小说有自己的 `AGENTS.md`，先读它，再执行任务。
- 不把某一部小说的专属规则抬升为全局规则。
- 不擅自跨小说复用设定、人物、术语、节奏或文风。

## 6. 根路径 Shared Skills（速查）

当前根路径共享 skill 实际位于：

- `NovelProject/.claude/skills/`
- `NovelProject/.codex/skills/`

这两处当前各有 `41` 个同名共享 skills。进入具体小说目录后，如存在同名私有 skill，则以小说目录本地版本为准。

这些 shared skills 的作用是提供“跨小说通用能力”，不负责替代某部小说自己的设定、文风和术语规则。详细说明见根目录 `skill_introduce.md`。

### 1. 路由与入口

- `cw-router`：在脑暴、正文写作、文档整理、文本批评之间做快速路由。

### 2. 创作与润色

- `cw-brainstorming`：脑暴剧情、角色、设定、章节方向。
- `cw-prose-writing`：写章节、场景、对白和叙事正文。
- `cw-official-docs`：整理已定稿的角色档案、地点设定、世界观文档。
- `cw-story-critique`：对已有文本做反馈、批评和修改建议。
- `cw-style-skill-creator`：从现有文本中提炼可复用的写作风格规则。
- `grey-haven-creative-writing`：通用写作增强，适用于小说外的其他内容写作。
- `grey-haven-prompt-engineering`：为提示词设计和写作流程优化提供方法支持。
- `humanizer-zh`：中文去 AI 味和自然化润色。
- `content-research-writer`：边调研边写作，适合带引用、带提纲的内容生产。

### 3. 故事结构分析

- `story-five-elements`：一次性分析题材、梗概、人物、关系和大情节点。
- `story-type-analyzer`：分析题材类型、创意元素和受众方向。
- `story-summarizer`：生成故事梗概。
- `story-outliner`：生成故事大纲，偏人物、关系和结构整理。
- `novel-summarizer`：用于小说初筛，输出更规范的 500-800 字大纲。
- `plot-keypoints`：提炼主线和主要情节点。
- `plot-points-analyzer`：分析关键情节与转折点。
- `detailed-plot-analyzer`：把大情节点继续细化成详细情节点。
- `drama-analyzer`：从戏剧功能角度分析情节点。
- `character-profile`：生成人物小传。
- `character-relationships`：梳理人物关系网及关系变化。

### 4. 评估与筛选

- `novel-evaluator`：评估小说质量、亮点和市场潜力。
- `story-outline-evaluator`：评估故事大纲的开发价值。
- `script-evaluator`：评估剧本的思想性、艺术性和观赏性。
- `ip-evaluator`：评估 IP 改编价值和市场潜力。
- `drama-evaluator`：评估是否适合改编为竖屏短剧。
- `score-analyzer`：汇总多轮评分并计算评级。

### 5. 短剧改编与行业分析

- `drama-planner`：做短剧策划案、钩子设计和节奏规划。
- `drama-creator`：直接产出竖屏短剧方案或剧本草稿。
- `knowledge-query`：查询短剧桥段、创作技巧和行业知识。
- `series-analyzer`：分析已播剧集，提炼结构和桥段经验。
- `web-search`：联网查题材趋势、市场信息和参考案例。

### 6. 工作流与工具

- `plot-workflow`：编排大情节点和详细情节点的整体分析流程。
- `drama-workflow`：编排情节点与戏剧功能的长文本分析流程。
- `result-integrator`：整合多份分析结果，去重、归类、排序。
- `output-formatter`：把分析结果整理成结构化输出。
- `text-splitter`：切分长文本，便于分段处理。
- `text-truncator`：通用长文本截断。
- `novel-truncator`：面向小说场景的长文本截断。
- `file-reference`：解析文件引用和用户提供的材料。
- `mind-map-generator`：把人物关系或情节结构转成思维导图。

## 7. 当前小说流程拓扑

- 《九州罪证簿》与《掌诏》当前章节流程的本地 skill 名称均统一为 `chapter-outline`、`chapter-draft`、`chapter-humanize`、`chapter-review`、`chapter-summary`、`chapter-pipeline`。
- 其中前五者对应大纲、原稿、清洗、评审、摘要五个阶段；`chapter-pipeline` 负责整章自动化总控。
- 这两部小说目录下的共享基线文件 `.codex/skills/_shared/context-baseline.md` 均供 `chapter-outline`、`chapter-draft`、`chapter-humanize`、`chapter-review`、`chapter-summary` 共同使用。

## 8. 说明

- 如果某部小说没有自己的 `AGENTS.md`，再回退到本文件和用户当次要求。
- 本文件应保持精简，避免绑定任何具体小说内容。
