# 共享上下文基线骨架

> 本文件是通用骨架，定义所有书通用的共享读取协议（读序、单次整读、按需回查规则）。
> 本书 planning 文件清单、summaries 文件清单与执行层硬数字，见本书同名文件 `_shared/context-baseline.md`。

## 一、共享 planning/ 基准输入

> 覆写：本书 planning 文件清单见各书 `.codex/skills/_shared/context-baseline.md`。

## 二、共享 summaries/ 基准输入

> 覆写：本书 summaries 文件清单见各书 `.codex/skills/_shared/context-baseline.md`。

## 三、共享读取规则

1. 先读 `planning/`，再读 `summaries/`；不得跳过 `planning/` 用 `summaries/` 反推。
2. `story/outline.md` 默认只读当前章条目、前后各 `2` 章条目与当前卷卷首概述段；只有用户明确要求跨卷回查，或当前章逻辑无法靠该范围完成定位时，才允许补读更远范围。操作上应先用 `rg -n '^## ch0*N' planning/story/outline.md` 定位当前章节标题行号，再用 `sed -n '<start>,<end>p'` 局部读取；严禁 `sed -n '1,260p' outline.md` 这种"从头读 N 行"兜底式整读。
3. `master-case/`（按分段目录规则读）、`canon.md`、`concept.md` 校正长线位置与硬边界；以原文件为硬约束，不凭摘要替代。
4. planning/systems/ 分段目录（按分段目录规则读）确认体系、流程、边界；以原文件为硬约束，不凭摘要替代。
5. 读 `planning/characters/` 必须先看 `README.md`，通过 `CAST_INDEX.md` 做角色筛选；不得全量读取角色卡。
6. `rolling-summary.md` 默认只读 `读取约定`、`前情压缩`、`近章详细`；禁止默认整读 `归档详细`，命中旧伏笔核验时只能按 `chapter_id` 定点回查。
7. `continuity-dashboard.md` 默认只读热区；命中旧贯穿线、旧知识状态、旧能力边界时，才允许定点读取冷区。
8. `stable-facts-dashboard.md` 可整读，但只补长期稳定约束；不覆盖 `planning/`。
9. 同一章节内，只要某个共享文件已经按允许范围读取完成，后续 stage 只允许按命中条件做定点补读；不得扩大读取范围重读，也不得把局部回查升级成新的整文件重扫。
10. 若必须回查，只能先定位章节标题、角色名、条目名或字段名，再做定点局部读取。
11. `summary` 阶段只做增量写入，不因写回结果触发共享基线重读。
12. 同章连续轮次默认沿用已读共享上下文；只有换章时，才重新整读共享基线。
13. 当 `summary` 作为独立 invocation 在批准版 `review` 之后单独启动时，默认主输入只有批准版 `versionX-review.md` 与现有 `summaries/*`；除非批准版缺少必要字段、或 `summaries/*` 与 `planning/` 出现明确冲突信号，否则不得再次整读本文件列出的共享 `planning/` 基准输入。
14. `chapter-summary` 自己负责维护的现有 `summaries/rolling-summary.md`、`summaries/continuity-dashboard.md`、`summaries/stable-facts-dashboard.md`、`summaries/chapters_info.tsv`，按该 skill 的专属输入规则各读取一次即可；这不算"重新整读共享基线"。
15. 不得主动读取未来章节的 outline、raw、anti、review、正文定稿或摘要条目；不得沿用其他章节的临时记忆、评审意见或草稿措辞。
16. planning 下标记为"分段目录"的子目录（如 `master-case/`、`systems/institutions/`、`systems/power-system/`），默认只读当前章在 `planning/core/chapter-segment-map.md` 中登记的文件；各目录的 `README.md` 为必读基线。
17. `chapter-segment-map.md` 中未登记当前 `ch_id` 时，退化为全量读对应分段目录下全部文件（兜底），但必须在人读版结论或产物的 warn 字段输出：`chXXX 未登记在 chapter-segment-map，本次全量回退读 planning/<分段目录>`；该警告不影响 decision，但用户看到后应回填 map 条目。
18. `context/` 目录（原始材料、临时脑暴稿、未并回正式 planning 的工作稿）在写作流水线（`chapter-outline` / `chapter-draft` / `chapter-humanize` / `chapter-review` / `chapter-summary`）中**默认不读取**；该目录只供人工整理和 `/new-novel` Step 2 的原文分析阶段使用。长期稳定设定应走人工流程并入 `planning/`，再由各 stage 读取。`context/` 内容不得作为事实来源、不得直接覆盖 `planning/`，也不得作为 summaries 连续性判断依据。

## 六、执行层硬约束

> 覆写：本书可量化硬数字（字数区间、场景节拍、推进线要求、钩子类型）见各书 `.codex/skills/_shared/context-baseline.md`。

## 八、共享 Guardrails

- 共享禁止项、长度纪律、canonical 写入纪律与读取纪律统一见 `_shared/guardrails.md`
- 各阶段如无专属覆写，直接适用该文件
