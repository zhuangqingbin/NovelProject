---
name: chapter-writer
description: >
  生成《九州罪证簿》的章节草稿。当用户要求写某章、续写、扩写正文、
  输出章节大纲时触发。不要用于世界观搭建或角色设定创建。
---

# 章节生成工作流

> 本 skill 是“写章节 / 续写 / 重做章节大纲”的唯一流程来源。
> `AGENTS.md` 只负责任务路由和文件位置，不重复本流程。
> 本 skill 只管《九州罪证簿》专属约束；通用写作方法论委托给根目录 shared skills。

## 共享基准输入

- 先读取 `.codex/skills/_shared/context-baseline.md`
- 再按其中定义的共享 `planning/` 基准输入与共享 `summaries/` 基准输入建立本章上下文

## 本 skill 专属输入

- 当前章节实际需要的角色卡正文（按 `.codex/skills/_shared/context-baseline.md` 的角色读取规则补读）
- 上一章定稿末尾 `500-800` 字（如存在）

## 写之前必须先读

1. 先完整读取 `.codex/skills/_shared/context-baseline.md`，并执行其中定义的全部共享读取规则。
2. 按 `.codex/skills/_shared/context-baseline.md` 中的角色读取规则，补读本章实际需要的角色卡正文。
3. 如果存在上一章文件，读取最后 `500-800` 字，保持语气和钩子衔接。

同章复用规则：
- 同一章节任务的连续轮次内，默认复用已经读入的共享基线与共享文件，不重复逐文件读取。
- 只有命中 `.codex/skills/_shared/context-baseline.md` 中定义的重读条件时，才重新执行这份读前清单。

## 这本书的章节硬规则

- 默认视角：第三人称有限视角，优先跟随宁无咎
- 章节字数：3000-5000 字
- 章节结构：3-5 个场景节拍
- 每章至少推进三样东西：
  1. 一条证据线
  2. 一条卷宗状态线（待核/已定/附妖/可焚/留底/移总库等）
  3. 一条人物关系或立场线
- 若本章有活跃配角承接修行场面，至少检查一次该角色是否推进了“成长 / 代价 / 认知变化”之一；若没有，也应避免连续多章只把同一配角写成静态展示
- 每章结尾必须留下"下一步必须追"的钩子：
  - 新证物
  - 名字异常
  - 一页副卷
  - 一道批印
  - 一个旧契回响
  - 一次程序门槛变化

## 本书风格红线

以下规则是《九州罪证簿》专属补充。

- 写"案感"，不是写流水账说明文
- 写"人被写死"的寒意，不能只是念设定
- 写"卷宗决定生死"的制度压迫感
- 写"修仙升级"时，必须落在证、名、判、脉、州、天的具体回流上
- 紧张场面用短句；听证、核卷、谈判场面用清晰而有压迫的长句

## 明确禁止

- 不要把《九州罪证簿》写成普通打怪升级文
- 不要把宁无咎写成全能嘴炮型神探
- 不要在证链没成时提前宣布真相
- 不要把任何势力写成纯黑纯白
- 不要频繁使用"心中暗道、眸光深邃、嘴角勾起、一股强大气息、竟然、不禁、缓缓地"
- 不要用"他们交手数十招"概括动作戏
- 不要让角色在战斗或听证中一口气把世界观解释成 PPT

## 输出规则

### 第一步：准备与大纲

1. 创建 `manuscript/chapters/chXXX/` 和 `manuscript/chapters/chXXX/outlines/` 和 `manuscript/chapters/chXXX/proses/` 目录
2. **首次进入本章时强制执行「写之前必须先读」清单（全部完成）；同章连续改稿若共享基线未失效，则复用已读上下文，不必逐文件重读**
3. **调用 `cw-brainstorming` `writer-chendong`** 进行章节脑暴和节拍捕捉，遵循其最小捕捉原则
4. 如本章有活跃配角承接修行场面，可在大纲中额外记一行 `配角修路信号`：`展示 / 成长 / 代价 / 裂缝 / 收束`（可空，不强制每章都写）
5. 输出大纲保存到 `manuscript/chapters/chXXX/outlines/outline_v1.md`
6. 等待用户决策。用户如有修改意见，结合 **修改意见** 重复本步骤中的“读清单 → 脑暴 → 记录必要的配角修路信号 → 输出大纲”；若共享基线仍可复用，则直接沿用已读上下文继续脑暴和输出新大纲版本，只有命中重读条件时才重新执行读前清单。基于上一版大纲生成新版本文件（`outline_v1.md` 保留不动，新版本保存为 `outline_v2.md`），重复此循环直到用户批准（`outline_v1.md` → ... → `outline_vN.md`）
7. **未经用户明确批准，绝不进入正文阶段**

### 第二步：生成正文初稿

1. 确认用户已批准的大纲版本（`outline_vN.md`），后续正文基于该版本展开
2. 确认共享基线仍可复用；只有命中 `.codex/skills/_shared/context-baseline.md` 的重读条件时，才重新执行 **「写之前必须先读」清单**。同时确认 **这本书的章节硬规则** 已保持生效，**未完成不得开始写正文初稿**
3. 若本章有活跃配角承接修行戏，先自检一句：该角色这章是只有“出手”，还是在所属修路上发生了可感知变化；变化可以是成长、代价、裂缝或收束，不强求破境
4. **调用 `cw-prose-writing` `writer-chendong`** 做风格发现和写作工艺指导，同时遵守上面的“本书风格红线”和“明确禁止”，以 `outline_vN.md` 大纲为基础写正文初稿
5. 正文草稿保存到 `manuscript/chapters/chXXX/proses/version1-raw.md`

### 第三步：AI 清洗

1. **调用 `humanizer-zh`**，对正文草稿 `version1-raw.md` 做通用去 AI 味润色
2. 清洗结果保存到 `manuscript/chapters/chXXX/proses/version1-anti.md`

### 第四步：章节评审与过稿判断

1. 将 `version1-anti.md` 复制得到 `version1-review.md`，作为本轮评审稿
2. **调用 `chapter-review`**，对 `version1-review.md` 做统一评审
3. 评审报告 **append 到 `version1-review.md` 末尾**，以 `---` 分隔线 + `## 章节评审报告` 标题隔开
4. 评审结果同时包含：
   - 一致性与风险
   - 分项得分、总分与定稿判定
   - 最关键的修改动作
5. 无论评审结论是 `pass` 还是 `revise`，都保留这份 `version1-review.md`

### 第五步：用户定稿与后续

1. 等待用户决策。用户如有修改意见，结合 **修改意见** 和 **评审结果意见（如有）**，从第二步开始重新走完整管道（第二步→第三步→第四步），版本号递增：上一轮为 `version1` 则本轮生成 `version2-raw.md` → `version2-anti.md` → `version2-review.md`，以此类推。旧版本文件保留不动，**每个 version 都有 raw、anti、review 三个文件**。重复此循环直到用户批准定稿
2. **必须等用户明确说“定稿”**，才执行以下操作
3. 将最终批准定稿的 `versionX-review.md` 对应的 `versionX-anti.md` 复制得到 **定稿章节正文** `manuscript/chapters/chXXX.md`
4. **一次调用 `summary-updater`**，并明确把以下两个文件作为输入交给它：
   - 最新定稿章节正文：`manuscript/chapters/chXXX.md`
   - 与该定稿正文一一对应、且已获批准的评审稿：`manuscript/chapters/chXXX/proses/versionX-review.md`
5. `summary-updater` 按它自己的流程统一处理后续连续性运行层更新，包括：
   - 更新 `summaries/rolling-summary.md`
   - 增量更新 `summaries/continuity-dashboard.md`
   - 增量更新 `summaries/stable-facts-dashboard.md`
   - 追加或创建 `summaries/chapters_info.tsv`
   - 生成或更新 `continuity-dashboard` 快照
   - 生成或更新 `stable-facts-dashboard` 快照
6. `chapter-writer` 在这一步不直接改写 `planning/`。若本章定稿带来了会长期约束后续写作、但尚未人工接入事实性稳定层的事实，只允许先由 `summary-updater` 记录到 `summaries/stable-facts-dashboard.md`，后续再由人工决定是否写入 `planning/`。
