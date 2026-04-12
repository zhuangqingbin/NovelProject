# 《掌诏》项目流程与文件约定

> 本文件只管这本书的本地流程、文件位置和任务路由。
> 写法与内容判断看 `CLAUDE.md`；具体执行细节看对应 skill。

## 一、职责边界

- `CLAUDE.md`：本书写作规则、风格、类型感、人物与程序红线。
- `AGENTS.md`：本地文件结构、章节产物位置、任务路由。
- `.codex/skills/chapter-writer/`：写章节、续写、重做章节大纲的唯一流程来源。
- `.codex/skills/chapter-review/`：章节统一评审与过稿判断的唯一流程来源。
- `.codex/skills/summary-updater/`：滚动摘要与连续性面板的唯一更新流程来源。

## 二、项目文件结构

```text
掌诏/
├── CLAUDE.md                          # 本书写作规则、风格与红线
├── AGENTS.md                          # 本书流程、路由与文件约定
├── .codex/skills/                     # Codex 本地 skill
│   ├── chapter-writer/                # 章节生成流程
│   ├── chapter-review/                # 统一评审与过稿判断流程
│   ├── summary-updater/               # 摘要与长线更新流程
│   └── anti-slop/                     # 正文去 AI 腔清洗
├── planning/                          # 人工维护的稳定设定层
│   ├── concept.md                     # 题材定位、核心钩子、卖点、卷级结构
│   ├── world-bible.md                 # 王朝状态、派系、空间气质、世界底盘
│   ├── institutions.md                # 尚制局、中书、门下、王府、御前、宗正等制度与权限
│   ├── procedure-map.md               # 文书层级、句式锚点、当前不可回退限制
│   ├── master-case.md                 # 废储旧案、四条长线、阶段推进
│   ├── characters.md                  # 角色档案、声音指纹、当前阶段、不可写崩点
│   ├── outline.md                     # 四卷结构与逐章章节卡
│   └── canon.md                       # 当前正典与人工确认接入的正文事实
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
├── summaries/                         # 自动维护的运行层摘要与连续性面板
│   ├── rolling-summary.md             # 全书逐章摘要
│   └── continuity-dashboard.md        # 长线、知识状态、程序边界合并面板
├── context/                           # 原始材料与临时上下文

```

## 三、章节任务约定

当任务进入“写章节 / 续写 / 重做章节大纲”时，默认走 `chapter-writer`。

- 章节写作所需读取文件、补读条件、章节硬要求、生成顺序、审查清洗顺序、定稿后联动更新，均以 `chapter-writer` 为唯一准绳。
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
└── continuity-dashboard.md            # 连续性面板
```

- `versionN-review.md` 的含义是“第 N 轮带评审报告的工作稿”，不是“已经最终定稿”。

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
- 首次可先按当前已锁设定建立，后续由 `summary-updater` 增量维护；或者由 `summary-updater` 创建，后续只增量修改受影响条目。
- 快照、回退与中途删章重建规则，以 `summary-updater` 为准。

## 五、任务路由

- 用户说“写第 X 章 / 写 chXXX / 续写当前章 / 重做第 X 章大纲”：
  调用 `chapter-writer`。
- 用户说“查 / 审 / review / 检查矛盾 / 查设定冲突 / 查角色偏移 / 打分 / 过稿判断”：
  调用 `chapter-review`。
- 用户说“更新摘要 / 同步进度 / 追加滚动摘要 / 更新长线”：
  调用 `summary-updater`。


## 六、长期约束

- `planning/` 是人工维护的稳定设定层。
- `planning/canon.md` 只收已锁基础事实、当前阶段锚点与人工确认接入的正文事实，不由自动流程直接改写。
- `rolling-summary.md` 在开写前允许为空；开写后按章节顺序维护。
- `continuity-dashboard.md` 只写当前状态，不写章节流水账。
- `summaries/` 承担正文连续性的自动增量记录：章节摘要、长线状态、知识状态、程序边界、正文增量事实候选等。
- `rolling-summary.md` 与 `continuity-dashboard.md` 若说法不一致，以最新定稿章节回校；若与 `planning/` 冲突，视为需人工裁决的设定漂移。

## 七、冲突处理

- 章节流程若与 `AGENTS.md` 重复，以 `chapter-writer` 为准。
- 审查与评分流程若与 `AGENTS.md` 重复，以 `chapter-review` 为准。
- 摘要更新流程若与 `AGENTS.md` 重复，以 `summary-updater` 为准。
- 写法和内容判断若与 `AGENTS.md` 冲突，以 `CLAUDE.md` 为准。
