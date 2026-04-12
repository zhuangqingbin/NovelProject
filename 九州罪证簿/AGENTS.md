# 《九州罪证簿》项目流程与文件约定

> 本文件只管这本书的本地流程、文件位置和任务路由。
> 写法与内容判断看 `CLAUDE.md`；具体执行细节看对应 skill。

## 一、职责边界

- `CLAUDE.md`：本书写作规则、风格、类型感、人物与修行红线。
- `AGENTS.md`：本地文件结构、章节产物位置、任务路由。
- `.codex/skills/chapter-writer/`：写章节、续写、重做章节大纲的唯一流程来源。
- `.codex/skills/chapter-review/`：章节统一评审与过稿判断的唯一流程来源。
- `.codex/skills/summary-updater/`：滚动摘要与连续性面板的唯一更新流程来源。

## 二、项目文件结构

```text
九州罪证簿/
├── CLAUDE.md                          # 本书写作规则、风格与红线
├── AGENTS.md                          # 本书流程、路由与文件约定
├── 九州罪证簿_题材整理稿.md              # 第一真源，回源核对用
├── .codex/skills/                     # Codex 本地 skill
│   ├── chapter-writer/                # 章节生成流程
│   ├── chapter-review/                # 章节统一评审与过稿判断
│   ├── summary-updater/               # 摘要与长线更新流程
│   └── anti-slop/                     # 正文去 AI 腔清洗
├── planning/                          # 人工维护的稳定设定层
│   ├── concept.md                     # 题材定位、核心钩子、卖点、平台节奏要求
│   ├── master-case.md                 # 总母案（清人名→清旧契→清归属）、四条贯穿线、卷间连贯逻辑
│   ├── world-bible.md                 # 九州地理、州域资源、势力四层（皇朝/宗门/旧神/地方帮派）、妖案流程
│   ├── institutions.md                # 三司（执刀/刑狱/罪证）、焚卷台、州册、总册预审、总簿、总册库
│   ├── power-system.md                # 五条修路、六境小级别、破境图、克制关系、能力总表
│   ├── characters.md                  # 角色档案（四层结构）、修路分配、声音指纹、知识状态、终局落位
│   ├── outline.md                     # 七卷分卷结构、逐章大纲、每卷五层翻面与修炼推进
│   └── canon.md                       # 已锁硬事实与人工确认接入的正文事实
├── manuscript/chapters/chXXX/         # 单章工作目录
│   ├── outlines/                      # 本章大纲版本
│   │   ├── outline_v1.md
│   │   └── ...
│   │   ├── outline_vN.md
│   ├── proses/                        # 原稿 / 清洗稿 / 带评审报告的轮次稿
│   │   ├── version1-raw.md
│   │   ├── version1-anti.md
│   │   ├── version1-review.md
│   │   └── ...
│   └── chXXX.md                       # 本章正文定稿
├── summaries/                         # 自动维护的运行层摘要与连续性面板
│   ├── rolling-summary.md             # 全书逐章摘要
│   └── continuity-dashboard.md        # 长线、知识状态、修行边界合并面板
├── context/                           # 原始材料与临时上下文

```

## 三、章节任务约定

当任务进入“写章节 / 续写 / 重做章节大纲”时，默认走 `chapter-writer`。

- 章节写作所需读取文件、补读条件、章节硬要求、生成顺序、审查清洗顺序、定稿后联动更新，均以 `chapter-writer` 为唯一准绳。
- `AGENTS.md` 不重复列默认读取清单与执行步骤，只约定产物位置：

```text
manuscript/chapters/chXXX/
├── outlines/
│   │── outline_v1.md                  # 大纲
│   │── ...
│   └── outline_vN.md                  # 大纲
├── proses/
│   ├── version1-raw.md                # 正文原稿
│   ├── version1-anti.md               # 清洗稿
│   ├── version1-review.md             # 本轮正文 + 章节评审报告
│   └── ...
└── chXXX.md                           # 当前正文版本

summaries/
├── rolling-summary.md                 # 全书滚动摘要
└── continuity-dashboard.md            # 连续性面板
```

- `versionN-review.md` 的含义是“第 N 轮带评审报告的工作稿”，不是“已经最终定稿”。

## 四、摘要与长线文件

### 4.1 `rolling-summary.md`

- 文件初始化时可以为空。
- 正文开始写作后，按章节顺序追加。
- 记录每章发生了什么、推进了什么、留下了什么。
- 用于后续章节写作时快速回看前情和活跃伏笔。

### 4.2 `continuity-dashboard.md`

- 不按章节追加，而是按“当前状态”聚合。
- 用于统一维护三类连续性信息：
  1. 四条贯穿线的当前状态
  2. 核心角色的知识状态
  3. 宁无咎及关键角色的修行 / 能力边界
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
- `summaries/` 承担正文连续性的自动增量记录：章节摘要、长线状态、知识状态、修行边界、正文增量事实候选等。
- `rolling-summary.md` 与 `continuity-dashboard.md` 若说法不一致，以最新定稿章节回校；若与 `planning/` 冲突，视为需人工裁决的设定漂移。

## 七、冲突处理

- 章节流程若与 `AGENTS.md` 重复，以 `chapter-writer` 为准。
- 审查与评分流程若与 `AGENTS.md` 重复，以 `chapter-review` 为准。
- 摘要更新流程若与 `AGENTS.md` 重复，以 `summary-updater` 为准。
- 写法和内容判断若与 `AGENTS.md` 冲突，以 `CLAUDE.md` 为准。
