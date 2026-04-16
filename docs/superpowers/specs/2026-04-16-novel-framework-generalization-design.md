# NovelProject Framework Generalization Design

## Goal

将《九州罪证簿》的章节写作流水线从"单书绑定"重构为"通用引擎 + 书专属覆写"架构，支持一键创建新书并自动填充八成骨架，同时在 token 消耗、维护成本、质量稳定性三个维度做全方位优化。

## 背景

当前状态：
- 5 个 stage skill（outline/draft/humanize/review/summary）每本书各一份完整 SKILL.md，流程骨架和书业务规则混在一起
- 新开一本书需要手动复制九州的 skill 文件并逐个删改，容易遗漏
- `NovelTemplate/` 只有空壳目录和 stub 文件，不能直接用于生产
- 同一条规则在 prompt 模板、CLAUDE.md、context-baseline、guardrails、skill 文件里反复出现
- Token Diet PR1-3 已完成（review schema 抽出、baseline §六§七 精简、runner prompt 砍到 6/7 条、planning 拆分 + segment-map）

## 架构：三层分离

### Layer 0 — Engine（NovelTemplate + scripts/）

通用骨架层，所有小说共享。

包含：
- 5 个 stage skill 骨架（`NovelTemplate/.codex/skills/<stage>/SKILL.md`）：只定义流程（版本号递增规则、文件写入路径、gate 条件、停止逻辑），不含任何书的业务规则
- pipeline 骨架 + 共享 `presets.yaml`：状态机、preset 三档（fast/standard/deep-review）、effort 语义
- `_shared/context-baseline-skeleton.md`：通用读取协议（读序、冷热分区、读一次纪律、cross-invocation 规则），约 10 条规则
- `_shared/guardrails-skeleton.md`：canonical 写入纪律、读取纪律、apply_patch 重试限制
- `_shared/review-schema-skeleton.md`：JSON 结构 + 5 个通用基础评分维度 + metadata 字段定义
- `scripts/run_chapters_core.sh`：不变
- `/new-novel` skill：交互式新书脚手架（见下文）

### Layer 1 — Novel Override（各书目录）

书专属覆写层，每本书独立维护。

包含：
- 5 个覆写片段（`<novel>/.codex/skills/<stage>/OVERRIDE.md`）：只写本书特有的规则
- `_shared/context-baseline.md`：继承骨架后追加本书的 planning 文件清单和专属读取规则
- `_shared/review-dimensions.md`：本书的评分维度（覆盖或追加通用基础维度）
- `_shared/guardrails.md`：本书额外禁令（如有）
- `CLAUDE.md`：写法、红线、术语——纯内容层，和流程完全解耦
- `AGENTS.md`：路由和文件位置
- `planning/`：人工维护的事实性稳定层

### Layer 2 — Runtime（自动运行层）

`summaries/` + `manuscript/`，由 `chapter-summary` 自动维护，不在本设计改动范围。

### 加载顺序

stage skill 执行时：
1. 读 `NovelTemplate/.codex/skills/<stage>/SKILL.md`（骨架）
2. 读 `本书/.codex/skills/<stage>/OVERRIDE.md`（覆写）
3. 读 `本书/.codex/skills/_shared/context-baseline.md`（骨架协议 + 本书追加）
4. 覆写规则 > 骨架规则 > 全局 CLAUDE.md

## Stage Skill 骨架/覆写拆分

### 骨架内容（NovelTemplate，~60-80 行/skill）

只管流程：输入定义、执行步骤、产物规范、版本纪律、分层读取策略框架。不含任何书的业务规则、术语、场景类型、评分维度。

### 覆写内容（各书，~80-120 行/skill）

只管本书规则。具体拆分：

| Stage | 骨架管什么 | 覆写管什么 |
|-------|----------|----------|
| outline | brainstorm 流程、outline_vN 命名、冻结规则 | 场景类型、brainstorm 约束、外部 skill 选择 |
| draft | version 递增、raw 落盘规则、review 反馈响应流程 | 写法规则（CLAUDE.md 指针）、外部 style skill 选择、场景写法 |
| humanize | anti 产出规则、不改情节/不调长度的禁令 | 本书专属 AI 腔清单、替代用语表 |
| review | 评分流程、JSON schema、pass/revise 判定逻辑 | 维度定义、blocker 定义、通过阈值、按需补读规则 |
| summary | 7 个产物的更新流程、snapshot 规则 | 本书的 continuity 字段、chapters_info.tsv 列定义扩展 |

### 加载机制

Codex 环境下 skill 不支持 `include`，所以：
- 骨架 SKILL.md 末尾写：`覆写规则见同目录 OVERRIDE.md，执行前必须先读取。`
- pipeline 骨架在每个 stage 开始前显式指示：先读骨架，再读覆写
- context-baseline 骨架同理：骨架定义通用协议，本书 baseline 追加 planning 文件清单

### review 评分维度系统

**通用基础维度**（5 个，占 60 分，骨架定义）：

| 维度 | 权重 | 评判要点 |
|------|------|---------|
| plot_coherence | 18 | 本章推进与 outline 吻合度、因果链完整性 |
| character_consistency | 13 | 角色行为/声纹/知识状态与角色卡一致性 |
| pacing_and_rhythm | 13 | 节拍数量、压制/释放交替、章尾钩子 |
| language_quality | 10 | 文笔流畅度、叙事视角一致性、对话质量 |
| continuity_check | 6 | 与前文事实的一致性、伏笔衔接 |

**书专属维度**（占 40 分，OVERRIDE 定义）：按题材追加。例如九州追加 `power_system_consistency`(10)、`institution_flow`(8)、`language_and_genre_fit`(14)、`longline_progress`(8)。

**通用 hard blocker**（3 个，骨架定义）：`length_out_of_range`、`canon_break`、`knowledge_leak`。书覆写可追加领域 blocker。

## `/new-novel` 交互式 Skill

### 交互流程

```
Q1: 书名？ → 用于目录名和全局替换
Q2: 题材关键词？（修仙/宫斗/悬疑/都市/科幻/其他自填）
Q3: 原文/大纲在哪？
    - (a) 已放在 context/origin/，请分析
    - (b) 我现在粘贴
    - (c) 没有，从空白开始
Q4: 预期章节字数区间？（默认 3000-5000）
Q5: 主角数量？（1 / 2 双主角 / 群像）
Q6: 是否有独立的修行/能力体系需要建模？（是/否）
Q7: 是否有独立的制度/组织体系需要建模？（是/否）
Q8: 确认生成？（展示将创建的文件清单，用户确认后执行）
```

Q6/Q7 的答案决定是否生成 `power-system.md` 和 `institutions.md`。

### 生成逻辑

**Step 1：目录骨架（秒级，确定性）**

从 NovelTemplate 复制目录结构：
- `.codex/skills/` 各 stage 的空 `OVERRIDE.md`
- `_shared/context-baseline.md`（骨架部分预填，planning 文件清单留 `[待填充]`）
- `planning/` 核心目录（core/concept.md、core/canon.md、story/outline.md、story/master-case.md、characters/）
- `summaries/` 全套空文件
- `scripts/run_chapters.sh` 薄包装
- `AGENTS.md`、`CLAUDE.md` 骨架

**Step 2：内容分析 + 填充（分钟级，AI 生成）**

如果 Q3 = (a) 或 (b)（有原文/大纲）：
1. 读 `context/origin/` 全部文件
2. 调用 `story-five-elements` 一次性分析题材/梗概/人物/关系/情节点
3. 调用 `story-outliner` + `plot-keypoints` 提炼主线结构
4. 调用 `character-profile` + `character-relationships` 提炼角色卡和关系网
5. 按分析结果填充 planning 各文件，不确定内容标 `[待确认]`
6. Q6=是 → 生成 `planning/systems/power-system.md`
7. Q7=是 → 生成 `planning/systems/institutions.md`
8. 从原文风格分析生成 `CLAUDE.md`（写法规则、术语表、反 AI 腔清单）

如果 Q3 = (c)（空白开始）：
- 跳过 Step 2，所有 planning 文件保留为模板骨架 + `[待填充]`

**Step 3：覆写片段生成 + baseline 联动**

1. 生成 5 个 `OVERRIDE.md`：
   - `chapter-review/OVERRIDE.md`：5 个通用基础维度 + 根据题材推断的专属维度
   - `chapter-draft/OVERRIDE.md`：外部 skill = `cw-prose-writing`（默认不加 style skill）
   - `chapter-outline/OVERRIDE.md`：场景类型表（从原文提炼或按题材默认）
   - `chapter-humanize/OVERRIDE.md`：本书 AI 腔清单（从 CLAUDE.md 同步）
   - `chapter-summary/OVERRIDE.md`：continuity 字段定义
2. 更新 `_shared/context-baseline.md`：把实际生成的 planning 文件清单填入 §一
3. 如果生成了 `power-system.md` 或 `institutions.md` 且行数 > 200，建议拆分子目录

### 输出

```
已创建 <书名>/
  planning/: N 个文件（M 个标 [待确认]）
  .codex/skills/: 5 个 OVERRIDE.md
  CLAUDE.md: 已填充（K 处 [待确认]）
  AGENTS.md: 已填充

建议下一步：
1. review planning/ 下标 [待确认] 的内容
2. review CLAUDE.md 的写法规则和术语表
3. 确认后跑 scripts/run_chapters.sh ch001 --preset fast 测试
```

## Token 优化策略

### 骨架/覆写拆分带来的自然省量

- 骨架（60-80 行）always loaded，比当前完整 skill（150-250 行）短 40-60%
- 覆写（80-120 行）只在对应 stage 激活时读取
- 预估每章 invocation 省 ~2000-3000 input token

### context-baseline 骨架/本书拆分

- 骨架 baseline（~25 行）always loaded
- 本书 baseline（~30 行）stage 激活时读取
- always-loaded 部分比当前少一半

### CLAUDE.md 与 OVERRIDE.md 去重

- CLAUDE.md 是唯一内容权威（写法、红线、术语、场景类型）
- OVERRIDE.md 只引用不复写（`术语红线见 CLAUDE.md §八`）
- 预估额外省 ~1000-1500 token/invocation

### summary-only invocation 极致省量

- runner 的 summary prompt 直接内联批准版 review JSON 核心字段（title/volume/word_count/scores/decision）
- summary 连 review 文件都不用整读，只读需要更新的 summaries 文件
- 预估 summary invocation 再省 ~1500-2000 token

### planning 按需加载增强

- `chapter-outline` OVERRIDE 加规则：outline 完成后附"建议 segment-map 条目"
- outline 产出显式列出"本章涉及角色"，draft 只读这些角色卡
- canon.md 膨胀超过 150 行时按同样模式拆子目录

### 预估总省量

| 优化项 | 省量（token/章/invocation） |
|--------|---------------------------|
| Token Diet PR1-3（已完成） | ~3000-5000 |
| 骨架/覆写拆分 | ~2000-3000 |
| CLAUDE.md 去重 | ~1000-1500 |
| summary 内联 review JSON | ~1500-2000 |
| **合计** | **~7500-11500** |

对于典型 review invocation（~30000-40000 input token），约 20-30% 下降。

## Skill 推荐

### 集成到 `/new-novel` Step 2（自动调用）

| Skill | 用途 |
|-------|------|
| `story-five-elements` | 一次性分析题材/梗概/人物/关系/情节点，作为填充总输入 |
| `story-outliner` + `plot-keypoints` | 提炼主线结构，喂给 outline.md 和 master-case.md |
| `character-profile` + `character-relationships` | 提炼角色卡和关系网，喂给 characters/ |

### 用户手动按需触发（不在 pipeline 内）

| Skill | 用途 | 时机 |
|-------|------|------|
| `cw-story-critique` | 整卷批评，找跨章问题 | 卷完结时 |
| `cw-style-skill-creator` | 从定稿提炼本书风格 skill | 5-10 章定稿后 |
| `novel-skill-extractor` | 从现有 skill 提取可复用模式 | 架构稳定后 |

### 不建议加入 pipeline 的

- `writer-chendong`：九州非辰东风格，用 CLAUDE.md 自有规则
- 短剧相关 skill（drama-*）：和长篇流水线无关
- 评估类 skill（novel-evaluator 等）：选题阶段工具，非逐章流水线

### 原则

5 个 stage pipeline 的自动调用链不增加新 skill。推荐的 skill 要么在 `/new-novel` 一次性脚手架时调用，要么用户手动触发。pipeline 里现有外部调用（`cw-brainstorming`、`cw-prose-writing`、`humanizer-zh`）不变，只是从硬编码改为写在 OVERRIDE.md 里（每本书可配置不同）。

## 迁移路径

### 阶段 1：骨架提取（核心，必做）

1. 从九州罪证簿的 5 个 stage skill 提取通用流程 → `NovelTemplate/.codex/skills/<stage>/SKILL.md`
2. 从九州 `context-baseline.md` 提取通用读取协议 → `NovelTemplate/.codex/skills/_shared/context-baseline-skeleton.md`
3. 从九州 `guardrails.md` 提取通用纪律 → `NovelTemplate/.codex/skills/_shared/guardrails-skeleton.md`
4. 从九州 `review-schema.md` 提取 JSON 结构 + 5 个通用基础维度 → `NovelTemplate/.codex/skills/_shared/review-schema-skeleton.md`
5. 共享 `presets.yaml` → `NovelTemplate/.codex/skills/chapter-pipeline/presets.yaml`
6. 九州的 5 个 SKILL.md 瘦身为 OVERRIDE.md，只保留书专属内容
7. 验证：九州跑 `run_chapters.sh ch001 --preset fast`，review 分数漂移 ≤±2

### 阶段 2：`/new-novel` skill 开发

1. 编写 `/new-novel` skill（交互式，8 问）
2. 集成分析 skill 到 Step 2
3. 实现 OVERRIDE.md 自动生成
4. 升级 `new_novel.sh` 为 `/new-novel` 入口
5. 验证：用测试原文跑完整流程，确认生成的框架能跑通 ch001

### 阶段 3：去重 + 极致省量

1. CLAUDE.md 与 OVERRIDE.md 去重审计
2. summary prompt 内联 review JSON 核心字段
3. segment-map 自动建议（outline OVERRIDE 追加规则）
4. characters/ 按需加载联动
5. 验证：对比前后同章 token 消耗

### 阶段间依赖

```
阶段 1（骨架提取）→ 阶段 2（/new-novel）
                 ↘ 阶段 3（去重省量）可与阶段 2 并行
```

### 不迁移的

- `scripts/run_chapters_core.sh`：已通用
- `summaries/` 结构：不动
- `planning/` 内容：每书独立
- 掌诏：暂不迁移，等新架构验证后再决定

### 风险控制

- 阶段 1 每步有回归验证（跑 ch001）
- 骨架提取是纯拆分不改语义，review 分数不应漂移
- `/new-novel` 生成的文件全部标 `[待确认]`，不会静默引入错误
