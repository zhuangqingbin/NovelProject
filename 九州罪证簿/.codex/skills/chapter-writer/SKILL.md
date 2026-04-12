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

## 写之前必须先读

1. 读取 `planning/outline.md` 找到当前章节的计划
2. 读取 `planning/master-case.md` 确认本章属于总母案的哪一层推进
3. 读取 `planning/institutions.md` 确认本章会碰到的制度规则
4. 读取 `planning/power-system.md` 确认本章修行与能力边界
5. 读取 `planning/characters.md` 中本章出场角色档案
6. 读取 `summaries/rolling-summary.md` 中最近相关章节的详细摘要；如涉及跨卷旧伏笔、旧案回钩或旧关系延续，再按章节号回查更早条目
7. 如已存在 `summaries/continuity-dashboard.md`，同步读取当前长线状态、角色知识边界与修行状态
8. 如果存在上一章文件，读取最后 500-800 字，保持语气和钩子衔接

## 这本书的章节硬规则

- 默认视角：第三人称有限视角，优先跟随宁无咎
- 章节字数：3000-5000 字
- 字数统计口径：默认按 **Unicode 字符数** 统计章节正文；如需核字数，优先用 Python 读取文件后统计 `len(text)` 或等效方式，不要在 `LC_ALL=C` / `LC_CTYPE=C` 环境下直接用 `wc -m`，否则会按字节误算；正文统计默认不含 Markdown 标题行
- 章节结构：3-5 个场景节拍
- 每章至少推进三样东西：
  1. 一条证据线
  2. 一条卷宗状态线（待核/已定/附妖/可焚/留底/移总库等）
  3. 一条人物关系或立场线
- 每章结尾必须留下"下一步必须追"的钩子：
  - 新证物
  - 名字异常
  - 一页副卷
  - 一道批印
  - 一个旧契回响
  - 一次程序门槛变化

## 本书风格红线（补充 shared skills，不替代）

以下规则是《九州罪证簿》专属补充。通用写作工艺由 `cw-prose-writing` 提供，
通用去 AI 味由 `humanizer-zh` 提供。本节只管本书独有的要求：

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
2. **强制执行「写之前必须先读」清单（第 1-8 项全部完成），未读完不得开始脑暴或写大纲** 
3. **调用 `cw-brainstorming` `write-chendong` ** 进行章节脑暴和节拍捕捉，遵循其最小捕捉原则
4. 输出大纲保存到 `manuscript/chapters/chXXX/outlines/outline_v1.md`
5. 等待用户决策。用户如有修改意见，结合 **修改意见** 重复本步骤的 1.2→1.3→1.4（读清单→脑暴→输出大纲），基于上一版大纲生成新版本文件（`outline_v1.md` 保留不动，新版本保存为 `outline_v2.md`），重复此循环直到用户批准（`outline_v1.md` → ... → `outline_vN.md`）
6. **未经用户明确批准，绝不进入正文阶段**

### 第二步：生成正文初稿

1. 确认用户已批准的大纲版本（`outline_vN.md`），后续正文基于该版本展开
2. **再次确保「写之前必须先读」清单（第 1-8 项全部完成）读入，未读完不得开始写正文初稿**
3. **调用 `cw-prose-writing` `write-chendong` ** 做风格发现和写作工艺指导，同时遵守上面的”本书风格红线”和”明确禁止”以 `outline_vN.md` 大纲基础 写正文初稿
4. 正文草稿保存到 `manuscript/chapters/chXXX/proses/version1-raw.md`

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
4. 触发 `summary-updater` 更新 `summaries/rolling-summary.md`
5. 触发 `summary-updater` 增量更新 `summaries/continuity-dashboard.md`
6. 如本章出现新增事实、正文坐实的新边界或需后续人工接入设定层的内容，由 `summary-updater` 记录进 `summaries/`
