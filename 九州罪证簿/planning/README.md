# planning 导航说明

`planning/` 是《九州罪证簿》的事实性稳定层。

这里只放：
- 已锁的世界规则
- 已锁的故事骨架
- 已锁的角色静态设定
- 写作前需要反复回看的长期锚点

这里不放：
- 正文章节草稿
- 章节轮次修改痕迹
- 动态推进状态
- 滚动摘要与连续性运行信息

动态信息统一进入 `summaries/` 连续性运行层。

---

## 一、文件分工

### 1. `core/concept.md`
负责：
- 题材定位
- 核心卖点
- 平台节奏
- 读者预期
- 非目标

不负责：
- 具体制度流程
- 具体修行细节
- 卷级案件推进

### 2. `core/canon.md`
负责：
- 已锁硬事实
- 术语统一
- 后续正文不得正面冲突的基础条目

不负责：
- 长篇解释
- 推导过程
- 大段剧情说明

### 3. `systems/institutions/`
负责：
- 三司与焚卷台
- 州册 / 总簿 / 总册库 / 城隍夜库
- 案卷流程
- 权限链与程序链

不负责：
- 修行升级细节
- 卷级剧情安排

### 4. `systems/power-system/`
负责：
- 六层现实与六大境界
- 五条修路
- 破境条件
- 能力边界与克制关系

不负责：
- 具体案件大纲
- 制度主流程

### 5. `systems/world-bible.md`
负责：
- 九州州域
- 州脉、州印、资源结构
- 各州案型与势力分布

不负责：
- 具体章节推进
- 具体角色动态状态

### 6. `story/master-case/`
负责：
- 总母案
- 四条贯穿线
- 卷间因果
- 全书为什么是同一宗案

不负责：
- 单章细纲
- 角色细档

### 7. `story/outline.md` + `story/outline_volumes/`
负责：
- `outline.md`：全书通用规则 + 七卷索引（瘦索引，约 100 行，整读一次）
- `outline_volumes/vol<N>/overview.md`：该卷卷级概述（案件/真凶/分肉方/五层翻面/四条贯穿线推进/修行承接/展示主轴）
- `outline_volumes/vol<N>/chapters.md`：该卷逐章大纲（仅 `vol1` 已展开；其他卷开写时在各自目录建立）
- 每卷推进目标

不负责：
- 重复解释制度和修行原理
- 替代 `story/master-case/` 做总案说明
- `outline.md` 不再直接承载章级细节，章级内容统一在 `outline_volumes/vol<N>/chapters.md`

### 8. `characters/`
负责：
- 角色总索引
- 角色静态设定
- 角色分层与首次出场信息

不负责：
- 当前章节后的动态变化
- 连载中的知识状态和伤势追踪

---

## 二、推荐查阅顺序

### 写新章节前
1. `core/concept.md`
2. `story/master-case/`
3. `story/outline.md`（整读瘦索引）→ `story/outline_volumes/vol<当前卷>/overview.md`（整读）→ `story/outline_volumes/vol<当前卷>/chapters.md` 当前章 + 前后各 `2` 章条目（局部读）
4. `core/canon.md`
5. 按需补读 `systems/institutions/` / `systems/power-system/` / `systems/world-bible.md`
6. 从 `characters/CAST_INDEX.md` 进入对应角色卡

### 查制度冲突时
1. `core/canon.md`
2. `systems/institutions/`
3. `story/master-case/`

### 查修行冲突时
1. `core/canon.md`
2. `systems/power-system/`

### 查卷间长线时
1. `story/master-case/`
2. `story/outline.md`（七卷索引表定位）+ `story/outline_volumes/vol<N>/overview.md`（按需逐卷查）
3. `summaries/continuity-dashboard.md`

---

## 三、主文件原则

当前目录分为四组：

- `core/`：项目总定位与硬事实库
- `systems/`：世界如何运转
- `story/`：总母案与卷章推进
- `characters/`：角色静态设定

下列主题只认一个主文件：

- 制度流程：`systems/institutions/`
- 修行体系：`systems/power-system/`
- 总母案与四条贯穿线：`story/master-case/`
- 卷级 / 章级推进：`story/outline.md` + `story/outline_volumes/`
- 已锁硬事实：`core/canon.md`
- 角色静态设定：`characters/`

其他文件若涉及同类内容，应简写并指向主文件，不重复展开。

---

## 四、维护原则

- 同一事实不要在多个文件重复长篇解释。
- 新增设定前，先判断应归入哪个主文件。
- 未锁内容标记为 `[待补]`，不要硬写进 `core/canon.md`。
- 正文运行后的动态状态，统一进入 `summaries/`，不回写 `planning/`。
