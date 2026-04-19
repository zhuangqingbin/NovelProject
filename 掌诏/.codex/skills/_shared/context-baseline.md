# 共享上下文基线

> 本文件定义《掌诏》五个核心阶段 skill 的共享基准输入：
> `chapter-outline`、`chapter-draft`、`chapter-humanize`、`chapter-review`、`chapter-summary`
> 五者都必须先读这里列出的文件，再补各自专属输入。

## 一、共享 `planning/` 基准输入

- `planning/outline.md`
- `planning/master-case.md`
- `planning/canon.md`
- `planning/concept.md`
- `planning/institutions.md`
- `planning/procedure-map.md`
- `planning/characters/README.md`
- `planning/characters/CAST_INDEX.md`

## 二、共享 `summaries/` 基准输入

- `summaries/rolling-summary.md`（如存在）
- `summaries/continuity-dashboard.md`（如存在）
- `summaries/stable-facts-dashboard.md`（如存在）

## 三、共享读取方式

1. 先读取共享 `planning/` 基准输入，再读取共享 `summaries/` 基准输入；不得跳过 `planning/` 直接用 `summaries/` 反推稳定事实。
2. 用 `outline.md` 锚定当前章节的预定功能、主要事件、关系推进与章尾钩子；再用 `master-case.md`、`canon.md`、`concept.md` 校正本章所处的长线位置、阶段限制与硬边界。
3. 用 `institutions.md`、`procedure-map.md` 确认本章涉及的机构权限、文书流程、句式锚点、程序卡口与当前不可回退限制；遇到程序与权限问题，以这些文件为硬约束，不凭摘要替代。
4. 读取 `planning/characters/` 时，必须先看 `planning/characters/README.md`，按其中定义的目录分层、加载顺序和补读规则执行；不得跳过 `README.md` 自行猜测角色目录含义。
5. 角色筛选必须通过 `planning/characters/CAST_INDEX.md` 进入，不全量读取整个 `planning/characters/`。筛选时至少参考当前章节、卷次、`role_tier`、`load_priority`、`first_appearance`、`volume_scope`。
6. 角色卡默认按 `README.md` 约定顺序加载：先 `main_roles/`；再补读当前章节已到或越过 `first_appearance` 的 `recurring_roles/`；涉及旧案、亲缘、身份链时补读相关 `anchor_roles/`；当前章节属于对应卷次时补读匹配的 `volume_roles/volXX/`。未到 `first_appearance` 的角色卡默认不读，除非本章明确需要提前铺垫。
7. `rolling-summary.md` 默认先回看最近相关章节；涉及旧伏笔、旧案回钩、旧关系延续时，再按章节号回查更早条目。
8. `continuity-dashboard.md` 只用来读取当前状态，不用它反推旧正文，也不把它当作替代 `planning/` 的稳定层。
9. `stable-facts-dashboard.md` 只补充那些尚未人工接入 `planning/`、但已经对后续章节形成长期约束的事实；它不覆盖 `planning/`，也不单独构成硬设定来源。
10. 同一章节内，`planning/` 与 `summaries/` 共享文件视为稳定输入。
11. 同一章节内，只要某个共享 `planning/` 或 `summaries/` 文件已经作为“整文件输入”读过一次，后续任何 stage 都不得再次整文件重读。
12. 若必须回查，只能先定位相关章节标题、角色名、条目名或字段，再做定点局部读取。
13. `summary` 阶段只做增量写入，不因写回结果触发共享基线重读。
14. 同章连续轮次默认沿用已读共享上下文；只有换章时，才重新整读共享基线。
15. 当 `summary` 作为独立 invocation 在批准版 `review` 之后续跑时，默认视为共享基线已由前序阶段校验过；除非批准版 `versionX-review.md` 的稳定 JSON 缺字段、或现有 `summaries/` 与 `planning/` 出现明确冲突信号，否则不得再次整读本文件列出的共享 `planning/` 基准输入。
16. `chapter-summary` 自己负责维护的现有 `summaries/rolling-summary.md`、`summaries/continuity-dashboard.md`、`summaries/stable-facts-dashboard.md`、`summaries/chapters_info.tsv`，按该 skill 的专属输入规则各读取一次即可；这不算“重新整读共享基线”。
17. 对 `summary` 阶段，`planning/outline.md` 只允许按当前 `chapter_id` 做定点回查，用于字段缺失时的本章片段回退；不得整文件重读。

## 四、边界

- 本文件只定义五个核心阶段 skill 共享的基准输入，不替代各 skill 自己的专属输入清单。
- 角色卡正文、上一章尾段、评审稿、章节正文、`chapters_info.tsv`、快照文件等，仍由对应 skill 自行补读。
- 历史章节的 `versionX-review.md`、旧评审附录、`previous_review_delta` 不属于共享基线，也不是默认输入；除非用户明确要求比较历史评审，否则不得读取其他章节的评审稿。
- 若共享基准输入与某一 skill 的临时判断冲突，以文件原文为准，不凭摘要反推或覆盖 `planning/`。
