# 《九州罪证簿》Codex skills token 瘦身设计

## 背景

`九州罪证簿/.codex/skills/` 已形成 `outline -> draft -> humanize -> review -> summary` 五阶段流水线，由 `chapter-pipeline` 总控。随着已写章节增多，每章 invocation 的 token 消耗呈线性增长，核心来源有四：

1. **planning 整文件成本**：`master-case.md`、`institutions.md`、`power-system.md` 当前都是整读，没有分段加载机制；`outline.md` 已做范围限制，但其他三个随长度线性膨胀。
2. **风格红线重复**：`CLAUDE.md`（Codex 下 always-loaded）的 §一定位、§三叙事规则、§七反 AI 腔节与 `_shared/context-baseline.md` §六§七 高度语义重叠。
3. **prompt 模板冗长**：`scripts/run_chapters_core.sh` 的 `build_prompt` 在完整 pipeline 分支有 21+ 条规则、summary-only 分支 17 条；其中大量与 `_shared/guardrails.md`、各 stage skill 重复。
4. **review JSON schema 内嵌**：`chapter-review/SKILL.md` 共 352 行，JSON 示例 + Stable JSON Schema 字段表占 ~90 行，每次 review 调用都随 SKILL.md 一起加载。

本设计处理这四条，目标是一次性把章节 invocation 的固定 token 开销压低到一个更长期可持续的水平。

## 目标

- 将 planning 长文件改为**按章需要读**，通过中心化的章节-段映射表驱动。
- 将 `CLAUDE.md` 与 `context-baseline.md` 的职责切干净，消除重叠。
- 将 runner prompt 模板收敛到**只剩 runner 层真正需要强调的硬约束**，其余规则下沉到 skill / guardrails。
- 将 review 产物 schema 抽离到 `_shared/`，与 context-baseline / guardrails 保持同风格。

## 非目标

- 不重新设计评分维度、blocker 映射、人读版结构。
- 不改变 `review` 是长度唯一正式裁决阶段、summary 只做增量写入这两条总原则。
- 不调整 `chapter-outline` 是否加载 `writer-chendong`（属于另一批议题）。
- 不引入 `summaries/next-chapter-context.md` 快照（B/D 组议题，后续另开 spec）。
- 不动 `chapter-pipeline/presets.yaml`（preset 差异化议题另议）。
- `chapter-summary` 不对 `planning/` 有任何写入权限；`planning/` 仍为人工维护稳定层。

## 设计范围

本设计涉及的文件：

- 新增
  - `九州罪证簿/.codex/skills/_shared/review-schema.md`
  - `九州罪证簿/planning/core/chapter-segment-map.md`
  - `九州罪证簿/planning/story/master-case/` 目录下新文件
  - `九州罪证簿/planning/systems/institutions/` 目录下新文件
  - `九州罪证簿/planning/systems/power-system/` 目录下新文件
- 修改
  - `九州罪证簿/.codex/skills/_shared/context-baseline.md`
  - `九州罪证簿/.codex/skills/_shared/guardrails.md`
  - `九州罪证簿/.codex/skills/chapter-review/SKILL.md`
  - `九州罪证簿/.codex/skills/chapter-outline/SKILL.md`
  - `九州罪证簿/.codex/skills/chapter-draft/SKILL.md`
  - `九州罪证簿/.codex/skills/chapter-humanize/SKILL.md`
  - `九州罪证簿/.codex/skills/chapter-summary/SKILL.md`
  - `九州罪证簿/.codex/skills/chapter-pipeline/SKILL.md`
  - `scripts/run_chapters_core.sh`
- 删除（拆分后物理文件清理）
  - `九州罪证簿/planning/story/master-case.md`
  - `九州罪证簿/planning/systems/institutions.md`
  - `九州罪证簿/planning/systems/power-system.md`

## 方案选择

采用**"拆文件 + 中心化章-段映射 + 职责再切割"**方案。

不采用的替代方案及原因：

- 在原长文件里加 YAML 段锚点：依赖段内 offset / grep 定位，容易漂移；markdown 中 YAML 段头不够显式。
- skill 按 outline 自然语言推断本章涉及哪些段：不稳定、token 节省不可预期。
- 在 chapter-outline 阶段由 skill 自动产出"本章引用清单"挂到 `outline_vN.md`：改动 outline 结构 + 加重 outline skill 负担；且与"planning 是人工稳定层"原则不冲突但与"stage 产物只管本阶段"原则混杂。

## 详细设计

### 1. planning 长文件拆分

#### 1.1 `master-case.md` → `master-case/`

按**维度**拆（不按卷），因为原文件只有 §四§五§六 按卷列表，其余为全局。

| 新文件 | 原内容 | 何时读 |
|--------|--------|--------|
| `master-case/README.md` | §一总母案骨架 + §二三件事（清人名/清旧契/清归属）+ 两种固定手法 + §三三关键术语 + §八卷间连贯五原则 | 所有章必读 |
| `master-case/four-lines.md` | §四 四条长期追查线（预审线 / 人名链 / 归属链 / 父案线，含每卷推进轨迹） | 本章推进任一追查线时读 |
| `master-case/volumes-overview.md` | §五 每卷切面表 + §六 卷间因果引爆表 | 卷首章 / 卷尾章 / 跨卷衔接章读 |
| `master-case/final-verdict.md` | §七 终卷三条路对撞 + 五层回收 | 仅第七卷读 |

#### 1.2 `institutions.md` → `institutions/`

按**机构 / 流程**拆，原文件本身就是这样分节。

| 新文件 | 原内容 | 何时读 |
|--------|--------|--------|
| `institutions/README.md` | §一 四司职能（执刀 / 刑狱 / 罪证 / 焚卷台 / 州府） + 索引 | 所有章必读 |
| `institutions/zuizheng-hierarchy.md` | §二 罪证司六级层级 + 待核成立链 + 保全链 + 同节内戏剧核心小节 | 涉及罪证司内程序战 / 待核 / 保全时读 |
| `institutions/process.md` | §三 妖案从地方到落簿流程（含同节内戏剧核心小节）+ §四 卷册体系 | 涉及州册 / 待核 / 落簿 / 总簿复核时读 |
| `institutions/night-library.md` | §五 城隍夜库（本质 / 五类功能 / 法统位置 / 顾晚渡） | 涉及夜库 / 灰态卷页 / 挂名互挂 / 顾晚渡时读 |
| `institutions/other-orgs.md` | §六 宗门（上三宗）+ 旧神祭脉 + 世家商帮矿帮 + 慈幼司 | 涉及这些势力时读 |

#### 1.3 `power-system.md` → `power-system/`

按**修路 / 规则**拆。具体文件划分在实施计划阶段确认，预期结构：

| 新文件 | 预计内容 | 何时读 |
|--------|----------|--------|
| `power-system/README.md` | 六境三档含义 + 核卷修公式（发现错判→校正现实→归真返流→残卷炼化→境界提升）+ 总骨架 | 所有章必读 |
| `power-system/paths/仙门灵修.md` | 该修路主场 / 绝活 / 短板 / 资粮 | 涉及该修路时读 |
| `power-system/paths/执刀战修.md` | 同上 | 同上 |
| `power-system/paths/法统官修.md` | 同上 | 同上 |
| `power-system/paths/旧神祭脉修.md` | 同上 | 同上 |
| `power-system/paths/核卷修.md` | 宁无咎专属 | 所有章读（主角修路） |
| `power-system/breakthrough.md` | 破境三步 + 四锚条件 + 代价 | 破境章读 |
| `power-system/counter-map.md` | 五修路克制关系表 | 战斗章 / 多修路对决章读 |

### 2. 中心化章-段映射

#### 2.1 新文件：`planning/core/chapter-segment-map.md`

每章一行，空白分隔，形式：

```
ch005  master-case=[README,four-lines]  institutions=[README,zuizheng-hierarchy,process]  power-system=[README,paths/核卷修]
ch006  master-case=[README,four-lines]  institutions=[README,zuizheng-hierarchy,night-library]  power-system=[README,paths/核卷修,paths/执刀战修]
```

规则：

- README 永远列入（作为各主题必读基线）
- 子目录条目用 `paths/核卷修` 这种斜杠形式
- skill 用 `rg '^ch005\s' chapter-segment-map.md` 取当前章单行
- 全人工维护。`chapter-summary` 等自动 skill **不得写入**。

#### 2.2 与 `planning/core/canon.md` 并列

`chapter-segment-map.md` 语义上属于"planning 读取配置"，作为人工稳定层的一部分，与 `canon.md` 同级。

### 3. context-baseline.md 职责切割

#### 3.1 §六 改为"章节执行层硬约束"

只保留可量化的执行硬数字：

- 字数区间 3000-5000
- 场景节拍 3-5 个
- 每章至少推进三条中几条（①证据线 ②卷宗状态线 ③人物关系/立场线）
- 章尾钩子枚举（新证物 / 名字异常 / 副卷 / 批印 / 旧契回响 / 程序门槛变化）

删除与 CLAUDE.md 重复的自然语言风格描述。

#### 3.2 §七 整体删除

内容已由 `CLAUDE.md` §一"本书定位"与 §七.1"禁用套话与替代"完整覆盖。

#### 3.3 §三"共享读取规则"新增分段读取条款

新增两条（置于现有 12 条之后）：

- 第 13 条：`master-case/`、`institutions/`、`power-system/` 为**分段目录**，默认只读当前章在 `planning/core/chapter-segment-map.md` 中登记的文件；**各目录的 README.md 为必读基线**，所有章均读。
- 第 14 条：`chapter-segment-map.md` 中未登记当前 `ch_id` 时，允许退化为全量读对应目录下全部文件（兜底），但**必须**在人读版结论或产物的 warn 字段输出：`chXXX 未登记在 chapter-segment-map，本次全量回退读 planning/{master-case,institutions,power-system}`。

同步更新 §一共享 `planning/` 基准输入清单，把单文件条目替换为目录 + README 明确标注。

### 4. review schema 抽离

#### 4.1 新文件：`_shared/review-schema.md`

从 `chapter-review/SKILL.md` 抽出以下内容：

- Machine Readable JSON 示例块
- Stable JSON Schema 字段表
- 字段类型要求细则（`*_total` 真实总数、`body_word_count` Unicode 字符计数口径、`previous_review_delta` 填写规则等）

保留在 `chapter-review/SKILL.md`：

- 人读版压缩规则、六区块固定顺序、风险条目固定写法
- 评分原则、判定规则

`chapter-review/SKILL.md` 中原 Machine Readable 与 Stable JSON Schema 两节替换为：

> JSON 输出字段、示例与口径见 `_shared/review-schema.md`；本 skill 只负责调用，不重定义。

### 5. prompt 模板瘦身

#### 5.1 完整 pipeline 分支保留 6 条

runner 层真正必要的：

1. 只处理当前 `chapter`，完成即停，不跨章
2. 固定 pipeline 参数（preset / from_stage / stop_after）
3. 顶层安全：禁止再起 agent 子进程、禁 CLI 自检（`codex --help` / `strings` / 其他模型 CLI）
4. 按阶段顺序写 canonical：未入 humanize 不写 anti、未入 review 不写 review、`chXXX.md` / `summaries/*` 仅在 review=pass 后
5. `from_stage=draft` 且存在上一轮 `versionX-review.md` 时，必须读该 review 作为本轮改稿主输入
6. 输出顶层 JSON；失败 JSON 仅在缺文件 / canonical 门禁不满足时才输出，不因 review=revise 判 failed

#### 5.2 summary-only 分支保留 7 条

1. 只处理当前 `chapter`，完成即停
2. 固定 pipeline 参数（preset / from_stage=summary / stop_after=summary）
3. 禁止再起 agent / CLI 自检
4. 只从 summary 续，不回跑 outline/draft/humanize/review，不重算评分
5. 批准版 `versionX-review.md` 稳定 JSON 为归档主数据源，不为字段回读共享基线 / planning
6. `manuscript/chapters/chXXX.md` + `summaries/*` + snapshot 一次批量写入，不拆多次
7. 输出顶层 JSON；失败 JSON 仅在批准版缺失 / 损坏 / canonical 门禁不满足时输出

#### 5.3 被删规则下沉目的地

| 被删规则 | 下沉目的地 | 当前状态 |
|---------|-----------|---------|
| 字数目标守住、不在 draft/humanize 自判 failed | `chapter-draft/SKILL.md` | 已有，核验无需扩写 |
| humanize/review 冻结当前版 | `chapter-humanize/SKILL.md`、`chapter-review/SKILL.md` | 已有 |
| 禁 wc / awk 字节口径统计 | `_shared/guardrails.md` | 已有 |
| body_word_count 统一计数 | `chapter-review/SKILL.md` | 已有 |
| 不反复试写 canonical、apply_patch 失败重试 | `_shared/guardrails.md` | 已有 |
| 不读未来章节、不沿用其他章记忆 | `_shared/context-baseline.md` §三 新增一条 | 需补 |
| 顶层 JSON skills 字段写实际调用链 | `chapter-pipeline/SKILL.md` | 已隐含，需显式补一条 |

**实施硬 gate**：删除 prompt 条目前，必须先核验对应下沉目的地文件里**确实已有等效约束**。若下沉文件缺失，先补再删。

## PR 分批

| PR | 范围 | 前置依赖 | 风险 |
|----|------|---------|------|
| PR1（热身） | §3（context-baseline §六§七）+ §4（review schema 抽离） | 无 | 低。纯搬移 / 引用重排 |
| PR2 | §5（prompt 瘦身 + 下沉规则核验） | PR1 不强依赖，但建议先 | 中。改 runner 脚本 |
| PR3（主餐） | §1（planning 拆文件）+ §2（segment-map）+ §3.3（baseline 分段读取规则） | PR1 合并后 | 高。planning 结构改动 + 首次上线需回退兜底 |

## 迁移与回填

### chapter-segment-map.md 种子策略

- PR3 合并时，只回填**当前在写章节 + 下一要写章节**作为种子（例如 ch001、ch002 等已完稿章节；以及下一要启动的 chXXX）
- 旧章节不主动全部回填；旧稿改稿概率低，回退路径兜底
- 后续每次 chapter-outline 前，用户手工在 segment-map 加一行当前章
- chapter-outline skill 在人读版结论建议条目（供用户参考），但不自动写入

### 旧 planning 文件处理

- `master-case.md`、`institutions.md`、`power-system.md` 在 PR3 中用 `git mv` 按内容切分到新目录下的多个文件（git 保留历史）
- 原单文件在同一 commit 内删除，工作目录不保留冗余
- 回滚靠 `git revert` 对应 commit，不靠"保留两份"

### 回退兜底

- skill 读 segment-map 未命中当前 `ch_id` 时，**按旧逻辑全量读**对应目录下全部文件
- 同时产出 warn（见 §3.3 第 14 条）
- 全量回退路径保证功能不破，只是失去 token 节省收益
- 长期所有章节登记后，回退路径自然不触发

## 测试验证

### PR1 验证

- 跑 1 章 review，确认 `versionX-review.md` 输出的 JSON 结构符合抽离后的 `_shared/review-schema.md` 字段定义
- 对照 `context-baseline.md` 改前改后，确认 §六 硬数字完整、§七 删除不影响 review 的风格项命中（通过检查 `language_and_genre_fit` 维度得分稳定性）

### PR2 验证

- 跑 1 章 `preset=fast`、1 章 `preset=standard`，确认：
  - 顶层 JSON 字段完整（`chapter`、`status`、`skills`、`stage_result` 等）
  - 不触发 agent 子进程重启
  - 不跨章
  - review=revise 不被判 failed
- 跑 1 章 `from_stage=summary`，确认 summary-only 分支 7 条规则全部生效，批准版 review 的 JSON 被正确读作归档主数据源

### PR3 验证

- **分段读取生效**：跑 1 章（已填 segment-map），对比 PR3 前后同章 token 消耗，预期下降 2000-4000 token
- **回退兜底**：跑 1 章（**未填** segment-map），确认 skill 全量回退读 + warn 输出
- **summary-only 正确性**：跑 1 章 `from_stage=summary`，确认 summary 仍只读批准版 review，不因 planning 结构变化回退读全量
- **不破坏既有质量**：同一章在 PR3 前后产出的 review `article_score` 偏差不超过 ±2 分、hard_blockers 集合相同（通过 git diff 对比产物）

## 风险与开放问题

### 风险

- **R1（PR3）**：segment-map 人工维护遗漏导致回退路径频发，token 收益未兑现。缓解：warn 输出明显、chapter-outline 人读版结论附建议条目提醒。
- **R2（PR3）**：拆文件后发现某段落跨主题（既算罪证司程序又算夜库），条目需同时列多个文件。缓解：map 条目允许列任意数量文件，不做上限。
- **R3（PR2）**：prompt 下沉后，某条"被删但下沉目的地没写"的规则漏网，导致行为回退。缓解：实施阶段硬 gate 核验（见 §5.3）。
- **R4（PR1）**：review schema 抽离后，如果 `chapter-review` skill 内部引用（例 `_shared/review-schema.md` 路径）拼写错误，模型可能忽略 schema。缓解：PR1 验证中对照 JSON 字段是否与抽离文件严格一致。

### 开放问题

- **O1**：`power-system.md` 细化拆分在 writing-plans 阶段基于实际文件内容确认。本 spec 给出预期结构，实施阶段允许做合并（例如把 `paths/` 下 5 个文件合并成 `paths.md` 单文件）。
- **O2**：chapter-segment-map.md 是否需要对"仅涉及 `other-orgs` 的宗门背景章"等轻量场景做"最小读"标记？本 spec 不包含此优化；若后续发现此类章节占比高，另开增强。
- **O3**：`掌诏` 项目是否同步应用本设计？本 spec 只针对《九州罪证簿》。若后续同步掌诏，需针对其 planning 结构单独设计。
