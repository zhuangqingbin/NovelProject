---
name: chapter-writer
description: >
  生成《掌诏》的章节草稿。当用户要求写某章、续写、扩写正文、
  输出章节大纲时触发。不要用于世界观搭建或角色设定创建。
---

# 章节生成工作流

> 本 skill 是“写章节 / 续写 / 重做章节大纲”的唯一流程来源。
> `AGENTS.md` 只负责任务路由和文件位置，不重复本流程。
> 本 skill 只管《掌诏》专属约束；通用写作方法论委托给根目录 shared skills。

## 迁移冻结

- 角色设定只从 `planning/characters/README.md`、`planning/characters/CAST_INDEX.md` 与对应角色卡读取。
- 旧单文件 `planning/characters.md` 已废弃；若历史运行日志、旧 prompt 或旧工作稿提到它，直接忽略。
- 连续性只从 `summaries/rolling-summary.md`、`summaries/continuity-dashboard.md` 读取。

## 写之前必须先读

1. **首先精读 `planning/outline.md` 中当前章节的完整章节卡**，逐条提取以下六项并记住：
   - **本章功能**：这一章在全书结构里承担什么任务
   - **主要事件**：必须落地的情节骨架，涉及的文书名、程序动作、场景地点
   - **感情推进**：本章情感线要推到哪一步、用什么方式推（不是直白告白，而是什么具体动作或沉默）
   - **权斗推进**：本章权力格局要发生什么变化、哪一层程序被打开或堵死
   - **人物层次**：本章出场角色各自要立住哪一层、不能写崩的边界
   - **章尾钩子**：本章结尾必须落在哪一个悬念或转折上
   > 这六项是本章的"地基"。大纲和正文都必须在此基础上展开，不得遗漏、不得偏移、不得自行替换。
2. 读取 `planning/master-case.md`，确认本章推进的是哪一条长线与哪一层旧案真相
3. 读取 `planning/institutions.md`，确认本章会碰到的机构权限、文书流程与空间位置
4. 读取 `planning/procedure-map.md`，确认本章涉及的句式锚点、分层规则和当前不可回退限制
5. 读取 `planning/characters/README.md`，确认角色目录分层与加载规则
6. 读取 `planning/characters/CAST_INDEX.md`，按当前章节、卷次、`role_tier`、`load_priority`、`first_appearance` 和 `volume_scope` 过滤应读角色
7. 默认先加载 `planning/characters/main_roles/`；再按需补读：
   - 当前章节已到或越过 `first_appearance` 的 `recurring_roles/`
   - 当前章节涉及旧案、亲缘、身份链时相关 `anchor_roles/`
   - 当前章节属于对应卷次时，补读 `volume_roles/volXX/` 下匹配当前卷的角色卡
   - 未到 `first_appearance` 的角色卡默认不读，除非本章明确需要提前铺垫
8. 如存在 `summaries/rolling-summary.md`，读取最近相关章节的详细摘要；如涉及旧案回钩、旧关系延续或前卷伏笔，再按章节号回查更早条目
9. 如存在 `summaries/continuity-dashboard.md`，同步读取当前长线状态、角色知识边界与程序 / 权限边界
10. 如果存在上一章文件，读取最后 500-800 字，保持气口、压迫感与钩子衔接

## 这本书的章节硬规则

- 默认视角：第三人称有限视角，优先跟随谢知微
- 视角切换：萧景衡、皇帝等高位视角只可短插，不能打散主视角
- 章节字数：4500-5500 字 (卷末的后面2章 5000-6500 字)
- 章节结构：3-5 个场景节拍
- 每章至少推进三样东西：
  1. 一道文书 / 程序 / 权力门槛变化
  2. 一层人物关系或立场变化
  3. 一格真相、风险或“哪一层能上纸”的边界变化
- 每章结尾留下“下一步必须追”的钩子，写法不要太刻意，优先来自：
  - 一纸退回
  - 一句改动
  - 一枚签记
  - 一份旧簿
  - 一次传召
  - 一个活口断线
  - 一道程序门槛变化

## 本书风格红线

以下规则是《掌诏》专属补充

- 写“程序吃人”的寒意，不写抽象权谋概论
- 写“克制、暗流、审美感、权力压迫、人物拉扯”，不写热闹嘴炮
- 对话要有身份差、礼数差、先后差；真正的压迫多落在停顿、称呼、句式和递卷顺序上
- 感情线必须和利用、退手、名分、去留绑死，不能独立成甜宠副线
- 旧案推进必须区分“能上纸的一层”与“不能先上纸的一层”
- 涉及引纸、别簿、后附、封套、鱼尾签时，务必写清它们各自承担的程序功能

## 明确禁止

- 不要把《掌诏》写成甜宠权谋或爽感碾压文
- 不要把萧景衡写成无害、温软、只会护人的男主
- 不要把皇帝写成热血平反型明君
- 不要让角色用现代分析腔把局势讲成 PPT
- 不要把“公开层程序”与“另封底稿层真相”混成一层
- 不要在证据与程序未到位时，提前把“谢家”二字直接写上正式公文
- 不要频繁使用“心头一震、眸色一深、唇角微勾、空气骤冷、她忽然意识到、他没有说话却一切尽在不言中”

## 输出规则

### 第一步：准备与大纲

1. 创建 `manuscript/chapters/chXXX/` 和 `manuscript/chapters/chXXX/outlines/` 和 `manuscript/chapters/chXXX/proses/` 目录
2. **强制执行「写之前必须先读」清单（第 1-10 项全部完成），未读完不得开始脑暴或写大纲**
3. **调用 `cw-brainstorming`** 进行章节脑暴和节拍捕捉，遵循其最小捕捉原则
4. 输出大纲保存到 `manuscript/chapters/chXXX/outlines/outline_v1.md`
5. 等待用户决策。用户如有修改意见，结合 **修改意见** 重复本步骤的 1.2→1.3→1.4（读清单→脑暴→输出大纲），基于上一版大纲生成新版本文件（`outline_v1.md` 保留不动，新版本保存为 `outline_v2.md`），重复此循环直到用户批准（`outline_v1.md` → ... → `outline_vN.md`）
6. **未经用户明确批准，绝不进入正文阶段**

### 第二步：生成正文初稿

1. 确认用户已批准的大纲版本（`outline_vN.md`），后续正文基于该版本展开
2. **再次确保「写之前必须先读」清单（第 1-10 项全部完成）读入，未读完不得开始写正文初稿**
3. **调用 `cw-prose-writing`** 做风格发现和写作工艺指导，同时遵守上面的”本书风格红线”和”明确禁止”以 `outline_vN.md` 大纲基础 写正文初稿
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
4. **一次调用 `summary-updater`**，并明确把以下两个文件作为输入交给它：
   - 最新定稿章节正文：`manuscript/chapters/chXXX.md`
   - 与该定稿正文一一对应、且已获批准的评审稿：`manuscript/chapters/chXXX/proses/versionX-review.md`
5. `summary-updater` 按它自己的流程统一处理后续运行层更新，包括：
   - 更新 `summaries/rolling-summary.md`
   - 增量更新 `summaries/continuity-dashboard.md`
   - 追加或创建 `summaries/chapters_info.tsv`
   - 生成或更新连续性快照
6. `chapter-writer` 在这一步不直接改写 `planning/`。若本章定稿带来了新增事实、连续性状态变化或后续可能需要人工接入设定层的内容，先由 `summary-updater` 记录到 `summaries/`，后续再由人工决定是否写入稳定设定层。
