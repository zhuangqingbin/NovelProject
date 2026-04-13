# 共享上下文基线

> 本文件定义《九州罪证簿》三个核心 skill 的共享基准输入：
> `chapter-writer`、`chapter-review`、`summary-updater`
> 三者都必须先读这里列出的文件，再补各自专属输入。

## 一、共享 `planning/` 基准输入

- `planning/story/outline.md`
- `planning/story/master-case.md`
- `planning/core/canon.md`
- `planning/core/concept.md`
- `planning/systems/institutions.md`
- `planning/systems/power-system.md`
- `planning/characters/README.md`
- `planning/characters/CAST_INDEX.md`

## 二、共享 `summaries/` 基准输入

- `summaries/rolling-summary.md`（如存在）
- `summaries/continuity-dashboard.md`（如存在）
- `summaries/stable-facts-dashboard.md`（如存在）

## 三、共享读取方式

1. 先读取共享 `planning/` 基准输入，再读取共享 `summaries/` 基准输入；不得跳过 `planning/` 直接用 `summaries/` 反推稳定事实。
2. 用 `story/outline.md` 锚定当前章节的预定功能、证据推进、卷宗状态变化与章尾钩子；再用 `story/master-case.md`、`core/canon.md`、`core/concept.md` 校正本章所处的长线位置、卷级阶段与硬边界。
3. 用 `systems/institutions.md`、`systems/power-system.md` 确认本章涉及的制度规则、卷宗流程、修行边界、能力上限与不可越过的程序卡口；遇到制度或修行问题，以这些文件为硬约束，不凭摘要替代。
4. 读取 `planning/characters/` 时，必须先看 `planning/characters/README.md`，按其中定义的目录分层、加载顺序和补读规则执行；不得跳过 `README.md` 自行猜测角色目录含义。
5. 角色筛选必须通过 `planning/characters/CAST_INDEX.md` 进入，不全量读取整个 `planning/characters/`。筛选时至少参考当前章节、卷次、`role_tier`、`load_priority`、`first_appearance`、`volume_scope`。
6. 角色卡默认按 `README.md` 约定顺序加载：先 `main_roles/`；再补读当前章节已到或越过 `first_appearance` 的 `recurring_roles/`；涉及旧案、亲缘、身份链时补读相关 `anchor_roles/`；当前章节属于对应卷次时补读匹配的 `volume_roles/volXX/`。未到 `first_appearance` 的角色卡默认不读，除非本章明确需要提前铺垫。
7. `rolling-summary.md` 默认先回看最近相关章节；涉及旧伏笔、旧案回钩、旧关系延续时，再按章节号回查更早条目。
8. `continuity-dashboard.md` 只用来读取当前状态，不用它反推旧正文，也不把它当作替代 `planning/` 的稳定层。
9. `stable-facts-dashboard.md` 只补充那些尚未人工接入 `planning/`、但已经对后续章节形成长期约束的事实；它不覆盖 `planning/`，也不单独构成硬设定来源。
10. 同一章节任务的连续轮次中，若本文件及其指向的共享 `planning/`、`summaries/` 文件均未变化，可复用已读取内容，不必逐文件重读。
11. 从大纲阶段进入正文阶段、从正文阶段进入评审阶段、或同章反复修改重跑时，先检查共享基线文件是否发生变化；未变化则允许沿用已读上下文。
12. 只要共享基线文件有更新、章节切换、任务切换、会话压缩、或无法确认当前上下文仍完整可靠，就必须重新读取本文件和受影响的共享文件。

## 四、边界

- 本文件只定义三类 skill 共享的基准输入，不替代各 skill 自己的专属输入清单。
- 角色卡正文、上一章尾段、评审稿、章节正文、`chapters_info.tsv`、快照文件等，仍由对应 skill 自行补读。
- 若共享基准输入与某一 skill 的临时判断冲突，以文件原文为准，不凭摘要反推或覆盖 `planning/`。
