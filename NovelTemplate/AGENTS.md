# 《小说名》项目流程与文件约定

> 本文件只管这本书的本地流程、文件位置和任务路由。
> 写法与内容判断看 `CLAUDE.md`；具体执行细节看对应 skill。

## 一、职责边界

- `CLAUDE.md`：本项目写作规则、风格、类型感、人物与设定红线。
- `AGENTS.md`：本地文件结构、章节产物位置、任务路由。
- `.codex/skills/chapter-outline/`：章节大纲阶段的唯一流程来源。
- `.codex/skills/chapter-draft/`：正文原稿阶段的唯一流程来源。
- `.codex/skills/chapter-humanize/`：正文去 AI 清洗阶段的唯一流程来源。
- `.codex/skills/chapter-review/`：章节统一评审与过稿判断的唯一流程来源。
- `.codex/skills/chapter-summary/`：滚动摘要与连续性面板更新的唯一流程来源。
- `.codex/skills/chapter-pipeline/`：整章自动化流水线的唯一总控入口。
- `.codex/skills/_shared/`：多个核心 skill 共用的运行契约与输入基线。

## 二、项目文件结构

```text
小说名/
├── CLAUDE.md                          # 本项目写作规则、风格与红线
├── AGENTS.md                          # 本项目流程、路由与文件约定
├── .codex/skills/                     # Codex 本地 skill
│   ├── chapter-outline/               # 章节大纲流程
│   ├── chapter-draft/                 # 正文原稿流程
│   ├── chapter-humanize/              # 正文去 AI 清洗流程
│   ├── chapter-review/                # 章节统一评审与过稿判断
│   ├── chapter-summary/               # 摘要与长线更新流程
│   ├── chapter-pipeline/              # 整章自动化流水线
│   └── _shared/                       # 多个核心 skill 共用的运行契约与输入基线
│       └── context-baseline.md        # chapter-outline / chapter-draft / chapter-humanize / chapter-review / chapter-summary 共享基准输入
├── docs/superpowers/
│   ├── specs/                         # 设计稿
│   └── plans/                         # 执行计划
├── planning/                          # 人工维护的事实性稳定层
│   ├── README.md                      # planning 导航与文件分工
│   ├── core/
│   │   ├── concept.md                 # 题材定位、核心钩子、卖点、平台节奏要求
│   │   └── canon.md                   # 跨章节稳定正典与人工确认接入的长期硬事实
│   ├── story/
│   │   ├── master-case.md             # 总主线、长线悬念、卷间推进逻辑
│   │   └── outline.md                 # 分卷结构、逐章大纲、阶段推进
│   ├── systems/
│   │   ├── world-bible.md             # 世界底盘、地理、时代、势力、空间气质
│   │   ├── institutions.md            # 制度、组织、权力结构、流程图谱
│   │   └── power-system.md            # 能力体系、资源、限制条件
│   └── characters/
│       ├── README.md                  # 角色目录说明与加载规则
│       ├── CAST_INDEX.md              # 全书唯一角色总索引
│       ├── main_roles/                # 绝对核心长线角色
│       ├── recurring_roles/           # 长线关键配角
│       ├── anchor_roles/              # 关键锚点、亲缘、身份角色
│       ├── volume_roles/              # 卷内角色池，按实际卷数扩展 volXX/
│       └── templates/                 # 角色卡模板
├── manuscript/chapters/               # 章节目录与定稿正文
│   ├── chXXX/                         # 单章工作目录
│   │   ├── outlines/                  # 本章大纲版本
│   │   └── proses/                    # 原稿 / 清洗稿 / 带评审报告的轮次稿
│   └── chXXX.md                       # 本章正文定稿
├── summaries/                         # 自动维护的连续性运行层摘要、索引与连续性面板
│   ├── rolling-summary.md             # 全书逐章摘要
│   ├── continuity-dashboard.md        # 长线、知识状态、能力边界合并面板
│   ├── stable-facts-dashboard.md      # 尚未人工接入 planning 的长期稳定事实暂存面板
│   ├── chapters_info.tsv              # 章节轻量索引表
│   ├── continuity-snapshots/          # continuity-dashboard 快照
│   └── stable-facts-snapshots/        # stable-facts-dashboard 快照
├── context/                           # 原始材料与临时上下文
└── scripts/                           # 本书私有脚本与运行记录
    ├── run_chapters.sh                # 本书本地章节批处理入口
    └── .runs/                         # 本书批处理运行记录
```

- `planning/` 的目录骨架固定。
- `planning/` 里的具体 `.md` 数量按作品需要增减。
- `volume_roles/volXX/` 的卷目录数量按实际卷数增减。
- 新增设定文件时，优先放入语义最准确的分区，而不是直接摊平在 `planning/` 根目录。

## 三、章节任务约定

章节工作默认按 `chapter-outline` → `chapter-draft` → `chapter-humanize` → `chapter-review` → `chapter-summary` 推进；需要整章自动化时走 `chapter-pipeline`。

- 各阶段所需读取文件、补读条件、章节硬要求、生成顺序与联动更新，均以对应阶段 skill 为唯一准绳；跨阶段串联、预设执行与整章自动推进，以 `chapter-pipeline` 为准。
- `AGENTS.md` 不重复列默认读取清单与执行步骤，只约定产物位置：

```text
manuscript/chapters/
├── chXXX/
│   ├── outlines/
│   │   ├── outline_v1.md              # 大纲
│   │   ├── ...
│   │   └── outline_vN.md              # 大纲
│   ├── proses/
│   │   ├── version1-raw.md            # 正文原稿
│   │   ├── version1-anti.md           # 清洗稿
│   │   ├── version1-review.md         # 本轮正文 + 章节评审报告
│   │   └── ...
└── chXXX.md                           # 当前正文版本

summaries/
├── rolling-summary.md                 # 全书滚动摘要
├── continuity-dashboard.md            # 连续性面板
├── stable-facts-dashboard.md          # 长期稳定事实暂存面板
└── chapters_info.tsv                  # 章节轻量索引表
```

- `versionN-review.md` 的含义是“第 N 轮带评审报告的工作稿”，不是“已经最终定稿”。
- 定稿正文路径固定为 `manuscript/chapters/chXXX.md`，不放在 `manuscript/chapters/chXXX/` 目录内。

## 四、任务路由

- 用户说“写第 X 章大纲 / 重做第 X 章大纲”：
  调用 `chapter-outline`。
- 用户说“写第 X 章正文草稿 / 续写当前章草稿”：
  调用 `chapter-draft`。
- 用户说“去 AI / 清洗这一版正文”：
  调用 `chapter-humanize`。
- 用户说“查 / 审 / review / 检查矛盾 / 查设定冲突 / 查角色偏移 / 打分 / 过稿判断”：
  调用 `chapter-review`。
- 用户说“更新摘要 / 同步进度 / 追加滚动摘要 / 更新长线”：
  调用 `chapter-summary`。
- 用户说“自动跑一章 / 跑流水线 / 用 preset 跑 chXXX”：
  调用 `chapter-pipeline`。


## 五、长期约束

- `planning/` 是人工维护的事实性稳定层。
- `.codex/skills/_shared/context-baseline.md` 定义 `chapter-outline`、`chapter-draft`、`chapter-humanize`、`chapter-review`、`chapter-summary` 的共享基准输入；五者都应先读此文件，再补各自专属输入。
- `planning/core/canon.md` 只收已锁基础事实、跨章节成立的长期判断与人工确认接入的稳定事实，不写章节流水、当前状态与连续性运行层进度，不由自动流程直接改写。
- `rolling-summary.md` 在开写前允许为空；开写后按章节顺序维护。
- `continuity-dashboard.md` 只写当前状态，不写章节流水账。
- `stable-facts-dashboard.md` 只记录已定稿、已过冲突检验、会长期约束后续写作、但尚未人工接入 `planning/` 的稳定事实暂存项；它不是章节流水，也不是当前状态面板。
- `summaries/` 是自动维护的连续性运行层，承担正文连续性的增量记录：章节摘要、章节索引、长线状态、知识状态、能力边界与限制边界，以及长期稳定事实暂存项。
- 新章节若与 `planning/` 已锁稳定设定正面冲突，一律视为最高优先级 blocker，必须在评审阶段解决，不得进入定稿与 `summaries/`。
- `rolling-summary.md`、`continuity-dashboard.md`、`stable-facts-dashboard.md` 若与 `planning/` 冲突，以 `planning/` 为准，并视为需人工清理的连续性运行层异常记录。

## 六、冲突处理

- 大纲流程若与 `AGENTS.md` 重复，以 `chapter-outline` 为准。
- 原稿流程若与 `AGENTS.md` 重复，以 `chapter-draft` 为准。
- 去 AI 清洗流程若与 `AGENTS.md` 重复，以 `chapter-humanize` 为准。
- 审查与评分流程若与 `AGENTS.md` 重复，以 `chapter-review` 为准。
- 摘要更新流程若与 `AGENTS.md` 重复，以 `chapter-summary` 为准。
- 整章自动化流程若与 `AGENTS.md` 重复，以 `chapter-pipeline` 为准。
- 写法和内容判断若与 `AGENTS.md` 冲突，以 `CLAUDE.md` 为准。
