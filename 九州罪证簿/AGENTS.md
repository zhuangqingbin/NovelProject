# 《九州罪证簿》项目流程与文件约定

> 本文件只管这本书的本地流程、文件位置和任务路由。
> 写法与内容判断看 `CLAUDE.md`；具体执行细节看对应 skill。

## 一、职责边界

- `CLAUDE.md`：本书写作规则、风格、类型感、人物与修行红线。
- `AGENTS.md`：本地文件结构、章节产物位置、任务路由。
- `.codex/skills/chapter-outline/SKILL.md`：章节大纲阶段的唯一流程来源（已内联本书专属规则，runtime 権威）。
- `.codex/skills/chapter-draft/SKILL.md`：正文原稿阶段的唯一流程来源（已内联本书专属规则，runtime 権威）。
- `.codex/skills/chapter-humanize/SKILL.md`：正文去 AI 清洗阶段的唯一流程来源（已内联本书专属规则，runtime 権威）。
- `.codex/skills/chapter-review/SKILL.md`：章节统一评审与过稿判断的唯一流程来源（已内联本书专属 blocker/维度/阈值，runtime 権威）。
- `.codex/skills/chapter-summary/SKILL.md`：滚动摘要与连续性面板更新的唯一流程来源（已内联本书专属字段与术语约束，runtime 権威）。
- `.codex/skills/chapter-pipeline/SKILL.md`：整章自动化流水线的唯一总控入口（已内联本书 preset 与预算覆写，runtime 権威）。
- `NovelTemplate/.codex/skills/` 仅作为"新书初始化模板"，不参与本书 runtime 装配；历史覆写差异快照见 `docs/skill-overrides-snapshot.md`。

## 二、项目文件结构

```text
九州罪证簿/
├── CLAUDE.md                          # 本书写作规则、风格与红线
├── AGENTS.md                          # 本书流程、路由与文件约定
├── .codex/skills/                     # Codex 本地 skill
│   ├── chapter-outline/               # 章节大纲流程
│   ├── chapter-draft/                 # 正文原稿流程
│   ├── chapter-humanize/              # 正文去 AI 清洗流程
│   ├── chapter-review/                # 章节统一评审与过稿判断
│   ├── chapter-summary/               # 摘要与长线更新流程
│   ├── chapter-pipeline/              # 整章自动化流水线
│   └── _shared/                       # 多个核心 skill 共用的运行契约
│       ├── guardrails.md              # 通则：硬数字、canonical 纪律、通用输出约束
│       └── review-schema.md           # chapter-review 输出 JSON schema（供 review / summary 共同遵循）
├── planning/                          # 人工维护的事实性稳定层
│   ├── README.md                      # planning 导航与文件分工
│   ├── core/
│   │   ├── concept.md                 # 题材定位、核心钩子、卖点、平台节奏要求
│   │   ├── canon.md                   # 跨卷稳定正典与人工确认接入的长期硬事实
│   │   └── chapter-segment-map.md     # 章节-段映射（人工维护；skill 只读不写）
│   ├── systems/
│   │   ├── world-bible.md             # 九州地理、州域资源、势力四层（皇朝/宗门/旧神/地方帮派）、妖案流程
│   │   ├── institutions/              # 四司职能、罪证司层级、落簿流程、城隍夜库、其他机构（拆分目录）
│   │   └── power-system/              # 六境公式、五修路、破境规则、克制关系（拆分目录）
│   ├── story/
│   │   ├── master-case/               # 总母案拆分目录（README/four-lines/volumes-overview/final-verdict）
│   │   ├── outline.md                 # 瘦索引：全书通用规则 + 七卷索引表
│   │   └── outline_volumes/           # 各卷 overview.md（卷级概述）与 chapters.md（逐章大纲，仅已展开卷有）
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
├── manuscript/snapshots/              # 分层 snapshot 缓存（pipeline 全自动生成，只机器写）
│   ├── canon.snapshot.md              # Layer 1：全书硬事实（canon/concept/master-case README/four-lines/CAST_INDEX/systems README/stable-facts）
│   └── vol<N>.snapshot.md             # Layer 2：本卷设定 + 近期动态（vol overview/chapters + segment 并集 + rolling-summary 近章/continuity 热区）
├── summaries/                         # 自动维护的连续性运行层
│   ├── rolling-summary.md             # 全书逐章摘要
│   ├── continuity-dashboard.md        # 长线、知识状态、修行边界合并面板
│   ├── stable-facts-dashboard.md      # 尚未人工接入 planning 的长期稳定事实暂存面板
│   ├── chapters_info.tsv              # 章节轻量索引表（字数 / 一句话简介 / 定稿评分等）
│   ├── continuity-snapshots/          # continuity-dashboard 快照
│   └── stable-facts-snapshots/        # stable-facts-dashboard 快照
├── context/                           # 原始材料与临时上下文（作者私有，Pipeline 不碰）

```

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
- `chapter-outline` 按 `.codex/skills/chapter-outline/read-protocol.md` 读取 `planning/` 与 `summaries/`，并把上下文机械拼接成 `manuscript/chapters/<chapter_id>/outlines/outline_vN-context.md` snapshot；`chapter-draft` / `chapter-review` / `chapter-summary` 只读该 snapshot，不回源 `planning/` 与 `summaries/`；`chapter-humanize` 只读当前版 `versionX-raw.md`。`.codex/skills/_shared/guardrails.md` 承担通则（硬数字、canonical 纪律、通用输出约束），`.codex/skills/_shared/review-schema.md` 定义 `chapter-review` 输出 JSON schema。
- `planning/core/canon.md` 只收已锁基础事实、跨章节成立的长期判断与人工确认接入的稳定事实，不写章节流水、当前状态与连续性运行层进度，不由自动流程直接改写。
- `rolling-summary.md` 在开写前允许为空；开写后按章节顺序维护。
- `continuity-dashboard.md` 只写当前状态，不写章节流水账。
- `stable-facts-dashboard.md` 只记录已定稿、已过冲突检验、会长期约束后续写作、但尚未人工接入 `planning/` 的稳定事实暂存项；它不是章节流水，也不是当前状态面板。
- `summaries/` 是自动维护的连续性运行层，承担正文连续性的增量记录：章节摘要、章节索引、长线状态、知识状态、修行边界，以及长期稳定事实暂存项。
- 新章节若与 `planning/` 已锁稳定设定正面冲突，一律视为最高优先级 blocker，必须在评审阶段解决，不得进入定稿与 `summaries/`。
- `rolling-summary.md`、`continuity-dashboard.md`、`stable-facts-dashboard.md` 若与 `planning/` 冲突，以 `planning/` 为准，并视为需人工清理的连续性运行层异常记录。
- 各阶段 runtime 権威来源是本地 `.codex/skills/<stage>/SKILL.md`；骨架规则与本书覆写已内联，不再从 `NovelTemplate/` 或 `OVERRIDE.md` 读取。历史覆写差异备忘见 `docs/skill-overrides-snapshot.md`。

## 七、冲突处理

- 大纲流程若与 `AGENTS.md` 重复，以 `chapter-outline` 为准。
- 原稿流程若与 `AGENTS.md` 重复，以 `chapter-draft` 为准。
- 去 AI 清洗流程若与 `AGENTS.md` 重复，以 `chapter-humanize` 为准。
- 审查与评分流程若与 `AGENTS.md` 重复，以 `chapter-review` 为准。
- 摘要更新流程若与 `AGENTS.md` 重复，以 `chapter-summary` 为准。
- 整章自动化流程若与 `AGENTS.md` 重复，以 `chapter-pipeline` 为准。
- 写法和内容判断若与 `AGENTS.md` 冲突，以 `CLAUDE.md` 为准。
