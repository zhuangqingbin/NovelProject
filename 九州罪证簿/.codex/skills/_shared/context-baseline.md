# 共享上下文基线

> 本文件定义《九州罪证簿》五个核心阶段 skill（`chapter-outline`、`chapter-draft`、`chapter-humanize`、`chapter-review`、`chapter-summary`）的共享基准。五者都必须先读本文件，再补各自专属输入。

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

## 三、共享读取规则

1. 先读 `planning/`，再读 `summaries/`；不得跳过 `planning/` 用 `summaries/` 反推。
2. `story/outline.md` 默认只读当前章条目、前后各 `2` 章条目与当前卷卷首概述段；只有用户明确要求跨卷回查，或当前章逻辑无法靠该范围完成定位时，才允许补读更远范围。
3. `master-case.md`、`canon.md`、`concept.md` 校正长线位置与硬边界；以原文件为硬约束，不凭摘要替代。
4. `institutions.md`、`power-system.md` 确认制度、卷宗流程、修行边界；以原文件为硬约束，不凭摘要替代。
5. 读 `planning/characters/` 必须先看 `README.md`，通过 `CAST_INDEX.md` 做角色筛选；不得全量读取角色卡。
6. `rolling-summary.md` 默认只读 `读取约定`、`前情压缩`、`近章详细`；禁止默认整读 `归档详细`，命中旧伏笔核验时只能按 `chapter_id` 定点回查。
7. `continuity-dashboard.md` 默认只读热区；命中旧贯穿线、旧知识状态、旧能力边界时，才允许定点读取冷区。
8. `stable-facts-dashboard.md` 可整读，但只补长期稳定约束；不覆盖 `planning/`。
9. 同一章节内，只要某个共享文件已经按允许范围读取完成，后续 stage 不得扩大读取范围重读。
10. 若必须回查，只能先定位章节标题、角色名、条目名或字段名，再做定点局部读取。
11. `summary` 阶段只做增量写入，不因写回结果触发共享基线重读。
12. 同章连续轮次默认沿用已读共享上下文；只有换章时，才重新整读共享基线。

## 四、共享专属输入模式

适用于 `chapter-outline`、`chapter-draft`、`chapter-review`：

- 角色卡正文：按上述角色读取规则补读本章实际需要的角色卡
- 上一章定稿末尾 500-800 字（如存在）：仅读尾段，不读全文，不用 `rg`/`sed`/`cat` 扫描
- 默认不读其他章节的 `versionX-review.md`；跨章衔接只认上一章尾段与共享 `summaries/`

## 五、共享写前清单

适用于 `chapter-outline`、`chapter-draft`：

1. 完整读取本文件，执行全部共享读取规则
2. 按角色读取规则补读本章角色卡
3. 如存在上一章，读取末尾 500-800 字

同章复用：同一章节内默认沿用已读共享上下文；只有换章时，才重新执行本节清单。

## 六、章节硬规则

- 视角：第三人称有限视角，优先跟随宁无咎
- 字数：3000-5000 字
- 结构：3-5 个场景节拍
- 每章至少推进：①一条证据线 ②一条卷宗状态线（待核/已定/附妖/可焚/留底/移总库等） ③一条人物关系或立场线
- 活跃配角修行场面须检查"成长/代价/认知变化"，避免连续多章静态展示
- 章尾钩子（至少一种）：新证物 / 名字异常 / 副卷 / 批印 / 旧契回响 / 程序门槛变化

## 七、风格红线

- 写"案感"，不写流水账说明文
- 写"人被写死"的寒意，不念设定
- 写"卷宗决定生死"的制度压迫感
- 修仙升级必须落在证、名、判、脉、州、天的具体回流上
- 紧张场面用短句；听证、核卷、谈判用清晰而有压迫的长句

## 八、共享 Guardrails

- 共享禁止项、长度纪律、canonical 写入纪律与读取纪律统一见 `_shared/guardrails.md`
- 各阶段如无专属覆写，直接适用该文件

## 九、Canonical 文件写入通则

适用于所有阶段的 canonical 文件（`outline_vN.md`、`versionX-raw.md`、`versionX-anti.md`、`versionX-review.md`、`summaries/` 各文件）：

- 共享长度与写入纪律统一见 `_shared/guardrails.md`
- 各阶段如无专属覆写，直接适用该文件
- 需要第二次结构性改动时，进入下一版或下一阶段

## 十、边界

- 本文件只定义共享基准，不替代各 skill 专属规则。
- 角色卡正文、评审稿、章节正文、`chapters_info.tsv`、快照文件等仍由对应 skill 补读。
- 共享基准与 skill 临时判断冲突时，以文件原文为准。
