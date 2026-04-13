# 角色卡目录说明

## 目的

本目录用于替代单一长文档的人物管理方式，支持：

- 按角色单独维护
- 按章节、卷次与活跃区间选择性加载
- 区分核心长线角色、旧案锚点与卷内功能角色
- 在不污染稳定设定层的前提下持续扩充卷内角色池

## 废弃说明

- 旧单文件 `planning/characters.md` 已废弃。
- 后续所有写作、评审、摘要更新、脚本说明与人工查阅，一律只引用本目录与 `CAST_INDEX.md`。
- `scripts/.runs/`、历史 prompt、旧评审记录中若出现 `planning/characters.md`，只视为迁移前产物，不作为当前依据。

## 目录分层

- `CAST_INDEX.md`
  - 全书唯一主索引
  - 按重要程度与首次出场排序，统一记录所有角色
- `main_roles/`
  - 绝对核心长线角色
  - 默认任何章节都优先加载
- `recurring_roles/`
  - 长线关键配角
  - 当 `first_appearance <= 当前章节` 或当前线程相关时加载
- `anchor_roles/`
  - 旧案、亲缘、身份锚点人物
  - 主要在相关主线被触发时加载
- `volume_roles/volXX/`
  - 某一卷的卷内角色池
  - 主要服务程序卡口、势力互咬、活人代价与局势翻面
  - 当前已建立 `vol01/` 至 `vol04/`

## 卡片字段

每张角色卡头部使用统一字段：

- `name`：角色名
- `description`：一句抓手 + 首次正式出场章节
- `role_tier`：`main` / `recurring` / `anchor` / `volume_support`
- `card_status`：`locked` / `draft`
- `first_mention`：首次被提及章节或卷次
- `first_appearance`：首次正式出场章节或卷次
- `active_range`：主要活跃区间
- `volume_scope`：`longline` 或具体卷次，如 `vol01`
- `factions`：所属势力或身份圈层
- `threads`：关联主线
- `load_priority`：`highest` / `high` / `medium` / `low`

## 加载规则

1. 写任一章节前，先读本文件。
2. 再看 [CAST_INDEX.md](/Users/qingbin.zhuang/Personal/NovelProject/掌诏/planning/characters/CAST_INDEX.md)，按 `load_priority`、`role_tier`、`first_appearance` 和 `volume_scope` 过滤。
3. 默认先加载 `main_roles/`。
4. 若当前章节涉及旧案、亲缘、身份链，再加载 `anchor_roles/` 中相关角色。
5. 若当前章节已经到达相关人物的正式出场章节，再补加载 `recurring_roles/`。
6. 若当前章节属于某一卷，再按需补加载对应的 `volume_roles/volXX/`。
7. 只在当前章节已经到达或越过 `first_appearance` 时，才默认加载该角色卡；明确要做提前铺垫时除外。
8. 卷内角色若跨卷持续生效，再升入 `recurring_roles/`，不反复复制。

## 维护边界

- `planning/characters/` 只维护静态角色设定：角色分层、首次出场、卷次范围、功能定位、关系锚。
- 章节推进后的动态信息，如当前活跃状态、已知信息、伤势、翻面进度、阵营关系，不回写这里。
- 这类动态内容统一进入 `summaries/rolling-summary.md` 与 `summaries/continuity-dashboard.md`。

## 当前状态

- 旧版单文件长档已删除
- 新增与重构优先进入本目录
- 后续若某张卡需要补厚，直接在对应角色卡扩写
- 当前阶段只结构化维护：
  - 全书主要人物
  - 长线关键配角
  - 旧案与身份锚点
  - 四卷卷内人物
