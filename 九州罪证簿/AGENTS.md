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
├── .codex/skills/                     # Codex 本地 skill
│   ├── chapter-writer/                # 章节生成流程
│   ├── chapter-review/                # 章节统一评审与过稿判断
│   ├── summary-updater/               # 摘要与长线更新流程
│   ├── anti-slop/                     # 正文去 AI 腔清洗
│   └── _shared/                       # 多个核心 skill 共用的运行契约与输入基线
│       └── context-baseline.md        # chapter-writer / chapter-review / summary-updater 共享基准输入
├── planning/                          # 人工维护的事实性稳定层
│   ├── README.md                      # planning 导航与文件分工
│   ├── core/
│   │   ├── concept.md                 # 题材定位、核心钩子、卖点、平台节奏要求
│   │   └── canon.md                   # 跨卷稳定正典与人工确认接入的长期硬事实
│   ├── systems/
│   │   ├── world-bible.md             # 九州地理、州域资源、势力四层（皇朝/宗门/旧神/地方帮派）、妖案流程
│   │   ├── institutions.md            # 三司（执刀/刑狱/罪证）、焚卷台、州册、总册预审、总簿、总册库
│   │   └── power-system.md            # 五条修路、六境小级别、破境图、克制关系、能力总表
│   ├── story/
│   │   ├── master-case.md             # 总母案（清人名→清旧契→清归属）、四条贯穿线、卷间连贯逻辑
│   │   └── outline.md                 # 七卷分卷结构、逐章大纲、每卷五层翻面与修炼推进
│   ├── characters/                    # 结构化角色卡、总索引与模板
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
├── manuscript/chapters/               # 章节目录与定稿正文
│   ├── chXXX/                         # 单章工作目录
│   │   ├── outlines/                  # 本章大纲版本
│   │   │   ├── outline_v1.md
│   │   │   └── ...
│   │   │   ├── outline_vN.md
│   │   ├── proses/                    # 原稿 / 清洗稿 / 带评审报告的轮次稿
│   │   │   ├── version1-raw.md
│   │   │   ├── version1-anti.md
│   │   │   ├── version1-review.md
│   │   │   └── ...
│   └── chXXX.md                       # 本章正文定稿
├── summaries/                         # 自动维护的连续性运行层
│   ├── rolling-summary.md             # 全书逐章摘要
│   ├── continuity-dashboard.md        # 长线、知识状态、修行边界合并面板
│   ├── stable-facts-dashboard.md      # 尚未人工接入 planning 的长期稳定事实暂存面板
│   ├── chapters_info.tsv              # 章节轻量索引表（字数 / 一句话简介 / 定稿评分等）
│   ├── continuity-snapshots/          # continuity-dashboard 快照
│   └── stable-facts-snapshots/        # stable-facts-dashboard 快照
├── context/                           # 原始材料与临时上下文

```

## 三、章节任务约定

当任务进入“写章节 / 续写 / 重做章节大纲”时，默认走 `chapter-writer`。

- 章节写作所需读取文件、补读条件、章节硬要求、生成顺序、审查清洗顺序、定稿后联动更新，均以 `chapter-writer` 为唯一准绳。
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
- 这里只写“当前状态”，不承接尚未人工接入 `planning/` 的长期稳定事实；那部分单列到 `stable-facts-dashboard.md`
- 首次可先按当前已锁设定建立，后续由 `summary-updater` 增量维护；或者由 `summary-updater` 创建，后续只增量修改受影响条目。
- `summary-updater` 当前只负责新定稿章节的增量追加，并保留连续性快照；不负责回退、删章和重建。

### 4.3 `stable-facts-dashboard.md`

- 用于记录“已定稿正文中已经成立、会长期约束后续写作、但尚未人工接入 `planning/`”的稳定事实暂存项。
- 只收通过 `chapter-review`、且与 `planning/` 无冲突的长期事实；不收章节流水、瞬时状态、短期情绪。
- 不按章节流水追加，而是按事实条目维护“当前仍待人工接入”的面板；人工接入 `planning/` 后，应从当前面板移除对应条目。
- 由 `summary-updater` 增量维护，并保留快照 `summaries/stable-facts-snapshots/snapshot-after-chXXX.md`。

### 4.4 `chapters_info.tsv`

- 一章一行，作为全书章节轻量索引，不替代 `rolling-summary.md`。
- 用于快速查看章节编号、标题、正文字数、一句话简介、定稿版本与定稿评分。
- 由 `summary-updater` 在新定稿章节写入 `summaries/` 时同步增量维护。
- 评分信息以批准版 `versionX-review.md` 中的稳定 JSON 为准；不重新计算，不从人读版结论反推。
- 正文字数只统计批准版 `versionX-review.md` 的正文主文，不含 Markdown 标题行，不含评审报告、分隔线、附录、说明文字。

## 五、任务路由

- 用户说“写第 X 章 / 写 chXXX / 续写当前章 / 重做第 X 章大纲”：
  调用 `chapter-writer`。
- 用户说“查 / 审 / review / 检查矛盾 / 查设定冲突 / 查角色偏移 / 打分 / 过稿判断”：
  调用 `chapter-review`。
- 用户说“更新摘要 / 同步进度 / 追加滚动摘要 / 更新长线”：
  调用 `summary-updater`。


## 六、长期约束

- `planning/` 是人工维护的事实性稳定层。
- `.codex/skills/_shared/context-baseline.md` 定义 `chapter-writer`、`chapter-review`、`summary-updater` 的共享基准输入；三者都应先读此文件，再补各自专属输入。
- `planning/core/canon.md` 只收已锁基础事实、跨章节成立的长期判断与人工确认接入的稳定事实，不写章节流水、当前状态与连续性运行层进度，不由自动流程直接改写。
- `rolling-summary.md` 在开写前允许为空；开写后按章节顺序维护。
- `continuity-dashboard.md` 只写当前状态，不写章节流水账。
- `stable-facts-dashboard.md` 只记录已定稿、已过冲突检验、会长期约束后续写作、但尚未人工接入 `planning/` 的稳定事实暂存项；它不是章节流水，也不是当前状态面板。
- `summaries/` 是自动维护的连续性运行层，承担正文连续性的增量记录：章节摘要、章节索引、长线状态、知识状态、修行边界，以及长期稳定事实暂存项。
- 新章节若与 `planning/` 已锁稳定设定正面冲突，一律视为最高优先级 blocker，必须在评审阶段解决，不得进入定稿与 `summaries/`。
- `rolling-summary.md`、`continuity-dashboard.md`、`stable-facts-dashboard.md` 若与 `planning/` 冲突，以 `planning/` 为准，并视为需人工清理的连续性运行层异常记录。

## 七、冲突处理

- 章节流程若与 `AGENTS.md` 重复，以 `chapter-writer` 为准。
- 审查与评分流程若与 `AGENTS.md` 重复，以 `chapter-review` 为准。
- 摘要更新流程若与 `AGENTS.md` 重复，以 `summary-updater` 为准。
- 写法和内容判断若与 `AGENTS.md` 冲突，以 `CLAUDE.md` 为准。
