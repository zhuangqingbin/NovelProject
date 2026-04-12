# NovelProject Skill 介绍

## 说明

本文件记录当前在 `NovelProject` 中可用的共享写作 skills，包括最初安装的 5 组第三方 skills，以及后续补充的项目自定义 skills：

- `haowjy/creative-writing-skills`
- `GongLingRui/screen-creative-skills`
- `greyhaven-ai/claude-code-config` 的 `creative-writing`
- `ComposioHQ/awesome-codex-skills` 的 `content-research-writer`
- `humanizer-zh`
- `novel-skill-extractor`
- `writer-chendong`

这些 skills 采用项目级安装方式，只在当前工程内生效。

- Claude 项目目录：`.claude/skills/`
- Codex 项目目录：`.codex/skills/`

其中：

- 第三方共享 skills 同时维护在 `.claude/skills/` 和 `.codex/skills/`
- `novel-skill-extractor` 与 `writer-chendong` 以 `.codex/skills/` 为主目录维护，并在 `.claude/skills/` 下使用软链接暴露给 Claude

## 安装任务原始记录

安装skill的prompt命令：

```text
安装codex 和claude的skill
1. haowjy/creative-writing-skills (https://github.com/haowjy/creative-writing-skills)
2. GongLingRui/screen-creative-skills (https://github.com/GongLingRui/screen-creative-skills)
3. greyhaven-ai/claude-code-config 的 creative-writing Skill (https://github.com/greyhaven-ai/claude-code-config)
4. ComposioHQ/awesome-codex-skills 的 content-research-writer (https://github.com/ComposioHQ/awesome-codex-skills)
5. humanizer-zh (https://github.com/op7418/Humanizer-zh)
到 /Users/qingbin.zhuang/Personal/NovelProject 只在这个工程下有用
```

## 当前 Skill 关系与实现原理

当前这套技能结构分成两层：

### 1. 父目录共享层

共享 skills 放在 `NovelProject` 根目录：

- `/Users/qingbin.zhuang/Personal/NovelProject/.claude/skills`
- `/Users/qingbin.zhuang/Personal/NovelProject/.codex/skills`

这里保存的是当前项目共用的 skills，包括这次安装的：

- `haowjy/creative-writing-skills`
- `GongLingRui/screen-creative-skills`
- `greyhaven-ai/claude-code-config` 的 `creative-writing`
- `ComposioHQ/awesome-codex-skills` 的 `content-research-writer`
- `humanizer-zh`

也就是说，`NovelProject` 下面的子目录默认共享这一套技能。

## 后续新增的本地自定义 Skill

后续又补充了两个项目级自定义 skill：

- `novel-skill-extractor`
- `writer-chendong`

这两个 skill 的主维护目录在：

- `/Users/qingbin.zhuang/Personal/NovelProject/.codex/skills/novel-skill-extractor`
- `/Users/qingbin.zhuang/Personal/NovelProject/.codex/skills/writer-chendong`

为了让 `Claude` 侧直接复用同一份内容，`.claude/skills/` 下对应创建了软链接：

- `/Users/qingbin.zhuang/Personal/NovelProject/.claude/skills/novel-skill-extractor -> ../../.codex/skills/novel-skill-extractor`
- `/Users/qingbin.zhuang/Personal/NovelProject/.claude/skills/writer-chendong -> ../../.codex/skills/writer-chendong`

这样做的好处是：

- 只维护一份 skill 源文件，避免 `.claude` 和 `.codex` 各改各的
- `Codex` 与 `Claude` 永远读取同一版内容
- 后续只要更新 `.codex/skills/`，`Claude` 侧会自动跟随

### 2. `NovelTemplate` 模板层

`NovelTemplate` 是以后新建小说时使用的模板目录。

它也保留了本地 skills 目录：

- `/Users/qingbin.zhuang/Personal/NovelProject/NovelTemplate/.claude/skills`
- `/Users/qingbin.zhuang/Personal/NovelProject/NovelTemplate/.codex/skills`

但这两个目录现在是空的。

这样做的目的不是禁用技能，而是把它们留给模板或未来新小说新增“项目私有 skill” 使用。

换句话说：

- 父目录负责共享 skill
- `NovelTemplate` 负责保留一个干净的私有扩展入口

这样共享和私有不会混在一起。

## 为什么 `NovelTemplate` 下空的 `skills/` 目录仍然能用到共享 skill

很多人会直觉认为：`Claude` 或 `Codex` 只会读取当前目录的 `.claude/skills` / `.codex/skills`。

但这次在你机器上的实际结果不是这样。

### `Claude` 的行为

本机 `Claude` 的 changelog 明确提到过：

- working in subdirectories 时，会自动发现嵌套项目中的 `.claude/skills`

这意味着：

- 当你在 `NovelTemplate` 目录启动 `Claude`
- 即使 `NovelTemplate/.claude/skills` 是空的
- 它仍然会继续识别父目录 `NovelProject/.claude/skills` 中的共享 skills

### `Codex` 的行为

`Codex` 这边我没有只靠文档判断，而是直接做了实际验证。

我做过两类测试：

1. 临时移走子目录里的 `.claude` 和 `.codex`
2. 把子目录里的 `.claude/skills` 和 `.codex/skills` 清空

然后分别从子目录启动 `Claude` 和 `Codex`，让它们列出 `cw-*` skills。

结果是：

- `Claude` 仍然可以列出 `cw-brainstorming`、`cw-prose-writing`、`cw-router` 等共享 skills
- `Codex` 也仍然可以列出同样的共享 skills

这说明在当前环境下：

- 子目录会继承父目录 `NovelProject` 的共享 skill 能力
- 不需要在子目录的 `.claude/skills` 和 `.codex/skills` 里重复放一份共享 skill

## 推荐目录用法

### 共享技能

统一维护在：

- `/Users/qingbin.zhuang/Personal/NovelProject/.claude/skills`
- `/Users/qingbin.zhuang/Personal/NovelProject/.codex/skills`

如果以后你还要给整个 `NovelProject` 下的多个小说目录共用同一批 skill，就继续加在这里。

### 模板或小说私有技能

只放在：

- `/Users/qingbin.zhuang/Personal/NovelProject/NovelTemplate/.claude/skills`
- `/Users/qingbin.zhuang/Personal/NovelProject/NovelTemplate/.codex/skills`

这些目录现在是空的，正适合后面往里加：

- 小说专属角色设定 skill
- 小说专属世界观/术语 skill
- 小说专属文风约束 skill
- 小说专属章节规划或伏笔检查 skill

## 关系总结

当前这套结构的核心关系是：

- `NovelProject` 根目录存放共享 skill
- `NovelTemplate` 自动继承这些共享 skill
- `NovelTemplate` 自己的 `skills/` 目录保持干净，专门留给私有 skill

因此现在的结构既能复用共享能力，又方便后续基于模板创建新小说项目。

## 同名 Skill 的覆盖规则

后续如果出现“共享 skill”和“某个小说目录私有 skill”同名的情况，规则如下：

### 1. 子目录优先于父目录

如果：

- `NovelProject/.claude/skills/A`
- `NovelTemplate/.claude/skills/A`

同时存在，那么从 `NovelTemplate` 目录启动 session 时，优先使用的是：

- `NovelTemplate/.claude/skills/A`

`Codex` 侧也是同样逻辑：

- `NovelProject/.codex/skills/A`
- `NovelTemplate/.codex/skills/A`

如果同名，优先使用：

- `NovelTemplate/.codex/skills/A`

也就是说：

- 私有 skill 会覆盖共享 skill
- 子目录版本优先级更高

### 2. 兄弟目录之间不会互相冲突

如果以后你又建了另一个小说目录，例如：

- `Novel/.claude/skills/A`
- `NovelTemplate/.claude/skills/A`

那么：

- 在 `Novel` 目录开 session，只会用 `Novel/.claude/skills/A`
- 在 `NovelTemplate` 目录开 session，只会用 `NovelTemplate/.claude/skills/A`

这两个目录是兄弟目录，不会互相串用。

### 3. 推荐命名方式

为了减少以后维护时的混淆，建议这样命名：

#### 共享技能

放在 `NovelProject` 根目录下，使用通用名字，例如：

- `character-consistency`
- `world-wiki-builder`
- `chapter-outline-checker`

#### 小说私有技能

放在具体小说目录下，建议带前缀，例如：

- `novel-template-character-bible`
- `novel-template-style-guard`
- `novel-template-foreshadow-check`

如果以后还有新的小说目录，也可以按各自目录前缀命名，避免阅读时分不清来源。

## 结论

当前规则可以简化为一句话：

- 父目录负责共享
- 子目录负责定制
- 同名时子目录覆盖父目录
- 不同小说目录之间不会互相冲突

## `novel-skill-extractor` 内容与使用说明

### 这个 skill 是做什么的

`novel-skill-extractor` 用来把小说原文，或者用户已经用 `NotebookLM` 提前整理好的分析素材，蒸馏成一个可复用的“写作 skill 档案”。

它的目标不是简单写一份读后感，而是提炼出可以反复调用的写作配方，后续可继续用于：

- 生成大纲
- 按指定风格写正文
- 创建角色
- 评审小说
- 构建世界观
- 优化开篇
- 打磨对白
- 做节奏诊断

### 什么时候应该触发它

当用户有以下意图时，适合调用这个 skill：

- “提取这本小说的写作风格”
- “分析这本小说的写法”
- “把这些书变成一个 skill”
- “学习这个作者的写法”
- “这是 NotebookLM 的分析结果，帮我精炼成 skill”
- “基于这些作品，做一个可以复用的写作模板”

### 它支持什么输入

`novel-skill-extractor` 支持三类输入：

- 类型 A：`NotebookLM` 预提取素材
- 类型 B：小说原文片段或章节
- 类型 C：`NotebookLM` 结果 + 原文补充

其中类型 A 又分两种：

- A1：已经按 D1-D12 维度拆好的结构化素材，可以直接精炼
- A2：还是一大块分析结果，需要二次拆分、归类、补标

如果直接输入原文，适合限定章节范围或分批处理；如果输入的是 `NotebookLM` 结果，通常更适合做高质量提取。

### 它提取的核心框架

这个 skill 的主体框架是 `12` 个主维度 + `S1-S9` 补充维度。

`12` 个主维度包括：

- 叙事结构
- 角色塑造体系
- 语言指纹
- 爽感工程
- 钩子与悬念系统
- 场景构造术
- 世界观展开策略
- 情绪操控图谱
- 对话引擎
- 商业节奏感
- 类型特征
- 作者签名特征

`S1-S9` 补充维度负责把提取结果从“骨架”推进到“更像原作者”的层级，重点覆盖：

- 微观写作技法
- 场景级微观技法
- 对话深度挖掘
- 情绪过渡与氛围
- 商业写作隐性技巧
- 跨作品演化分析
- 细节中的魔鬼
- 系统/金手指专项
- 读者参与感设计

### 它最终会产出什么

标准输出包括：

- 主 skill 档案：结构化的 YAML 提取结果
- 下游调用接口：方便后续直接用于写作、评审、规划等任务

配套参考文件示例包括：

- `style-samples.md`
- `face-slap-formula.md`
- `hook-catalog.md`
- `character-voice-cards.md`
- `scene-playbooks.md`
- `commercial-toolkit.md`

这些产出不是单纯“分析结果”，而是后续可持续调用的技能档案和样本库。

### 推荐使用方式

最常见的使用顺序是：

1. 先给素材
2. 再说明目标
3. 然后决定是单书提取、还是多书融合
4. 最后把产出的 skill 继续用于下游任务

比较稳妥的做法是：

- 想要高质量风格提取时，优先提供 `NotebookLM` 预整理素材
- 想直接从原文提取时，尽量限定章节范围，例如“前 30 章”或“前 50 章”
- 做多本书融合时，先分别提取，再总结共性与差异
- 某些维度证据不足时，应明确标注“数据不足，建议补问”，不要硬补

### 常见调用方式

常见 prompt 可以写成：

- “这是 NotebookLM 的分析结果，帮我提取成可复用的写作 skill。”
- “这是小说前 50 章，帮我按 12 维度提取写作 skill。”
- “对比这三本书，提炼共性和差异，输出一个融合版 skill。”
- “用刚提取出来的 skill，帮我做开篇优化。”
- “用这个 skill 帮我创建角色卡和对白风格。”

### 这个 skill 的实际定位

可以把 `novel-skill-extractor` 理解成一个“写作能力蒸馏器”：

- 向上，它接收小说原文或分析素材
- 向下，它为大纲、正文、角色、评审、节奏等多个模块提供统一底座

如果 `cw-prose-writing` 更像“直接写”，那么 `novel-skill-extractor` 更像“先把作者方法论抽出来，再反向驱动写”。它适合做风格学习、能力迁移和写作系统搭建。

## 根路径 Shared Skills 当前速查

这一节不再按安装来源介绍，而是直接从“根路径 shared skills 怎么用”这个角度做速查。

### 当前实际共享目录

当前 `NovelProject` 根目录下实际生效的 shared skills 在：

- `/Users/qingbin.zhuang/Personal/NovelProject/.claude/skills`
- `/Users/qingbin.zhuang/Personal/NovelProject/.codex/skills`

补充说明：

- 当前这两个目录各有 `41` 个 skills，目录名一一对应。
- `AGENTS.md` 和 `CLAUDE.md` 里的 `.agents/skills/` 更接近结构示意；在当前仓库实际实现里，`Codex` 侧对应的是 `.codex/skills/`。
- 进入某部小说目录后，如果该目录自己也有 `.claude/skills` 或 `.codex/skills`，则优先使用小说本地私有 skill。

### 这些 shared skills 可以怎么理解

如果从用途来分，根路径下这批 shared skills 基本可以看成 6 层能力：

#### 1. 路由与入口

- `cw-router`
  - 不确定当前任务该脑暴、写正文、做文档还是做批评时，先用它判断。

#### 2. 创作与润色

- `cw-brainstorming`
  - 用于探索剧情、角色、设定和章节思路，允许多个方案并存。
- `cw-prose-writing`
  - 用于真正写正文、场景、章节和对白。
- `cw-official-docs`
  - 用于整理已经定稿的设定文档、角色档案、地点说明和 lore wiki。
- `cw-story-critique`
  - 用于对已有文本做反馈、批评和修改建议。
- `cw-style-skill-creator`
  - 用于从现有文本里提炼写作风格，形成后续可复用的 style skill。
- `grey-haven-creative-writing`
  - 用于更通用的写作增强，不限于小说。
- `humanizer-zh`
  - 用于中文去 AI 味和自然化润色。

#### 3. 故事结构分析

- `story-five-elements`
  - 一次性拆出题材、梗概、人物、关系和大情节点。
- `story-type-analyzer`
  - 分析题材类型、创意元素和受众定位。
- `story-summarizer`
  - 生成故事梗概，更偏内容简介。
- `story-outliner`
  - 生成故事大纲，更偏人物、关系和结构梳理。
- `novel-summarizer`
  - 偏小说初筛场景，输出更明确的 500-800 字小说大纲。
- `plot-keypoints`
  - 提炼主线和主要情节点。
- `plot-points-analyzer`
  - 分析关键情节与转折点。
- `detailed-plot-analyzer`
  - 在大情节点基础上继续细化成详细情节点。
- `drama-analyzer`
  - 从戏剧功能角度看情节点和转折。
- `character-profile`
  - 生成人物小传。
- `character-relationships`
  - 梳理人物关系网及其变化。

#### 4. 评估与筛选

- `novel-evaluator`
  - 评估小说质量和市场潜力。
- `story-outline-evaluator`
  - 评估故事大纲是否有开发价值。
- `script-evaluator`
  - 评估剧本的思想性、艺术性和观赏性。
- `ip-evaluator`
  - 评估 IP 改编价值和市场潜力。
- `drama-evaluator`
  - 评估是否适合改编成竖屏短剧。
- `score-analyzer`
  - 对多轮评分结果做统计和评级。

#### 5. 短剧改编与行业分析

- `drama-planner`
  - 做短剧策划案、钩子设计、节奏和情绪价值规划。
- `drama-creator`
  - 直接产出竖屏短剧方案或剧本草稿。
- `knowledge-query`
  - 查询短剧桥段、创作方法和行业知识。
- `series-analyzer`
  - 分析已播剧集，学习结构、桥段和创作手法。
- `web-search`
  - 联网查市场趋势、热门题材和案例。

#### 6. 工作流与工具

- `plot-workflow`
  - 编排“大情节点 + 详细情节点”的一键分析流程。
- `drama-workflow`
  - 编排“情节点 + 戏剧功能”的长文本分析流程。
- `result-integrator`
  - 整合多份分析结果，去重、归类、排序。
- `output-formatter`
  - 把分析结果整理成更规整的报告。
- `text-splitter`
  - 把长文本切成适合处理的片段。
- `text-truncator`
  - 通用长文本截断。
- `novel-truncator`
  - 面向小说场景的长文本截断。
- `file-reference`
  - 解析文件引用和用户提供的材料。
- `mind-map-generator`
  - 把人物关系或情节结构转成思维导图。

### 常见任务怎么选

如果只是想快速判断“现在先用哪个”，可以直接按下面这张速查表走：

| 任务 | 优先使用 |
| --- | --- |
| 还在想点子、理顺方向 | `cw-brainstorming` |
| 开始写章节、场景、对白 | `cw-prose-writing` |
| 把已定稿设定整理成文档 | `cw-official-docs` |
| 对已有文本提反馈 | `cw-story-critique` |
| 想快速拆一部故事的核心结构 | `story-five-elements` / `story-outliner` |
| 想拿到简洁梗概 | `story-summarizer` |
| 想做小说初筛 | `novel-summarizer` + `novel-evaluator` |
| 想判断改编价值 | `ip-evaluator` / `drama-evaluator` |
| 想做短剧方案 | `drama-planner` + `drama-creator` |
| 文本太长，需要预处理 | `text-splitter` + `text-truncator` |
| 最后整理成结构化报告 | `output-formatter` |

一句话概括：

- 根路径 shared skills 负责“通用方法和公共能力”
- 具体小说目录下的规则和私有 skills 负责“这部小说自己的风格、设定和输出要求”

## 已安装 Skill 概览

### 1. `haowjy/creative-writing-skills`

这一套更偏向“小说写作助手”，覆盖从灵感发想到正式写作、批评反馈、设定文档整理的完整链路。

已安装的 6 个 skills：

- `cw-brainstorming`
  - 用于脑暴和创意发想，适合整理角色设定、剧情走向、世界观点子
- `cw-official-docs`
  - 用于整理角色档案、地点设定、背景资料、世界观 wiki
- `cw-prose-writing`
  - 用于写场景、写章节、写对白，偏正式小说 prose 创作
- `cw-router`
  - 作为路由器，帮助判断当前写作任务应该用哪一个 creative writing skill
- `cw-story-critique`
  - 用于批评和反馈，适合检查节奏、人物一致性、情节推进、文本质量
- `cw-style-skill-creator`
  - 用于根据现有文本提炼文风、习惯和写作规则

这套 skills 的特点：

- 偏小说创作和长文本写作
- 偏“作者工作流”，不是简单润色
- 很适合你这种小说项目场景

### 2. `GongLingRui/screen-creative-skills`

这一套更偏向“故事分析 + 影视化改编 + 短剧策划”，数量更多，也更偏中文创作语境。

本次共安装 31 个 skills，核心可以分成 6 类。

#### 创作与策划

- `drama-creator`
  - 用于从零开始创作竖屏短剧方案或剧本
- `drama-planner`
  - 用于做短剧策划案，包括钩子设计、结构设计、情绪价值分析

这一组适合：

- 把小说改成短剧
- 为故事设计更强的节奏和爆点

#### 故事结构分析

- `story-outliner`
- `story-summarizer`
- `story-five-elements`
- `story-type-analyzer`
- `plot-keypoints`
- `plot-points-analyzer`
- `detailed-plot-analyzer`
- `drama-analyzer`

这一组主要作用是：

- 提炼故事大纲
- 分析情节点和关键转折
- 梳理人物、关系、主线、题材
- 把长篇内容压缩成更清晰的结构

#### 人物分析

- `character-profile`
- `character-relationships`

这一组适合：

- 快速生成人物小传
- 整理人物关系网
- 帮助后续角色塑造和改编

#### 评估与筛选

- `drama-evaluator`
- `ip-evaluator`
- `script-evaluator`
- `story-outline-evaluator`
- `novel-evaluator`
- `score-analyzer`

这一组主要是判断内容质量和改编潜力，例如：

- 故事是否适合影视化
- 大纲是否有市场潜力
- 剧本质量如何
- 小说是否有短剧改编价值

#### 工作流与结果整合

- `drama-workflow`
- `plot-workflow`
- `result-integrator`
- `output-formatter`

这一组偏“流程编排”和“报告输出”：

- 适合处理较长文本
- 适合把多个分析结果整合成统一输出
- 适合结构化报告

#### 工具与预处理

- `text-splitter`
- `text-truncator`
- `novel-truncator`
- `novel-summarizer`
- `file-reference`
- `mind-map-generator`
- `knowledge-query`
- `web-search`
- `series-analyzer`

这一组主要解决：

- 长文本切分
- 内容预处理
- 信息抽取
- 外部资料查询
- 思维导图和结构辅助

这套 skills 的特点：

- 更偏中文内容创作
- 更偏故事分析和短剧改编
- 很适合把小说内容做“拆解、评估、改编、重组”

### 3. `greyhaven-ai/claude-code-config` 的 `creative-writing`

这一组更偏“通用写作增强”和“流程化写作质量提升”。

本次安装的 2 个 skills：

- `grey-haven-creative-writing`
  - 用于通用写作提升，覆盖小说、文章、博客、文案等多种写作任务
- `grey-haven-prompt-engineering`
  - 是 `grey-haven-creative-writing` 的依赖，用于补齐其提示工程能力

这一组的特点：

- 不局限于小说
- 更像通用写作工作台
- 适合做草稿优化、结构调整、写作流程增强

### 4. `ComposioHQ/awesome-codex-skills` 的 `content-research-writer`

这一项更偏“研究型写作”。

本次安装的 skill：

- `content-research-writer`
  - 用于调研、整理资料、搭提纲、辅助成文，并强调引用和结构化写作

这一项的特点：

- 适合写资料型内容
- 适合写文章、教程、研究笔记、带引用的内容
- 更强调 research 和 writing 的结合

### 5. `humanizer-zh`

这一项更偏“中文去 AI 味和自然化改写”。

本次安装的 skill：

- `humanizer-zh`
  - 用于去除 AI 生成痕迹，让中文文本更自然、更像真实人类写作

这一项的特点：

- 适合中文润色
- 适合降低模板感、机械感、夸张感
- 适合在正文写完后做最后一轮自然化处理

## 这 5 组 Skills 的分工

`haowjy/creative-writing-skills` 更像小说写作助手，重点在：

- 脑暴
- 正文写作
- 文风提炼
- 批评反馈
- 设定文档

`GongLingRui/screen-creative-skills` 更像故事分析和影视策划工具箱，重点在：

- 大纲提炼
- 人物和情节分析
- 改编评估
- 短剧策划
- 长文本处理

`greyhaven-ai/claude-code-config` 的 `creative-writing` 更偏通用写作增强，重点在：

- 通用写作提升
- 内容结构优化
- 写作流程化改进
- 依赖 prompt engineering 能力做更稳的输出

`content-research-writer` 更偏研究型写作，重点在：

- 调研
- 引用
- 提纲
- 结构化输出

`humanizer-zh` 更偏后处理，重点在：

- 中文润色
- 去 AI 味
- 降低模板化表达

如果是写小说正文、保持文风、整理角色设定，`haowjy/creative-writing-skills` 更强。

如果是分析故事结构、拆情节、判断改编价值、做短剧化处理，`GongLingRui/screen-creative-skills` 更强。

如果是做通用写作增强和流程优化，`greyhaven` 这一组更合适。

如果是边查资料边写文章，`content-research-writer` 更合适。

如果是最后给中文文本去 AI 味、做自然化润色，`humanizer-zh` 更合适。
