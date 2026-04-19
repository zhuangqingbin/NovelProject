# 《掌诏》项目流程与文件约定

> 本文件只管这本书的本地流程、文件位置和任务路由。
> 写法与内容判断看 `CLAUDE.md`；具体执行细节看对应 skill。

## 一、职责边界

- `CLAUDE.md`：本书写作规则、风格、类型感、人物与程序红线。
- `AGENTS.md`：本地文件结构、章节产物位置、任务路由。
- `.codex/skills/chapter-outline/`：章节大纲阶段的唯一流程来源。
- `.codex/skills/chapter-draft/`：正文原稿阶段的唯一流程来源。
- `.codex/skills/chapter-humanize/`：正文去 AI 清洗阶段的唯一流程来源。
- `.codex/skills/chapter-review/`：章节统一评审与过稿判断的唯一流程来源。
- `.codex/skills/chapter-summary/`：滚动摘要与连续性面板的唯一更新流程来源。
- `.codex/skills/chapter-pipeline/`：整章自动化流程的唯一总控入口。

## 二、项目文件结构

```text
掌诏/
├── CLAUDE.md                          # 本书写作规则、风格与红线
├── AGENTS.md                          # 本书流程、路由与文件约定
├── .codex/skills/                     # Codex 本地 skill
│   ├── chapter-outline/               # 章节大纲阶段
│   ├── chapter-draft/                 # 正文原稿阶段
│   ├── chapter-humanize/              # 去 AI 清洗阶段
│   ├── chapter-review/                # 统一评审与过稿判断流程
│   ├── chapter-summary/               # 摘要与连续性更新流程
│   ├── chapter-pipeline/              # 整章自动化总控
│   └── _shared/                       # 多个核心 skill 共用的运行契约与输入基线
│       └── context-baseline.md        # chapter-outline / chapter-draft / chapter-humanize / chapter-review / chapter-summary 共享基准输入
├── planning/                          # 人工维护的事实性稳定层
│   ├── concept.md                     # 题材定位、核心钩子、卖点、卷级结构
│   ├── world-bible.md                 # 王朝状态、派系、空间气质、世界底盘
│   ├── institutions.md                # 尚制局、中书、门下、王府、御前、宗正等制度与权限
│   ├── procedure-map.md               # 文书层级、句式锚点、当前不可回退限制
│   ├── master-case.md                 # 废储旧案、四条长线、阶段推进
│   ├── characters/                    # 角色卡目录、总索引与模板
│   │   ├── README.md                  # 角色目录说明与加载规则
│   │   ├── CAST_INDEX.md              # 全书唯一角色总索引
│   │   ├── main_roles/                # 绝对核心长线角色
│   │   ├── recurring_roles/           # 长线关键配角
│   │   ├── anchor_roles/              # 旧案、亲缘、身份锚点角色
│   │   ├── volume_roles/               # 四卷卷内角色池
│   │   │   ├── vol01/
│   │   │   ├── vol02/
│   │   │   ├── vol03/
│   │   │   └── vol04/
│   │   └── templates/                 # 角色卡模板
│   ├── outline.md                     # 四卷结构与逐章章节卡
│   └── canon.md                       # 跨章节正典与人工确认接入的长期稳定事实
├── manuscript/chapters/               # 章节目录
│   ├── chXXX.md                       # 本章正文定稿
│   └── chXXX/                         # 单章工作目录
│       ├── outlines/                  # 本章大纲版本
│       │   ├── outline_v1.md
│       │   └── ...
│       │   ├── outline_vN.md
│       ├── proses/                    # 原稿 / 清洗稿 / 带评审报告的轮次稿
│       │   ├── version1-raw.md
│       │   ├── version1-anti.md
│       │   ├── version1-review.md
│       │   └── ...
├── summaries/                         # 自动维护的连续性运行层
│   ├── rolling-summary.md             # 全书逐章摘要
│   ├── continuity-dashboard.md        # 长线、知识状态、程序边界合并面板
│   ├── stable-facts-dashboard.md      # 尚未人工接入 planning 的长期稳定事实暂存面板
│   ├── chapters_info.tsv              # 章节轻量索引表（字数 / 一句话简介 / 定稿评分等）
│   ├── continuity-snapshots/          # continuity-dashboard 快照
│   └── stable-facts-snapshots/        # stable-facts-dashboard 快照
├── context/                           # 原始材料与临时上下文

```

## 三、章节任务约定

章节工作默认按 `chapter-outline` → `chapter-draft` → `chapter-humanize` → `chapter-review` → `chapter-summary` 推进；需要整章自动化时走 `chapter-pipeline`。

- 各阶段所需读取文件、补读条件、章节硬要求、生成顺序与联动更新，均以对应阶段 skill 为唯一准绳；跨阶段串联、预设执行与整章自动推进，以 `chapter-pipeline` 为准。
- `AGENTS.md` 不重复列默认读取清单与执行步骤，只约定产物位置：

```text
manuscript/chapters/
├── chXXX.md                           # 当前正文版本
└── chXXX/
    ├── outlines/
    │   │── outline_v1.md              # 大纲
    │   │── ...
    │   └── outline_vN.md              # 大纲
    ├── proses/
    │   ├── version1-raw.md            # 正文原稿
    │   ├── version1-anti.md           # 清洗稿
    │   ├── version1-review.md         # 本轮正文 + 章节评审报告
    │   └── ...

summaries/
├── rolling-summary.md                 # 全书滚动摘要
├── continuity-dashboard.md            # 连续性面板
├── stable-facts-dashboard.md          # 长期稳定事实暂存面板
└── chapters_info.tsv                  # 章节轻量索引表
```

- `versionN-review.md` 的含义是“第 N 轮带评审报告的工作稿”，不是“已经最终定稿”。
- 定稿正文路径固定为 `manuscript/chapters/chXXX.md`，不放在 `manuscript/chapters/chXXX/` 目录内。

## 四、摘要与长线文件

### 4.1 `rolling-summary.md`

- 文件初始化时可以为空。
- 正文开始写作后，按章节顺序追加。
- 每章至少记录三件事：这一章发生了什么、推进了哪条线、留下了什么待追问题。
- 用途是给后续章节快速回看前情，避免每次都回翻全文。

### 4.2 `continuity-dashboard.md`

- 不按章节追加，而是按“当前状态”聚合。
- 用于统一维护三类连续性信息：
  1. 四条贯穿线的当前状态
  2. 核心角色的知识状态
  3. 谢知微及关键角色的程序 / 权限边界
- 这里只写“当前状态”，不承接尚未人工接入 `planning/` 的长期稳定事实；那部分单列到 `stable-facts-dashboard.md`
- 首次可先按当前已锁设定建立，后续由 `chapter-summary` 增量维护；或者由 `chapter-summary` 创建，后续只增量修改受影响条目。
- `chapter-summary` 当前只负责新定稿章节的增量追加，并保留连续性快照；不负责回退、删章和重建。

### 4.3 `stable-facts-dashboard.md`

- 用于记录“已定稿正文中已经成立、会长期约束后续写作、但尚未人工接入 `planning/`”的稳定事实暂存项。
- 只收通过 `chapter-review`、且与 `planning/` 无冲突的长期事实；不收章节流水、瞬时状态、短期情绪。
- 不按章节流水追加，而是按事实条目维护“当前仍待人工接入”的面板；人工接入 `planning/` 后，应从当前面板移除对应条目。
- 由 `chapter-summary` 增量维护，并保留快照 `summaries/stable-facts-snapshots/snapshot-after-chXXX.md`。

### 4.4 `chapters_info.tsv`

- 一章一行，作为全书章节轻量索引，不替代 `rolling-summary.md`。
- 用于快速查看章节编号、标题、正文字数、一句话简介、定稿版本与定稿评分。
- 由 `chapter-summary` 在新定稿章节写入 `summaries/` 时同步增量维护。
- 评分信息以批准版 `versionX-review.md` 中的稳定 JSON 为准；不重新计算，不从人读版结论反推。
- 正文字数只统计批准版 `versionX-review.md` 的正文主文，不含 Markdown 标题行，不含评审报告、分隔线、附录、说明文字。

## 五、任务路由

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


## 六、长期约束

- `planning/` 是人工维护的事实性稳定层。
- `.codex/skills/_shared/context-baseline.md` 定义 `chapter-outline`、`chapter-draft`、`chapter-humanize`、`chapter-review`、`chapter-summary` 的共享基准输入；五者都应先读此文件，再补各自专属输入。
- `planning/canon.md` 只收已锁基础事实、跨章节成立的长期判断与人工确认接入的稳定事实，不写章节流水与当前状态，不由自动流程直接改写。
- `rolling-summary.md` 在开写前允许为空；开写后按章节顺序维护。
- `continuity-dashboard.md` 只写当前状态，不写章节流水账。
- `stable-facts-dashboard.md` 只记录已定稿、已过冲突检验、会长期约束后续写作、但尚未人工接入 `planning/` 的稳定事实暂存项；它不是章节流水，也不是当前状态面板。
- `summaries/` 是自动维护的连续性运行层，承担正文连续性的增量记录：章节摘要、章节索引、长线状态、知识状态、程序边界，以及长期稳定事实暂存项。
- 新章节若与 `planning/` 已锁稳定设定正面冲突，一律视为最高优先级 blocker，必须在评审阶段解决，不得进入定稿与 `summaries/`。
- `rolling-summary.md`、`continuity-dashboard.md`、`stable-facts-dashboard.md` 若与 `planning/` 冲突，以 `planning/` 为准，并视为需人工清理的连续性运行层异常记录。

## 七、冲突处理

- 大纲流程若与 `AGENTS.md` 重复，以 `chapter-outline` 为准。
- 原稿流程若与 `AGENTS.md` 重复，以 `chapter-draft` 为准。
- 去 AI 清洗流程若与 `AGENTS.md` 重复，以 `chapter-humanize` 为准。
- 审查与评分流程若与 `AGENTS.md` 重复，以 `chapter-review` 为准。
- 摘要更新流程若与 `AGENTS.md` 重复，以 `chapter-summary` 为准。
- 整章自动化流程若与 `AGENTS.md` 重复，以 `chapter-pipeline` 为准。
- 写法和内容判断若与 `AGENTS.md` 冲突，以 `CLAUDE.md` 为准。
