# 《九州罪证簿》章节流水线 skill 文件精简与重构

- **日期**：2026-04-16
- **范围**：`九州罪证簿/.codex/skills/` 下 `_shared/` + `chapter-outline/` + `chapter-draft/` + `chapter-humanize/` + `chapter-review/` + `chapter-summary/`
- **目标**：在不丢失任何规范的前提下，去除伪共享、跨文件重复、历史方案遗留措辞；统一各 stage SKILL.md 的叙述结构，使其可读性、可维护性贴齐

## 总体方向

1. `_shared/` 只留真正跨 stage 共享的文件；伪共享搬家或删除
2. 下游 stage（draft / review / summary）不再回源 planning/summaries；snapshot 为唯一事实源
3. 删除 ch001-ch005 兼容探测（fallback），snapshot 缺失一律报错要求重跑 outline
4. 各 stage SKILL.md 统一为「输入（含不读块）→ 输出规则（编号步骤）→ 附加小节」结构；删独立的「Skill 加载顺序」「写作 skill 路径约定」「写之前必须先读」「同章复用规则」「Canonical 写入纪律」等标题段，内容并入输入或输出规则

## Topic 1：`_shared/` 重构（方案 B + B2）

**改动**

- `_shared/context-baseline.md` 搬家 + 改名为 `chapter-outline/read-protocol.md`（skill 私有旁文件，不放进 SKILL.md 本体）
- `context-baseline.md` §六 执行层硬数字（字数 3000-5000、场景节拍 3-5、三条推进、钩子类型）搬进 `_shared/guardrails.md`
- 删除 `_shared/review-dimensions.md`；chapter-review/SKILL.md 的 9 维评分表作为单一权威
- 下游 draft/review/summary 里所有「见 `_shared/context-baseline.md` §X」指路改为指向 `_shared/guardrails.md` 或 `chapter-outline/read-protocol.md` 对应位置

**最终 `_shared/` 内容**

```
_shared/
├── guardrails.md        # 跨 stage 通则 + 执行硬数字
└── review-schema.md     # review 生产 / summary 消费的 JSON schema
```

## Topic 2：chapter-outline 精简（F3 + P1）

**F3（流程语义调整）**

- **先落 snapshot，再写大纲**（从原来的"先 outline 后 snapshot 正文"反过来）
- snapshot 语义从"记录 outline 读了什么" → "规定 outline 必须基于什么"
- 同章改稿 v1 → v2：`cp outline_v1-context.md outline_v2-context.md` + 改头部 `outline_version` / `generated_at`，正文沿用 v1 snapshot，**不重读 planning**

**SKILL.md 结构调整**

- 开头 intro 改写：`输出 outline_vN.md + outline_vN-context.md（snapshot）`（明确双产出）
- 删除独立的 `## Skill 加载顺序`、`## 共享基准输入`、`## 本 skill 专属输入`、`## 写之前必须先读`、`## 同章复用规则`、`## 执行硬约束 / 叙事与风格红线`、`## 共享 Guardrails` 段落标题
- 合并为 `## 输入` + `## 写前清单（首次进入本章强制全做）` + `## 输出规则` + `## Canonical 写入纪律`
- "只调用 `cw-brainstorming`、不加载 `writer-chendong`" 落在输出规则 §5
- 写前清单首行强调"首次进入本章强制全做"；同章改稿复用 v1 snapshot，不重跑清单

**P1 read-protocol.md 同步精简（由 context-baseline.md 改名）**

- 删除原 §六（已搬 guardrails）
- 删除原 §八"共享 Guardrails"指路段
- 删除原规则 #12"同章连续轮次默认沿用已读共享上下文"（已并入 SKILL 写前清单）
- 删除原开头"自本次改动起、下游 3 阶段不再读本文件"类历史叙述
- 删除"旧章兼容：ch001-ch005 若检测到 snapshot 不存在可回退..."整段（Topic 5/6 共识：fallback 删除）
- §三 17 条规则里的实现细节（如 sed 定位步骤）下沉到 §四 snapshot 操作指令
- 估算：216 行 → ~140 行

**规模**：chapter-outline/SKILL.md 94 行 → ~55 行

## Topic 3：chapter-draft 精简

**SKILL.md 结构调整**

- 开头 intro：`以批准版 outline_vN.md + outline_vN-context.md（snapshot）为唯一输入`（加上快照）
- 所有 snapshot 表述统一写死 `outline_vN-context.md`
- 合并为 `## 输入`（含不读块） + `## 输出规则`（12 编号步骤）
- 删除独立的 `## 共享基准输入`、`## Skill 加载顺序`、`## 本 skill 专属输入`、`## 角色卡按需加载`、`## 写作 skill 路径约定`、`## 默认读取范围`、`## 写之前必须先读`、`## 执行硬约束 / 叙事与风格红线`、`## 共享 Guardrails`、`## 轮次与预算定义`、`## Canonical 写入纪律` 段
- 写作 skill 路径约定（`../.codex/skills/cw-prose-writing/SKILL.md` + `writer-chendong`）并入输出规则 §6，保留"不得先试书级再回退"硬约束
- 字数口径、draft 安全区间、向中值靠拢规则完整保留，落在输出规则 §7
- 轮次与预算定义、Canonical 写入纪律并入输出规则 §10-12
- 同章复用规则并入输出规则 §1（snapshot 同章改稿不重读）

**兼容探测删除**：删除 ch001-ch005 fallback；snapshot 缺失一律报错要求重跑 outline

**规模**：105 行 → ~55 行

## Topic 4：chapter-humanize 精简

**SKILL.md 结构调整**

- 结构贴近 chapter-draft：`## 输入`（含不读块） + `## 输出规则`（6 编号步骤）
- 删除独立的 `## 共享基准输入`、`## Canonical 写入纪律`、`## 本书专属 AI 腔清单`（指路段）
- AI 腔禁用词 / 术语表 / 语言指纹指路并入输入 bullet 一句
- Canonical 纪律并入输出规则 §5

**保留的核心规则**：唯一输入为 raw、不做事实判断、复制 raw→anti、调 humanizer-zh、不补剧情/不结构改写、一次成稿 + 最多一次局部 patch、raw 冻结

**规模**：42 行 → ~26 行

## Topic 5：chapter-review 精简（选项 a + fallback 删除）

**SKILL.md 结构调整**

结构：`## 输入`（含不读块 + 辅助层规则） + `## 输出规则`（14 编号步骤） + `## 评分体系`（6 个子节） + `## 输出格式`

- 删除独立的 `## 共享基准输入`、`## 本 skill 专属输入`、`## 输入流程`、`## 版本冻结与评审边界`、`## 分层读取策略` 段；内容合进 `## 输入` 与 `## 输出规则`
- 删除原 `## 职责`、`## 评审顺序` 独立小节（后者 10 步已并入输出规则 14 步）
- 评分体系 6 子节并列：`章节定位与功能豁免` / `正文长度裁决` / `Hard Blockers` / `Blocker 与评分维度绑定` / `多维评分` / `判定规则` / `校准约束` / `评分原则`（其中校准约束与评分原则平级并列，不合并）

**遗留措辞清理**

- 删除"若 `versionX-review.md` 已存在（含旧骨架遗留的 anti 正文），整份覆盖为新骨架；不保留旧正文" → 改为"若已存在则整份覆盖"
- 删除"不 append anti 正文"（2 处，出现在输出规则和输出格式引言）
- 删除 ch001-ch005 兼容探测整段

**评分规范完整保留**：9 blockers（含 length_out_of_range 首条）、blocker-维度绑定上限 2.5/5、9 维权重表、默认阈值 86、7 条过稿条件、校准约束 4 条、评分原则 6 条

**规模**：291 行 → ~170 行

## Topic 6：chapter-summary 精简

**SKILL.md 结构调整**

结构：`## 输入`（含不读块 + 门禁） + `## 输出规则`（11 编号步骤） + `## 输出一-四` + `## 统一守则`

- 删除独立的 `## 共享基线兜底`、`## 本 skill 专属输入`、`## 输入流程`、`## Canonical 写入纪律`、`## 非职责范围` 段
- 删除 `Fast-path 补充`、`禁读清单（fast-path 严格模式）` 等"标记 fast-path 为特殊分支"的叙述；禁读清单并入 `## 输入` 的不读块
- `apply_patch` 一次落盘 5 产物 + `cp` 3 snapshot 的纪律写入输出规则 §7-10
- "非职责范围"并入输出规则 §11

**遗留措辞清理**

- 删除 ch001-ch005 兼容探测
- 删除"当前章 `versionX-anti.md` 与 `versionX-review.md` 不在禁读范围"的反向澄清（输入已显式列出）
- 删除"除非批准版缺失、损坏或关键字段缺失，否则不得回退读取"类折返措辞

**4 份输出规格保留**：rolling-summary 四段式 + ≤5/>5 章分岔、continuity-dashboard 热/冷区、stable-facts-dashboard 收录条件 + 条目格式 + 固定区块、chapters_info.tsv 15 列定义 + 表头 + 示例行

**规模**：224 行 → ~150 行

## 受影响文件清单

**新增 / 搬家**
- 新：`九州罪证簿/.codex/skills/chapter-outline/read-protocol.md`（由 `_shared/context-baseline.md` 搬家改名而来，并按 P1 精简）

**删除**
- `九州罪证簿/.codex/skills/_shared/context-baseline.md`
- `九州罪证簿/.codex/skills/_shared/review-dimensions.md`

**修改**
- `九州罪证簿/.codex/skills/_shared/guardrails.md` — 吸收原 context-baseline.md §六 执行硬数字
- `九州罪证簿/.codex/skills/chapter-outline/SKILL.md` — Topic 2 重写
- `九州罪证簿/.codex/skills/chapter-draft/SKILL.md` — Topic 3 重写
- `九州罪证簿/.codex/skills/chapter-humanize/SKILL.md` — Topic 4 重写
- `九州罪证簿/.codex/skills/chapter-review/SKILL.md` — Topic 5 重写
- `九州罪证簿/.codex/skills/chapter-summary/SKILL.md` — Topic 6 重写

**不变**
- `九州罪证簿/.codex/skills/_shared/review-schema.md`
- `九州罪证簿/CLAUDE.md` §一~§七
- `planning/` 全部
- `summaries/` 全部
- `manuscript/` 全部

## 保留不动的不变式（核查清单）

1. snapshot 是下游 3 stage 的唯一事实源（不回源 planning/summaries）
2. snapshot 正文由 shell `cat`/`sed` 机械拼接，禁止 LLM 重输出
3. draft 调用 `../.codex/skills/cw-prose-writing/SKILL.md` + `writer-chendong`，不先试书级路径
4. review 的 9 blockers + 维度上限绑定 + 9 维权重 + 阈值 86 + 过稿 7 条件 + 校准约束 + 评分原则
5. summary 的 4 份输出规格 + `apply_patch` 一次落盘 5 产物 + `cp` 3 snapshot
6. humanize 只做语言层清洗，不补剧情/场景/结构
7. 同章改稿复用 snapshot；outline_vN 换版才重读
8. `versionX-raw.md` 是本轮唯一 raw 发布稿，不是试错草稿
9. `chapter-review` 是正文字数唯一正式计数阶段（去换行 + 去标题行 + Unicode 字符数口径）

## 明确不在本次范围

- 不改动 `planning/*`、`summaries/*`、`manuscript/*`
- 不改动 `CLAUDE.md`
- 不改动 `NovelTemplate/` 下同名文件（工作区级别调整另议）
- 不改动 `掌诏/` 下同名文件（跨书同步另议）
- 不新增 skill，不重写 `run_chapters*.sh`
- 不触碰 `_shared/review-schema.md`
- 不引入 schema_version 升级（当前 v4 维持）
