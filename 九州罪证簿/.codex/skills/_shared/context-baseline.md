# 共享上下文基线

> **加载顺序**：先读 `NovelTemplate/.codex/skills/_shared/context-baseline-skeleton.md` 获取通用读取协议，再读本文件获取《九州罪证簿》专属 planning 文件清单、summaries 文件清单与执行层硬数字。本文件规则覆盖骨架同名规则。

> **本文件仅供 `chapter-outline` 使用。** 自本次改动起，`chapter-draft` / `chapter-review` / `chapter-summary` 不再直接读本文件——它们只读由 outline 阶段产出的 `outlines/outline_vN-context.md`（snapshot）。`chapter-humanize` 既不读本文件也不读 snapshot，仅读 `versionX-raw.md` 完成语言层清洗（CLAUDE.md 随会话自然载入）。本文件现在的职责是：定义 outline 阶段读取 planning/summaries 的协议，并规范 snapshot 的产出形态。
>
> 旧章兼容：ch001-ch005 的下游 3 阶段（draft / review / summary）若检测到 snapshot 不存在，可回退到"按本文件 §一~§三 全套读取"的旧路径；ch006+ 必须有 snapshot，下游不允许 fallback。humanize 任何章都不走本文件。

## 一、共享 `planning/` 基准输入

- `planning/story/outline.md`（瘦索引：全书通用规则 + 七卷索引表，约 100 行，整读一次即可）
- `planning/story/outline_volumes/vol<当前卷>/overview.md`（当前卷卷级概述，整读）
- `planning/story/outline_volumes/vol<当前卷>/chapters.md`（当前卷逐章大纲；默认只读当前章条目、前后各 `2` 章条目；仅 `vol1/chapters.md` 当前已建，其余卷开写时再建）
- `planning/story/master-case/` 目录（必读 `README.md`；其他文件按 `chapter-segment-map.md` 当章条目读取；未登记时全量回退读目录下所有文件并 warn）
- `planning/core/canon.md`
- `planning/core/concept.md`
- `planning/systems/institutions/` 目录（必读 `README.md`；其他文件按 `chapter-segment-map.md` 当章条目读取；未登记时全量回退并 warn）
- `planning/systems/power-system/` 目录（必读 `README.md`；其他文件按 `chapter-segment-map.md` 当章条目读取；未登记时全量回退并 warn）
- `planning/core/chapter-segment-map.md`（作为 planning 读取配置，每章先读对应行以决定上述三个目录读什么；不存在对应行时触发全量回退）
- `planning/characters/README.md`
- `planning/characters/CAST_INDEX.md`

## 二、共享 `summaries/` 基准输入

- `summaries/rolling-summary.md`（如存在）
- `summaries/continuity-dashboard.md`（如存在）
- `summaries/stable-facts-dashboard.md`（如存在）

## 三、共享读取规则

1. 先读 `planning/`，再读 `summaries/`；不得跳过 `planning/` 用 `summaries/` 反推。
2. `story/outline.md` 为瘦索引，默认整读一次（约 100 行），不再对其做"局部章条目截读"。当前卷卷级概述从 `outline_volumes/vol<当前卷>/overview.md` 整读；当前章逐章条目从 `outline_volumes/vol<当前卷>/chapters.md` 按"当前章 + 前后各 `2` 章"局部读取，操作上先用 `rg -n '^## ch0*N' planning/story/outline_volumes/vol<N>/chapters.md` 定位章节标题行号，再用 `sed -n '<start>,<end>p'` 局部读取；严禁 `sed -n '1,260p' chapters.md` 这种"从头读 N 行"兜底式整读。跨卷回查只在用户明确要求，或当前章逻辑无法靠本卷 `overview.md` + 邻近章条目完成定位时，才允许补读其他卷的 `overview.md`；仍不得整读其他卷 `chapters.md`。若目标卷的 `chapters.md` 尚未建立（仅 `overview.md` 列逐章展开为 `[待补]`），只读该卷 `overview.md` 即可，不要自行创建 `chapters.md`。
3. `master-case/`（按分段目录规则读）、`canon.md`、`concept.md` 校正长线位置与硬边界；以原文件为硬约束，不凭摘要替代。
4. `institutions/`、`power-system/`（按分段目录规则读）确认制度、卷宗流程、修行边界；以原文件为硬约束，不凭摘要替代。
5. 读 `planning/characters/` 必须先看 `README.md`，通过 `CAST_INDEX.md` 做角色筛选；不得全量读取角色卡。
6. `rolling-summary.md` 默认只读 `读取约定`、`前情压缩`、`近章详细`；禁止默认整读 `归档详细`，命中旧伏笔核验时只能按 `chapter_id` 定点回查。
7. `continuity-dashboard.md` 默认只读热区；命中旧贯穿线、旧知识状态、旧能力边界时，才允许定点读取冷区。
8. `stable-facts-dashboard.md` 可整读，但只补长期稳定约束；不覆盖 `planning/`。
9. 同一章节内，只要某个共享文件已经按允许范围读取完成，后续 stage 只允许按命中条件做定点补读；不得扩大读取范围重读，也不得把局部回查升级成新的整文件重扫。
10. 若必须回查，只能先定位章节标题、角色名、条目名或字段名，再做定点局部读取。
11. `summary` 阶段只做增量写入，不因写回结果触发共享基线重读。
12. 同章连续轮次默认沿用已读共享上下文；只有换章时，才重新整读共享基线。
13. 当 `summary` 作为独立 invocation 在批准版 `review` 之后单独启动时，默认主输入只有批准版 `versionX-review.md` 与现有 `summaries/*`；除非批准版缺少必要字段、或 `summaries/*` 与 `planning/` 出现明确冲突信号，否则不得再次整读本文件列出的共享 `planning/` 基准输入。
14. `chapter-summary` 自己负责维护的现有 `summaries/rolling-summary.md`、`summaries/continuity-dashboard.md`、`summaries/stable-facts-dashboard.md`、`summaries/chapters_info.tsv`，按该 skill 的专属输入规则各读取一次即可；这不算“重新整读共享基线”。
15. 不得主动读取未来章节的 outline、raw、anti、review、正文定稿或摘要条目；不得沿用其他章节的临时记忆、评审意见或草稿措辞。
16. `master-case/`、`institutions/`、`power-system/` 为**分段目录**，默认只读当前章在 `planning/core/chapter-segment-map.md` 中登记的文件；各目录的 `README.md` 为必读基线。
17. `chapter-segment-map.md` 中未登记当前 `ch_id` 时，退化为全量读对应目录下全部文件（兜底），但必须在人读版结论或产物的 warn 字段输出：`chXXX 未登记在 chapter-segment-map，本次全量回退读 planning/{master-case,institutions,power-system}`；该警告不影响 decision，但用户看到后应回填 map 条目。

## 四、Snapshot 产出规范（仅 `chapter-outline` 执行）

本节定义 chapter-outline 阶段在完成 §一~§三 规定的读取 + 章节大纲写作后，如何同步落盘一份 per-chapter context snapshot，供下游 3 阶段（draft / review / summary）消费。

### 4.1 文件位置与命名

- 路径：`manuscript/chapters/chXXX/outlines/outline_vN-context.md`
- 与 `outline_vN.md` 1:1 绑定；outline 换版（v1 → v2）时 context 跟着换版
- planning/summaries 编辑后不自动失效；需用户手动重跑 outline 才会更新 snapshot
- **snapshot 一经落盘即被下游 stage（draft / review / summary）视为 ground truth**，ch006+ 强制消费该 snapshot 且不允许回源原 planning 文件；planning 漂移导致的事实偏差由用户在 outline 重跑时校正，snapshot 本身不保证与 planning 当前状态同步

### 4.2 文件结构

固定为两段：头部元数据（**每行必须是 `<key>: <value>` 格式，可 grep 锁定；不要求严格 YAML 合法但要求字段名文字级稳定**） + 正文序列化。

头部字段（全部必填）：

```
# chXXX context snapshot

generated_by: chapter-outline
generated_at: <ISO 8601 timestamp>
outline_version: vN
chapter_id: chXXX
volume: <卷号数字>

source_manifest:
  - <path> (<range 说明>)
  - ...

warnings:
  - <string>  # 可能为空数组
```

`source_manifest` 要求：每个条目写明"读了哪个文件的哪个范围"。range 说明用以下约定：

- `(full)`：整读
- `(ch<start>-ch<end>)`：按章节范围
- `(section: <heading>)`：按 heading 定位的段落
- `(per segment-map)`：按 `chapter-segment-map.md` 登记选中的文件

`warnings` 要求：记录 outline 读取过程中的所有异常，例如：

- `ch<X> 未登记在 chapter-segment-map，本次全量回退读 planning/{master-case,institutions,power-system}`
- `character card <name> not found`

### 4.3 正文序列化规则

头部之后以 `---` 分隔，正文部分每个读取的文件一段，形如：

```
## <文件路径> (<range 说明>)
<忠实抄录文件内容，不做概括、不做改写、不做 LLM 二次总结>
```

段落顺序与 `source_manifest` 一致，便于 grep 定位。

**硬约束**：
1. 抄录内容必须与原文件完全一致，不做任何润色、缩写、重排
2. 只包含 outline 实际读到的部分；未读到的部分不补齐
3. 不加 LLM 的解读或注释
4. 不加 "以下是..." / "关键点：" 之类引导句
5. 段落 heading（`## <文件路径> (<range 说明>)`）必须与 `source_manifest` 条目文本逐字一致（包括路径、range 括号内容、空格），这样下游 stage 可以 `grep` 同一字符串同时锚定 manifest 声明和正文位置

### 4.4 产出时机

outline 完成 `outline_vN.md` 落盘后立即产出 `outline_vN-context.md`，作为同一次 invocation 内的第二份 canonical 输出。两份文件必须同版本同批产出；禁止只产出 outline 不产出 snapshot，也禁止单独更新 snapshot 而不动 outline。

### 4.5 失败处理

- outline 读 planning 时触发错误 → outline 阶段失败；两份文件都不落盘
- **两份文件必须先在内存中一起整理完整再同批落盘；其中任一产出（outline_vN.md 或 outline_vN-context.md）在内存阶段或落盘阶段失败，则两份都不写**（符合 guardrails "canonical 写出即冻结、不可销毁" 纪律：不存在"只落了一半、需要回滚"的状态）
- snapshot 生成后发现 planning 被改 → 不做检测；下游 stage 信任已落盘的 snapshot 为 ground truth，planning 漂移导致的不一致由用户负责判断是否手动重跑 outline，outline/snapshot 系统本身不做失效保护

## 六、执行层硬约束

> 本节只保留可量化的执行硬数字；题材定位、叙事、修行战力、人物情感、结构长线、风格红线见 `CLAUDE.md` §一~§七。

- 字数区间：3000-5000（review 统一按 `metadata.body_word_count` 裁决）
- 场景节拍：3-5 个
- 每章至少推进下列三条中的一条以上：①证据线 ②卷宗状态线（待核/已定/附妖/可焚/留底/移总库等）③人物关系或立场线
- 活跃配角修行场面须体现"成长/代价/认知变化"之一，避免连续多章静态展示
- 章尾钩子至少一种：新证物 / 名字异常 / 副卷 / 批印 / 旧契回响 / 程序门槛变化

## 八、共享 Guardrails

- 共享禁止项、长度纪律、canonical 写入纪律与读取纪律统一见 `_shared/guardrails.md`
- 各阶段如无专属覆写，直接适用该文件
