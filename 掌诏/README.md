# 《掌诏》项目目录说明

> 本文件用于记录本小说项目的完整目录结构与各文件的职责。
> 新建小说时可参照此结构复制脚手架，再按该书需求增删。

---

## 一、顶层文件

| 文件 | 作用 | 新书是否必须 |
|------|------|:---:|
| `CLAUDE.md` | **本书专属写作规则**。定义题材定位、叙事规则、制度红线、人物红线、反 AI 腔清单、术语统一表等。Claude 进入本目录后优先读取此文件，所有写作行为以此为准。 | 是 |
| `AGENTS.md` | **本书流程与文件约定**。定义文件位置、章节产物命名、任务路由（大纲 → `chapter-outline`；正文原稿 → `chapter-draft`；清洗 → `chapter-humanize`；审章节 → `chapter-review`；更新摘要 → `chapter-summary`；整章自动化 → `chapter-pipeline`）、冲突处理优先级。不负责写法判断。 | 是 |
| `README.md` | 本文件。项目目录说明，供新书参考。 | 否 |

### CLAUDE.md 与 AGENTS.md 的分工

- **CLAUDE.md** 管"写什么、怎么写、什么不能写"——风格、红线、内容判断。
- **AGENTS.md** 管"文件放哪、流程走哪、产物叫什么"——路由、结构、命名。
- 两者冲突时，写法和内容判断以 `CLAUDE.md` 为准，流程以 `AGENTS.md` 为准。

## 二、`planning/` — 事实性稳定层

存放本书所有世界观、人物、制度、大纲、正典等**人工维护的源头设定文件**。写章节前必须先读取相关设定；设定变更在此统一维护，不散落到其他目录。

| 文件 | 作用 | 说明 |
|------|------|------|
| `concept.md` | **题材定位与核心卖点**。包括题材类型、核心钩子、核心体感、平台节奏要求、卷级结构概览。 | 新书立项时第一个写的文件。 |
| `world-bible.md` | **世界观底盘**。王朝状态、派系格局、空间气质、时代背景。 | 不含具体人物档案（人物在 `planning/characters/`）。 |
| `institutions.md` | **制度与机构设定**。各部门（如尚制局、中书、门下、王府、御前、宗正）的职权范围、层级关系、审批流程。 | 权谋类小说必备；其他题材可省略或替换为对应领域设定。 |
| `procedure-map.md` | **程序地图**。文书层级、句式锚点、当前不可回退的限制。 | 记录"当前写到哪一步后，哪些规则不能再往回改"。 |
| `master-case.md` | **主线案件与长线设定**。废储旧案的完整结构、四条贯穿长线及其阶段推进。 | 悬疑/权谋类必备；纯言情可改为"感情线推进图"。 |
| `characters/` | **结构化角色池**。入口文件为 `README.md` 与 `CAST_INDEX.md`；角色按 `main_roles / recurring_roles / anchor_roles / volume_roles` 分层收纳。 | 所有小说必备。 |
| `outline.md` | **分卷与逐章大纲**。四卷结构与每章的章节卡（功能、事件、感情推进、权斗推进、章尾钩子）。 | 所有小说必备。是写章节前的主纲。 |
| `canon.md` | **正典事实库**。已锁基础事实、阶段锚点与人工确认接入的正文事实清单。任何与 canon 冲突的写法都算 bug。 | 由人工维护。自动流程不会直接改写。 |

### `planning/characters/` 的组成

- `README.md`：角色目录说明、字段规则与加载顺序
- `CAST_INDEX.md`：全书唯一角色总索引
- `main_roles/`：绝对核心长线角色，默认优先加载
- `recurring_roles/`：长线关键配角，按章节与线程补读
- `anchor_roles/`：旧案、亲缘、身份锚点角色
- `volume_roles/volXX/`：某一卷的卷内角色池
- `templates/`：角色卡模板

### 使用规则

- `planning/` 未明确的内容标记 `[待补]`，不硬补。
- 修改设定必须在 `planning/` 源文件中改，不能只在章节正文里改。
- `canon.md` 是事实性稳定层的一部分。正文增量事实若要升级为正式正典，应人工接入，而不是由自动流程直接写入。

---

## 三、`manuscript/chapters/` — 章节工作目录

`manuscript/chapters/` 根目录存放各章定稿正文；每章另有一个独立子目录 `chXXX/`（三位数字，如 `ch001`、`ch026`），保存该章从构思到评审的全部工作产物。

### 3.1 目录结构

```text
manuscript/chapters/
├── chXXX.md                 # ★ 本章正文定稿（当前最终版本）
└── chXXX/
    ├── outlines/            # 本章大纲版本
    │   ├── brainstorm_v1.md # 脑暴笔记（可选，可多版本）
    │   ├── outline_v1.md    # 大纲 v1
    │   └── outline_vN.md    # 大纲迭代版本
    ├── proses/              # 正文迭代版本
    │   ├── version1-raw.md  # 第1轮原稿（AI 生成的初稿）
    │   ├── version1-anti.md # 第1轮去 AI 腔清洗稿
    │   ├── version1-review.md # 第1轮正文 + 章节评审报告
    │   └── versionN-*.md    # 后续轮次，命名同理
```

### 3.2 各文件说明

| 文件 | 阶段 | 说明 |
|------|------|------|
| `outlines/brainstorm_v1.md` | 构思 | 自由形式的脑暴笔记。记录核心想法、落点、待确认问题。不要求结构化，重点是把创意先记下来。**可选**——如果章节思路明确可以跳过。 |
| `outlines/outline_v1.md` | 大纲 | 结构化大纲，包含：六项地基（本章功能、主要事件、感情推进、权斗推进、人物层次、章尾钩子）+ 场景节拍（每个节拍的场景、要点、推进对应）。这是写正文的蓝图。 |
| `proses/version1-raw.md` | 初稿 | AI 按大纲生成的第一版正文。此阶段允许存在 AI 腔，不做润色判断。 |
| `proses/version1-anti.md` | 清洗 | 对 raw 稿做去 AI 腔处理后的版本。按 `CLAUDE.md` 中的反 AI 腔表逐项清洗，但不改动制度物件名称和程序功能。 |
| `proses/version1-review.md` | 评审 | 正文 + 章节评审报告。评审报告包含一致性检查、红线检查、节奏检查、人物声音检查等。**不代表已定稿**，而是"第 N 轮带评审的工作稿"。 |
| `chXXX.md` | **定稿** | 本章当前正式版本。过稿后从最新 review 稿中提取纯正文写入此文件。后续章节引用前文时，以此为准。 |

### 3.3 章节迭代流程

```
brainstorm → outline → raw → anti → review → [不合格则回 outline 或 raw 重做] → 合格后写入 chXXX.md 定稿
```

- 每次重做会递增版本号：`version2-raw.md`、`version2-anti.md`、`version2-review.md`。
- 大纲同理：`outline_v2.md`。
- 旧版本保留不删，用于回溯。

---

## 四、`summaries/` — 连续性运行层

写新章节时，不必每次回翻全文，而是读取此目录下的连续性运行层文件快速获取前情上下文。这里记录的是正文写作过程中自动增量维护的状态，不是事实性稳定层。

| 文件/目录 | 作用 | 说明 |
|-----------|------|------|
| `rolling-summary.md` | **按章节追加的滚动摘要**。每章记录：这一章发生了什么、推进了哪条线、留下了什么待追问题、正文增量事实是什么。 | 开写前可为空，随定稿逐章追加。是后续章节获取前情的主要入口。 |
| `continuity-dashboard.md` | **连续性状态面板**。不按章节流水记录，而是按“当前状态”聚合。统一维护长线、知识状态、程序 / 权限边界。 | 写新章节前读此文件可快速了解各长线、知识边界和程序边界走到了哪里。 |
| `stable-facts-dashboard.md` | **长期稳定事实暂存面板**。记录已定稿、已过冲突检验、会长期约束后续写作、但尚未人工接入 `planning/` 的事实。 | 供后续写作、评审和人工补录 `planning/` 时查用。 |
| `continuity-snapshots/` | **连续性快照存档**。每次更新 `continuity-dashboard.md` 时，旧版本存入此目录，命名为 `snapshot-after-chXXX.md`。 | 用于回退最新章或从中间删章后重建连续性。 |
| `stable-facts-snapshots/` | **长期稳定事实暂存快照**。每次更新 `stable-facts-dashboard.md` 时，同步保留一份快照。 | 用于核对哪些长期事实仍待人工接入 `planning/`。 |

### 滚动摘要的每章条目结构

每章至少包含以下字段：

```markdown
## 第X章：章节标题

**摘要**：（100-200字概括本章事件）

**程序推进**：（本章在制度/流程层面推了什么）
**权力推进**：（本章在权力格局层面推了什么）
**关系推进**：（本章在人物关系层面推了什么）
**真相层次变化**：（本章在旧案/真相层面推了什么）

**知识状态变化**：（谁在本章知道了什么 / 明确仍不知道什么）
**程序 / 名分边界变化**：（当前可动用层级、不可越过边界）
**章末状态**：（场景、悬而未决、情绪基调）
**活跃伏笔**：（本章埋下或激活的伏笔）
**正文增量事实**：（已定稿正文带来的新增事实与已成立运行结果）
```

---

## 五、`context/` — 原始材料与临时上下文

存放创作前收集的参考材料、灵感来源、早期草稿等。这些文件是**输入素材**，不是正式设定。

| 文件 | 说明 |
|------|------|
| `材料1.md`、`材料2.md` | 原始创作素材、灵感笔记、外部参考内容。 |
| `剧情整理稿.md` | 早期剧情整理，可能与正式 outline 有出入。正式写作以 `planning/outline.md` 为准。 |

### 使用规则

- 此目录的内容**不具备设定效力**。如果材料中的想法被采纳，必须写入 `planning/` 对应文件才算正式生效。
- 可以随时往此目录扔新材料，不影响正式流程。
- 不限文件格式和命名，按自己方便即可。

---

## 六、`scripts/` — 自动化脚本

存放批量执行章节任务的脚本和运行记录。

| 文件/目录 | 作用 |
|-----------|------|
| `run_chapters.sh` | 本书的批量章节处理入口。接受起止章节号参数，并可选传入 `--effort low|medium|high|xhigh` 控制整章执行的 reasoning effort；内部会调用根目录共享 runner，但强制把 Codex 的工作根固定在当前小说目录，避免不同小说混用上下文。 |
| `.runs/` | 脚本运行记录。每次运行自动生成一个带时间戳的子目录（如 `0409182734_24-50`），内含每章的 prompt、result、stdout log 和汇总 report。 |

共享脚本测试统一放在仓库根目录 [scripts/test/run_chapters_test.sh](/Users/qingbin.zhuang/Personal/NovelProject/scripts/test/run_chapters_test.sh)。

常用示例：

```bash
./scripts/run_chapters.sh 9 10
./scripts/run_chapters.sh 9 10 --effort high
```

### .runs/ 子目录结构

```text
.runs/MMDDHHMMSS_START-END/
├── chXXX.prompt.txt       # 发送给模型的提示词
├── chXXX.result.json      # 模型返回的结构化结果
├── chXXX.stdout.log       # 运行时标准输出日志
└── report.tsv             # 本批次汇总报告
```

### `report.tsv` 字段

当前列顺序如下：

```text
chapter	tokens	input	output	status	rounds	elapsed	reason	skills
```

- `chapter`：章节编号，如 `ch019`
- `tokens`：本章总 token 数
- `input`：输入 token 数；若 Codex 本次只输出旧版 token footer，则留空
- `output`：输出 token 数；若 Codex 本次只输出旧版 token footer，则留空
- `status`：章节执行结果，通常为 `completed` 或 `stopped`
- `rounds`：本章实际运行轮次
- `elapsed`：本章总耗时
- `reason`：停止原因；正常完成时一般为 `null`
- `skills`：本章最终回报的实际使用 skill 列表

---

## 七、`.codex/skills/` — 本书私有 Skill

存放仅在本书项目内生效的自动化 skill。同名 skill 优先于根目录 `NovelProject/.codex/skills/` 中的共享版本。

| Skill 目录 | 作用 | 触发方式 |
|-------------|------|---------|
| `chapter-outline/` | **章节大纲阶段**。定义本章大纲的读取清单、脑暴方式、版本冻结与用户确认门禁。 | 用户说"写第 X 章大纲 / 重做大纲"时自动路由。 |
| `chapter-draft/` | **正文原稿阶段**。定义基于批准版大纲生成 `versionX-raw.md` 的规则。 | 用户说"写第 X 章正文草稿 / 续写草稿"时自动路由。 |
| `chapter-humanize/` | **去 AI 清洗阶段**。定义 `versionX-raw.md -> versionX-anti.md` 的去 AI 味约束。 | 用户说"去 AI / 清洗这一版正文"时自动路由。 |
| `chapter-review/` | **章节评审与过稿判断**。定义评审维度（一致性、红线、节奏、人物声音等）、评分标准、过稿阈值。 | 用户说"审 / review / 打分 / 过稿判断"时自动路由。 |
| `chapter-summary/` | **摘要与连续性更新流程**。定义 `rolling-summary.md` 追加格式、`continuity-dashboard.md` 更新逻辑、快照留档规则。 | 用户说"更新摘要 / 同步进度 / 更新长线"时自动路由。 |
| `chapter-pipeline/` | **整章自动化总控**。定义 preset、阶段门禁、断点续跑与自动重试规则。 | 用户说"自动跑一章 / 跑流水线 / 用 preset 跑 chXXX"时自动路由。 |

---

## 八、`.claude/` 与 `.omc/` — 工具状态目录

| 目录 | 作用 |
|------|------|
| `.claude/` | Claude Code 的本地配置目录。可存放项目级 settings、hooks 等。 |
| `.omc/` | oh-my-claudecode 插件的状态目录。包含 `state/` 子目录，存放 agent replay 日志、mission 状态、checkpoint 等运行时数据。 |

这两个目录由工具自动管理，一般不需要手动修改。新建小说时无需复制，工具会自动生成。

---

## 九、新建小说时的最小脚手架

```text
新小说名/
├── CLAUDE.md                    # 必须：本书写作规则
├── AGENTS.md                    # 必须：流程与文件约定
├── planning/
│   ├── concept.md               # 必须：题材定位
│   ├── characters/             # 必须：角色卡目录与总索引
│   │   ├── README.md
│   │   ├── CAST_INDEX.md
│   │   ├── main_roles/
│   │   ├── recurring_roles/
│   │   ├── anchor_roles/
│   │   ├── volume_roles/volXX/
│   │   └── templates/
│   ├── outline.md               # 必须：分卷逐章大纲
│   ├── canon.md                 # 必须：正典事实库（人工维护，初始可只放基础事实）
│   ├── world-bible.md           # 推荐：世界观
│   ├── institutions.md          # 视题材：制度/职场/行业设定
│   ├── procedure-map.md         # 视题材：程序约束地图
│   └── master-case.md           # 视题材：主线案件/悬疑线
├── manuscript/chapters/         # 章节工作目录（开写后按 chXXX/ 逐章创建）
├── summaries/
│   ├── rolling-summary.md       # 开写前为空
│   ├── continuity-dashboard.md  # 开写前可先建骨架
│   └── continuity-snapshots/    # 开写后自动积累
├── context/                     # 原始材料（随时扔）
├── scripts/                     # 可选：自动化脚本
└── .codex/skills/               # 可选：本书私有 skill
```

### 创建顺序建议

1. 先写 `planning/concept.md`（定题材、定卖点）。
2. 再写 `planning/characters/README.md` + `planning/characters/CAST_INDEX.md` + 关键角色卡，以及 `planning/world-bible.md`（定人、定世界）。
3. 再写 `planning/outline.md`（定结构、定节奏）。
4. 写 `CLAUDE.md`（从 concept + characters + outline 中提炼写作规则和红线）。
5. 写 `AGENTS.md`（确认文件位置和任务路由）。
6. 初始化 `planning/canon.md`（锁住开写前的基础事实）。
7. 开始写第一章。
