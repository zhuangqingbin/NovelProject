# Outline Cultivation Binding Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild `planning/story/outline.md` so the outline can schedule cultivation routes, visible growth, and cost exposure at both volume level and chapter level without changing the locked case spine.

**Architecture:** Keep the existing `outline.md` frame, preserve volume order and the current `45`-chapter structure for volume 1, then add one lightweight route-dispatch layer at the top, one `本卷修行承接` table per volume, one `本幕修行职责` block per volume-1 act, and one short `修行承接` line per volume-1 chapter. Every growth signal must stay aligned with `power-system.md` and the cultivated-role ledger in `planning/characters/`.

**Tech Stack:** Markdown, ripgrep, python3, git

---

### Task 1: Rebuild The Top-Level Outline Rule Layer

**Files:**
- Modify: `planning/story/outline.md`
- Reference: `docs/superpowers/specs/2026-04-13-outline-cultivation-binding-design.md`
- Reference: `planning/systems/power-system.md`
- Reference: `planning/characters/CAST_INDEX.md`

- [ ] **Step 1: Confirm the current top-level sections before editing**

Run:

```bash
rg -n '^### 全书三条展示脉络|^### 卷级改稿原则|^### 每卷必配爽点组件|^### 核卷修表现统一规则|^### 归真炁感官统一' planning/story/outline.md
```

Expected: all five headings exist and there is not yet a dedicated top-level section for outline-level cultivation dispatch.

- [ ] **Step 2: Rewrite `全书三条展示脉络` so the cultivation line stops promising “every volume fully shows every route”**

Replace the current third bullet with this exact version:

```md
3. **修行脉络**
主线始终沿着"痕 → 名 → 判 → 脉 → 州 → 天"走。大纲层不再要求每卷把五条修路全部写满，而改成“每卷主推 2–3 条，跨两卷轮显齐全”。卷级要明确：这一卷谁承担哪条路，哪里显主场，哪里露代价，哪里让不同修路在同一件事上撞出差异。
```

- [ ] **Step 3: Tighten `卷级改稿原则` so cases, routes, and roles are scheduled together**

Append these two bullets to the existing section:

```md
- 大纲不能只写“这一卷展示哪条修路”，必须同时写清“由谁承担、在哪个场面显形、代价在哪一章外露”。
- 同一场关键戏尽量同时承担三层任务：案子推进、角色站位变化、修路差异显形；不要把修行展示拆成独立说明段。
```

- [ ] **Step 4: Tighten `每卷必配爽点组件` with route-collision and growth-cost rules**

Append these two bullets to the existing section:

```md
- **修路对撞至少两次。** 每卷至少安排 2 次“不同修路处理同一件事”的正面对撞，例如卷修保卷、刀修护人、官修压案、旧祭回契在同一节点各显主场与短板。
- **成长必须贴代价。** 任何可见成长都尽量在近章同步外露代价、风险或站位后果；不能只给高光，把代价拖到很后面。
```

- [ ] **Step 5: Add a new top-level section `### 大纲修行承接规则` after `每卷必配爽点组件`**

Insert this exact section:

```md
### 大纲修行承接规则

- 每卷至少有一条主推修路和一条次主推修路，其余修路按稳定样本、影子样本或后果回响克制出场。
- 卷级修行展示优先由 `planning/characters/` 已锁角色承担，不临场发明新承接者。
- 卷一到终卷统一新增 `### 本卷修行承接`，只回答：谁承担、谁推进、谁露代价，不重复体系母规则。
- 卷一逐章统一补 `修行承接`，关键章再补 `代价显形`；字段只写一句，不把逐章大纲写成第二份体系文档。
- 卷级表里的 `状态` 优先沿用角色卡层的 `稳定样本 / 可见推进`；只有卷级调度确实需要时，才允许使用 `影子样本 / 后果回响 / 终局落位`，且这些词只留在大纲层，不回写角色索引。
```

- [ ] **Step 6: Verify the top-level rule layer landed cleanly**

Run:

```bash
rg -n '^### 大纲修行承接规则|跨两卷轮显齐全|修路对撞至少两次|成长必须贴代价|由谁承担、在哪个场面显形、代价在哪一章外露' planning/story/outline.md
```

Expected: the new dispatch section exists, the old “every volume fully show every route” phrasing is gone from the top-level cultivation bullet, and the new rule phrases are present exactly once.

- [ ] **Step 7: Commit**

```bash
git add planning/story/outline.md
git commit -m "docs: add outline cultivation dispatch rules"
```

### Task 2: Add `本卷修行承接` Tables For Volumes 1–3

**Files:**
- Modify: `planning/story/outline.md`
- Reference: `docs/superpowers/specs/2026-04-13-outline-cultivation-binding-design.md`
- Reference: `planning/characters/CAST_INDEX.md`
- Reference: `planning/characters/main_roles/宁无咎.md`
- Reference: `planning/characters/main_roles/卫听雪.md`
- Reference: `planning/characters/main_roles/裴观澜.md`
- Reference: `planning/characters/main_roles/谢停舟.md`
- Reference: `planning/characters/recurring_roles/楼鉴秋.md`
- Reference: `planning/characters/recurring_roles/桑见月.md`
- Reference: `planning/characters/anchor_roles/卫照野.md`
- Reference: `planning/characters/volume_roles/vol01/陶慎行.md`
- Reference: `planning/characters/volume_roles/vol01/陆承策.md`
- Reference: `planning/characters/volume_roles/vol01/韩小镰.md`
- Reference: `planning/characters/volume_roles/vol01/沈槐公.md`

- [ ] **Step 1: Insert the exact volume-1 cultivation table after `关键登场人物`**

Insert this block between `### 关键登场人物` and `### 卷一对手结构（三张脸）`:

```md
### 本卷修行承接

| 修路 | 承担角色 | 状态 | 本卷任务 |
|------|----------|------|----------|
| 核卷修 | 宁无咎 | 可见推进 | 做实 `见痕 → 识伪 → 追因`，但不越到 `还名` 或 `驳判` |
| 执刀战修 | 卫听雪 / 谢停舟 / 韩小镰 | 可见推进 / 稳定样本 / 可见推进 | 写清“会斩”和“会护”的层次差异，把护人、护证、护退路第一次连到一起 |
| 法统官修 | 裴观澜 / 陶慎行 / 陆承策 | 可见推进 / 稳定样本 / 稳定样本 | 写清“留门缓压”和“合法压死”是同一路的两张脸 |
| 旧神祭脉修 | 沈槐公 | 可见推进 | 让旧契第一次以活样本方式在现场回应 |
| 仙门灵修 | 宗门外门、水脉争夺方 | 影子样本 | 只负责说明资源线在场，不强立正式活体成长样本 |

- **必打对撞**：宁无咎“先保卷证”对卫听雪“先保活口”；裴观澜“留门缓压”对陶慎行 / 陆承策“合法压死”；谢停舟成熟定场对韩小镰年轻护证判断。
- **必露代价**：宁无咎伤神伤骨与冷选择余痛，卫听雪护道判断压力，裴观澜掉印掉信任，沈槐公离场掉层，韩小镰护证断前程。
```

- [ ] **Step 2: Insert the exact volume-2 cultivation table after `关键登场人物`**

Insert this block between `### 关键登场人物` and `### 本卷展示主轴` in volume 2:

```md
### 本卷修行承接

| 修路 | 承担角色 | 状态 | 本卷任务 |
|------|----------|------|----------|
| 核卷修 | 宁无咎 | 可见推进 | 做实 `辨名 → 归籍 → 还名` 的卷级递进 |
| 执刀战修 | 卫听雪 / 卫照野（旧案样本） | 稳定样本 | 让战修功簿裂痕开始咬回自己人，不抢卷修主戏 |
| 法统官修 | 齐仲元 / 州矿监体系 | 稳定样本 | 写清程序派法统如何守程序，也如何替恶挡水 |
| 旧神祭脉修 | 矿区残旧契 / 灰回响 | 影子样本 | 只保留旧契残根与资源冲突，不主推成长 |
| 仙门灵修 | 楼鉴秋 | 稳定样本 | 第一次给出正式活体仙门样本，立住资源闭环、本命体系和矿场主场逻辑 |

- **必打对撞**：宁无咎“把祟名拉回人名”对楼鉴秋“先稳矿场”；程序派法统的封井节奏对卫听雪的护证动作。
- **必露代价**：还名冲击、楼鉴秋资源闭环代价、战修旧功裂痕、程序守错时的法统反咬。
```

- [ ] **Step 3: Insert the exact volume-3 cultivation table after `关键登场人物`**

Insert this block between `### 关键登场人物` and `### 本卷展示主轴` in volume 3:

```md
### 本卷修行承接

| 修路 | 承担角色 | 状态 | 本卷任务 |
|------|----------|------|----------|
| 核卷修 | 宁无咎 | 可见推进 | 做实 `驳卷 → 待核` 的公开卷场递进，但不提前写成 `改判` |
| 执刀战修 | 卫听雪 / 谢停舟 | 可见推进 / 稳定样本 | 让“刀该不该先落”成为价值冲突，而不只是打法差异 |
| 法统官修 | 封山使 / 州府附妖流程 | 稳定样本 | 写清附妖名册和功簿如何制造合法战功 |
| 旧神祭脉修 | 桑见月 | 可见推进 | 让守山、断契、守土回涨真正成立 |
| 仙门灵修 | 太玄山外门活样本 / 量脉体系 | 稳定样本 | 写出仙门在山场和勘界上的主场优势与受损代价 |

- **必打对撞**：宁无咎公开驳卷对封山法统；卫听雪的结果派对桑见月的守土逻辑；仙门清山对旧契认主。
- **必露代价**：卫听雪越线逼口的伦理代价，桑见月离山掉层风险，仙门山场 / 资源受损，宁无咎公开撬结论后的反压。
```

- [ ] **Step 4: Rewrite the `修行脉络` bullet inside `本卷展示主轴` for volumes 1–3 so it directly matches the new tables**

Replace the existing route-summary bullet in each volume’s `本卷展示主轴` with these exact bullets:

```md
- **修行脉络**：卷一主推核卷修、执刀战修、法统官修、旧神祭脉修四条在案场里的第一次正面碰撞。宁无咎做实 `见痕 → 识伪 → 追因`，卫听雪、韩小镰、谢停舟把“会斩 / 会护”的差异拉开，裴观澜、陶慎行、陆承策把“留门 / 压死”的法统两张脸分开，沈槐公则把旧祭从遗迹回响拉成活样本。仙门灵修本卷只保留资源争夺方影子，不强立正式活体成长。
- **修行脉络**：卷二主推 `辨名 → 归籍 → 还名`，让宁无咎第一次把“被写成祟”的人暂时拉回“人”。同时正式补出楼鉴秋这条仙门灵修活样本，立住资源闭环、本命体系和矿场主场；程序派法统、战修旧功裂痕、矿区残旧契都只承担对照和反压，不抢卷修主戏。
- **修行脉络**：卷三主推公开卷场里的 `驳卷 → 待核`，同时把桑见月这条旧神祭脉修成长样本做实。执刀战修、附妖法统、仙门清山三条路必须围绕同一件事撞出差异：谁在护人，谁在清山，谁在拿功簿和名册制造合法性。
```

- [ ] **Step 5: Verify volumes 1–3 now have aligned cultivation tables and route summaries**

Run:

```bash
python3 - <<'PY'
from pathlib import Path
text = Path('planning/story/outline.md').read_text()
for title in ['## 第一卷：河妖卷（南沅州）','## 第二卷：尸祟卷（西陵州）','## 第三卷：猎狐卷（东衡州）']:
    start = text.index(title)
    end = text.find('\n## ', start + 1)
    chunk = text[start:end]
    print(title, chunk.count('### 本卷修行承接'), chunk.count('**必打对撞**'), chunk.count('**必露代价**'))
PY
```

Expected:

```text
## 第一卷：河妖卷（南沅州） 1 1 1
## 第二卷：尸祟卷（西陵州） 1 1 1
## 第三卷：猎狐卷（东衡州） 1 1 1
```

- [ ] **Step 6: Commit**

```bash
git add planning/story/outline.md
git commit -m "docs: add cultivation tables for volumes 1-3"
```

### Task 3: Add `本卷修行承接` Tables For Volumes 4–终卷

**Files:**
- Modify: `planning/story/outline.md`
- Reference: `docs/superpowers/specs/2026-04-13-outline-cultivation-binding-design.md`
- Reference: `planning/characters/CAST_INDEX.md`
- Reference: `planning/characters/main_roles/裴观澜.md`
- Reference: `planning/characters/recurring_roles/姬明徽.md`
- Reference: `planning/characters/recurring_roles/沈陵川.md`
- Reference: `planning/characters/recurring_roles/齐仲元.md`
- Reference: `planning/characters/recurring_roles/孟停声.md`
- Reference: `planning/characters/recurring_roles/楼鉴秋.md`
- Reference: `planning/characters/recurring_roles/桑见月.md`

- [ ] **Step 1: Insert the exact volume-4 cultivation table after `关键登场人物`**

Insert this block between `### 关键登场人物` and `### 本卷展示主轴` in volume 4:

```md
### 本卷修行承接

| 修路 | 承担角色 | 状态 | 本卷任务 |
|------|----------|------|----------|
| 核卷修 | 宁无咎 | 可见推进 | 做实 `改判` 的条件和代价，不把高层改判写成无成本权柄 |
| 执刀战修 | 卫听雪 / 谢停舟 | 稳定样本 | 让刀在神都主场显得更受限、更危险 |
| 法统官修 | 裴观澜 / 姬明徽 / 沈陵川 / 齐仲元 | 可见推进 / 稳定样本 | 把法统官修内部的四张脸彻底拉开 |
| 旧神祭脉修 | 前卷回响 | 后果回响 | 只保留改契后的后果，不主推新成长 |
| 仙门灵修 | 宗门与神都资源接口 | 稳定样本 | 只承担资源和命册秩序的接缝压力 |

- **必打对撞**：宁无咎改判对神都命册法统；裴观澜留门对沈陵川收权；姬明徽体面收容对齐仲元程序闸门。
- **必露代价**：改判反压、裴观澜失印失位、神都法统的体面裂缝、刀在命册场中的受限感。
```

- [ ] **Step 2: Insert the exact volume-5 cultivation table after `关键登场人物`**

Insert this block between `### 关键登场人物` and `### 本卷主战场` in volume 5:

```md
### 本卷修行承接

| 修路 | 承担角色 | 状态 | 本卷任务 |
|------|----------|------|----------|
| 核卷修 | 宁无咎 / 孟停声 | 可见推进 / 极端样本 | 同时立住“能追回”与“只会掀桌”的区别 |
| 执刀战修 | 卫听雪 / 谢停舟 | 稳定样本 | 在多州乱局里承担护人和断后，不抢定义权 |
| 法统官修 | 沈陵川 | 稳定样本 | 立住“先统一，后回签”的完整逻辑 |
| 旧神祭脉修 | 桑见月 | 可见推进 | 守土回涨与断祭掉层都要兑现一次 |
| 仙门灵修 | 楼鉴秋或同层资源修样本 | 后果回响 | 让“归属被改写后，本命体系受创”落到实景 |

- **必打对撞**：宁无咎“先把归属签回来”对沈陵川“先统一卷权”；孟停声裂卷极端路对桑见月守土路；旧神回签对仙门资源闭环。
- **必露代价**：借脉反噬、守土掉层、仙门本命体系受创、裂卷反噬的现实代价。
```

- [ ] **Step 3: Insert the exact volume-6 cultivation table after `关键登场人物`**

Insert this block between `### 关键登场人物` and `### 本卷展示主轴` in volume 6:

```md
### 本卷修行承接

| 修路 | 承担角色 | 状态 | 本卷任务 |
|------|----------|------|----------|
| 核卷修 | 宁无咎 | 可见推进 | 从单卷驳案抬到数州卷序联动 |
| 执刀战修 | 谢停舟 / 卫听雪 | 代价兑现 | 旧功裂口、护人代价在总爆发里兑现 |
| 法统官修 | 裴观澜 / 齐仲元 / 沈陵川 | 可见推进 / 稳定样本 | 立住留火、定状态、统一卷权三种高阶差异 |
| 旧神祭脉修 | 前卷回响 | 后果回响 | 保留旧契回响对总战场的影响，不额外抢戏 |
| 仙门灵修 | 宗门阵营 | 稳定样本 | 承担宗门在总爆发中的资源诉求和站位变化 |

- **必打对撞**：宁无咎数州卷序联动对沈陵川总册统一；裴观澜留火对齐仲元定状态；谢停舟断旧功对卫听雪护人到底。
- **必露代价**：覆卷、州判、代判的反压，战修旧功裂口，法统高位掉印与立场割裂。
```

- [ ] **Step 4: Insert the exact terminal cultivation table after `关键落位`**

Insert this block between `### 关键落位` and `### 本卷展示主轴` in the terminal volume:

```md
### 本卷修行承接

| 修路 | 承担角色 | 状态 | 本卷任务 |
|------|----------|------|----------|
| 核卷修 | 宁无咎 / 孟停声 | 终局对撞 | 区分“重定天规”和“砸烂旧盘” |
| 执刀战修 | 卫听雪 / 谢停舟 | 终局落位 | 回答刀最后是护什么、断什么 |
| 法统官修 | 沈陵川 / 裴观澜 / 齐仲元 / 姬明徽 | 终局对撞 | 回答法统该保留哪些、改掉哪些 |
| 旧神祭脉修 | 桑见月 | 终局落位 | 回答真相是否交出、故土是否交进新法 |
| 仙门灵修 | 宗门代表样本 | 终局落位 | 回答资源闭环如何被新秩序限制 |

- **必打对撞**：宁无咎、沈陵川、孟停声三条终局路线正面对撞；战修、法统、旧祭、仙门的最终站位都必须回到“谁有资格把人写成妖”。
- **必露代价**：终卷不再写单一路升阶，而是写每条路为了自己那套答案要交什么账。
```

- [ ] **Step 5: Rewrite the `修行脉络` bullet inside `本卷展示主轴` for volumes 4–终卷**

Replace the existing route-summary bullet in each volume’s `本卷展示主轴` with these exact bullets:

```md
- **修行脉络**：卷四主推神都命册场里的 `改判`，同时把裴观澜、姬明徽、沈陵川、齐仲元这四张法统官修的脸彻底拉开。执刀战修在神都主场必须显得更受限、更危险；旧神祭脉修和仙门灵修只保留后果和接口，不抢神都主戏。
- **修行脉络**：卷五主推 `追脉 → 借脉 → 回签`，同时兑现旧神祭脉修和仙门灵修的代价面。宁无咎、孟停声、沈陵川三条处理归属与卷权的路线要真正分家，不再只靠立场对白区分。
- **修行脉络**：卷六主推 `覆卷 → 州判 → 代判`，把高阶核卷修与高阶法统官修的差异写透。战修和旧祭不再承担新增长，而承担前面几卷积累下来的代价兑现和站位决断。
- **修行脉络**：终卷不再主推单一路升阶，而是回收所有修路的最终答案。合道不是更大的术法，而是更高层的定义权；每条路都必须回答自己到底在护什么、愿意舍什么。
```

- [ ] **Step 6: Verify volumes 4–终卷 now have aligned cultivation tables and route summaries**

Run:

```bash
python3 - <<'PY'
from pathlib import Path
text = Path('planning/story/outline.md').read_text()
for title in ['## 第四卷：婴灵卷（中州·神都）','## 第五卷：旧神卷（横跨多州）','## 第六卷：焚卷卷（中州总爆发）','## 终卷：改天卷（九州重定）']:
    start = text.index(title)
    end = text.find('\n## ', start + 1)
    if end == -1:
        end = len(text)
    chunk = text[start:end]
    print(title, chunk.count('### 本卷修行承接'), chunk.count('**必打对撞**'), chunk.count('**必露代价**'))
PY
```

Expected:

```text
## 第四卷：婴灵卷（中州·神都） 1 1 1
## 第五卷：旧神卷（横跨多州） 1 1 1
## 第六卷：焚卷卷（中州总爆发） 1 1 1
## 终卷：改天卷（九州重定） 1 1 1
```

- [ ] **Step 7: Commit**

```bash
git add planning/story/outline.md
git commit -m "docs: add cultivation tables for late volumes"
```

### Task 4: Add Act Duties And Chapter Anchors For Volume 1 Acts 1–2

**Files:**
- Modify: `planning/story/outline.md`
- Reference: `docs/superpowers/specs/2026-04-13-outline-cultivation-binding-design.md`
- Reference: `planning/systems/power-system.md`
- Reference: `planning/characters/main_roles/宁无咎.md`
- Reference: `planning/characters/main_roles/卫听雪.md`
- Reference: `planning/characters/volume_roles/vol01/陶慎行.md`

- [ ] **Step 1: Insert `本幕修行职责` blocks for acts 1 and 2**

Insert the following block under `#### 第一幕：活人进册（1–6 章）` and before `**本幕任务**`:

```md
**本幕修行职责**
- 核卷修：宁无咎先立住 `见痕`，不急着提前写 `识伪` 和 `追因`。
- 法统官修：地方册房主簿先承担地方流程脸，把“按流程写死人”的味道立起来，为陶慎行接州级压力蓄势。
- 执刀战修：卫听雪以结果派动作入场，先写“先抢人”，不先讲体系定义。
- 旧神祭脉修 / 仙门灵修：本幕都不正式立样本，只留旧祭缺口与资源争夺的影子。
- 代价重点：宁无咎“先保卷证”的冷选择阴影必须从第一幕开始埋。
```

Insert the following block under `#### 第二幕：三县失踪（7–12 章）` and before `**本幕任务**`:

```md
**本幕修行职责**
- 核卷修：宁无咎把 `见痕` 稳住，并开始逼近 `识伪`。
- 法统官修：地方封卷、并档、期限压力继续加码，让法统压案从熟手味道走向完整流程脸。
- 执刀战修：卫听雪继续承担行动侧样本，但要把“抢人”和“保卷”冲突写得更具体。
- 旧神祭脉修 / 仙门灵修：仍不正式立样本，只让旧祭缺口和资源线继续逼近。
- 代价重点：活口断、封卷逼近、宁无咎的冷判断第一次真伤到旁人。
```

- [ ] **Step 2: Add exact `修行承接` and `代价显形` lines to chapters 1–6**

Add the following bullets inside the matching chapter entries:

```md
第 1 章：- **修行承接**：宁无咎第一次用核卷修的卷场敏感卡住落笔，先立“见痕”不是看幻象，而是能从流程裂口看出这笔不能落。
第 2 章：- **修行承接**：宁无咎把“见痕”落到边册 / 副册 / 残册对照上，第一次从纸面看出删名不是疏漏。
第 3 章：- **修行承接**：核卷修继续沿删改笔法和统一卷式稳住“见痕”；地方流程脸开始显出上头模板痕迹。
第 4 章：- **修行承接**：卫听雪以执刀战修的结果派动作入场，先抢活口后亮令，让“先保人”第一次压过“先讲流程”。
第 5 章：- **修行承接**：宁无咎用核卷修的“见痕”坐实“印先到、人后补”，第一次摸到更高层错判影子。
第 6 章：- **修行承接**：宁无咎继续沿三县统一口径逼近“识伪”，卫听雪则承担行动侧压场样本。
```

Placement rule: insert `修行承接` after `- **体系展示**：` and before `- **术语控制**：`.

- [ ] **Step 3: Add exact `修行承接` and `代价显形` lines to chapters 7–12**

Add the following bullets inside the matching chapter entries:

```md
第 7 章：- **修行承接**：缺名册把核卷修从“看出不对”往“识别哪一层被删改”推进，人名链开始和修行并线。
第 8 章：- **修行承接**：卫听雪用执刀战修先护下能开口的活证，让刀路的主场第一次和卷路并线。
第 9 章：- **修行承接**：阿满作为普通人活证把“卷上先死人”坐实，宁无咎仍把护证理由压在“活证不能丢”的卷场逻辑上。
第 10 章：- **修行承接**：宁无咎第一次正面卡住封卷流程，让核卷修与地方压案法统在同一件事上硬碰。
第 10 章：- **代价显形**：他继续把“先保卷证”放在第一位，这种冷判断开始真实伤到旁人。
第 11 章：- **修行承接**：本章不推具体境界，重点让灰路买命与流程压案连成一条吃人链，给后面的州级法统脸蓄压。
第 12 章：- **修行承接**：卫听雪和宁无咎在灭口压力前仍处理不同：一个先追人，一个先护痕，卷一冷选择的旧伤在这里第一次落地。
第 12 章：- **代价显形**：宁无咎没能两头都保住，卫听雪第一次把他的“对”记成了“冷”。
```

Placement rule: keep `修行承接` after `体系展示`; keep `代价显形` immediately after `修行承接`.

- [ ] **Step 4: Verify acts 1–2 now have act duties and chapter anchors**

Run:

```bash
python3 - <<'PY'
from pathlib import Path
text = Path('planning/story/outline.md').read_text()
start = text.index('#### 第一幕：活人进册（1–6 章）')
end = text.index('#### 第三幕：旧祭断层（13–18 章）')
chunk = text[start:end]
print('act_blocks', chunk.count('**本幕修行职责**'))
print('cultivation_lines', chunk.count('**修行承接**'))
print('cost_lines', chunk.count('**代价显形**'))
PY
```

Expected:

```text
act_blocks 2
cultivation_lines 12
cost_lines 2
```

- [ ] **Step 5: Commit**

```bash
git add planning/story/outline.md
git commit -m "docs: bind cultivation to volume 1 acts 1-2"
```

### Task 5: Add Act Duties And Chapter Anchors For Volume 1 Acts 3–4

**Files:**
- Modify: `planning/story/outline.md`
- Reference: `docs/superpowers/specs/2026-04-13-outline-cultivation-binding-design.md`
- Reference: `planning/systems/power-system.md`
- Reference: `planning/characters/volume_roles/vol01/沈槐公.md`
- Reference: `planning/characters/main_roles/卫听雪.md`
- Reference: `planning/characters/main_roles/宁无咎.md`

- [ ] **Step 1: Insert `本幕修行职责` blocks for acts 3 and 4**

Insert the following block under `#### 第三幕：旧祭断层（13–18 章）`:

```md
**本幕修行职责**
- 核卷修：宁无咎从“看得出不对”推进到“能区分伪痕类别”，但还不提前写出 `追因`。
- 旧神祭脉修：沈槐公必须在这一幕把旧祭从遗迹回响拉成活样本。
- 执刀战修：卫听雪继续承担行动压力，但不能抢掉旧祭首次活样本。
- 法统官修：仍主要作为封卷和上头口径的反压存在。
- 代价重点：逼口的伦理压力、旧祠残碑的主场限制、旧祭样本的掉层风险。
```

Insert the following block under `#### 第四幕：妖案之下是改河（19–24 章）`:

```md
**本幕修行职责**
- 核卷修：宁无咎继续逼近 `识伪 → 追因` 所需三锚。
- 法统官修：州级压案脸开始完整接上，陆承策和提前批印的流程压力正式抬头。
- 执刀战修：继续承担乱场行动样本，但不抢卷场定义权。
- 旧神祭脉修：旧祭样本继续替卷路抬证，不额外扩成万能引路人。
- 代价重点：更高层印记显影后，所有人站位都开始收紧。
```

- [ ] **Step 2: Add exact `修行承接` and `代价显形` lines to chapters 13–18**

Add the following bullets inside the matching chapter entries:

```md
第 13 章：- **修行承接**：先把旧祭 / 旧碑 / 祭地写成实物现场，旧神祭脉修从遗迹气味开始预热。
第 14 章：- **修行承接**：宁无咎通过三县旧录与统一口径互证继续稳住“识伪”，让旧祭现场和流程口径开始打架。
第 15 章：- **修行承接**：水下符饵让核卷修第一次明确区分真妖痕、伪妖痕和人造祭痕，卷一路线从见痕正式逼近识伪。
第 16 章：- **修行承接**：卫听雪继续承担行动压场，灰路与河帮则把“会动手的人”从背景拖到台前。
第 17 章：- **修行承接**：卫听雪的结果派开始越线，执刀战修的强项和风险第一次写成同一个动作。
第 17 章：- **代价显形**：逼口越近答案，刀路的伦理代价就越先咬回她自己。
第 18 章：- **修行承接**：沈槐公正式把旧神祭脉修从遗迹回响拉成活样本，旧契回应第一次能在现场替案子说话。
第 18 章：- **代价显形**：离开旧祠和断碑后，他的回应能力立刻发虚，旧祭样本的主场短板要同步露出。
```

- [ ] **Step 3: Add exact `修行承接` lines to chapters 19–24**

Add the following bullets inside the matching chapter entries:

```md
第 19 章：- **修行承接**：借名挂册把人名链、旧契线和法统写死线重新绞在一起，旧神与卷路开始围着同一批名字转。
第 20 章：- **修行承接**：本章不推境界，重点让灰路转运把“人被写死后还能继续被运用”这条资源线坐实。
第 21 章：- **修行承接**：宁承砚残页把核卷修收益重新钉回父案，使宁无咎的修路继续留在总母案内部。
第 22 章：- **修行承接**：河仓夜斗必须写成卷路、刀路同时处理一件事：卫听雪抢人，宁无咎护卷，方法冲突继续加深。
第 23 章：- **修行承接**：河魃初现要让宁无咎把“真妖”与“人借妖做案”分开，识伪能力在怪力场面里也站得住。
第 24 章：- **修行承接**：提前批印初露时，州级法统压案脸正式接上，陆承策和更高层流程的影子都要开始压人。
```

- [ ] **Step 4: Verify acts 3–4 now have act duties and chapter anchors**

Run:

```bash
python3 - <<'PY'
from pathlib import Path
text = Path('planning/story/outline.md').read_text()
start = text.index('#### 第三幕：旧祭断层（13–18 章）')
end = text.index('#### 第五幕：多方压案（25–30 章）')
chunk = text[start:end]
print('act_blocks', chunk.count('**本幕修行职责**'))
print('cultivation_lines', chunk.count('**修行承接**'))
print('cost_lines', chunk.count('**代价显形**'))
PY
```

Expected:

```text
act_blocks 2
cultivation_lines 12
cost_lines 2
```

- [ ] **Step 5: Commit**

```bash
git add planning/story/outline.md
git commit -m "docs: bind cultivation to volume 1 acts 3-4"
```

### Task 6: Add Act Duties And Chapter Anchors For Volume 1 Acts 5–6

**Files:**
- Modify: `planning/story/outline.md`
- Reference: `docs/superpowers/specs/2026-04-13-outline-cultivation-binding-design.md`
- Reference: `planning/characters/main_roles/谢停舟.md`
- Reference: `planning/characters/main_roles/裴观澜.md`
- Reference: `planning/characters/volume_roles/vol01/韩小镰.md`
- Reference: `planning/characters/volume_roles/vol01/沈槐公.md`

- [ ] **Step 1: Insert `本幕修行职责` blocks for acts 5 and 6**

Insert the following block under `#### 第五幕：多方压案（25–30 章）`:

```md
**本幕修行职责**
- 执刀战修：韩小镰正式接入年轻样本线，谢停舟作为成熟稳定样本出场。
- 法统官修：裴观澜开始从“火种存在”转成“留门缓压”的可见推进。
- 核卷修：宁无咎继续积累三锚与证链，不抢掉战修和法统的第一次正面对撞。
- 旧神祭脉修：沈槐公继续承担“能回应，但离场就掉层”的脆弱面。
- 代价重点：留门就掉印权、护证就断前程、旧祭离场就发虚。
```

Insert the following block under `#### 第六幕：三锚齐全（31–36 章）`:

```md
**本幕修行职责**
- 核卷修：宁无咎在这一幕完成 `追因` 的前提搭建，但绝不提前越境。
- 旧神祭脉修：沈槐公和旧祠、断碑、三锚形成一次真正协同。
- 法统官修 / 执刀战修：都要围着“准不准继续追”发生对撞，不再只是背景站位。
- 代价重点：三锚齐全不是纯爽点，返流压力必须先前压。
- 仙门灵修：仍只保留资源争夺回响，不正式抢主场。
```

- [ ] **Step 2: Add exact `修行承接` and `代价显形` lines to chapters 25–30**

Add the following bullets inside the matching chapter entries:

```md
第 25 章：- **修行承接**：韩小镰入场，执刀战修的年轻样本先立在“信流程、想立功”的起点上。
第 26 章：- **修行承接**：谢停舟到场即承担成熟执刀稳定样本，让读者先看见“会定场”的另一种刀。
第 27 章：- **修行承接**：“一刀和一页纸”必须成为执刀与核卷正面对撞的第一场：一边求快定场，一边求慢留证。
第 28 章：- **修行承接**：顾晚渡副档先把“留卷不落死”的灰色地带摆出来，为裴观澜的法统留门蓄力。
第 29 章：- **修行承接**：裴观澜在这里第一次把“留火副卷”做成可见推进：不是纯帮主角，而是主动替流程留一道不肯落死的缝。
第 29 章：- **代价显形**：留门越实，裴观澜后面要掉的印权、位次和司内信任就越不能省。
第 30 章：- **修行承接**：沈槐公再出场时要承担旧神样本的脆弱面：旧祭能回应，但离场就会掉层。
第 30 章：- **代价显形**：旧祠沉水后，祭脉回应明显发虚，旧神修不能写成离开主场也一样强。
```

- [ ] **Step 3: Add exact `修行承接` and `代价显形` lines to chapters 31–36**

Add the following bullets inside the matching chapter entries:

```md
第 31 章：- **修行承接**：河泥有声把三锚之一真正写活，宁无咎开始从识伪逼近追因的前提。
第 32 章：- **修行承接**：水祭容器把旧祭、人名和河案主谋真正锁到一起，旧神样本继续替卷路抬证。
第 33 章：- **修行承接**：周晚笙旧线让被改名、借名活着的人先露一角，给后卷“还名”打底。
第 34 章：- **修行承接**：指骨归位把三锚推进到关键节点，宁无咎的核卷修开始具备逼残影的条件。
第 35 章：- **修行承接**：“妖不该在这里”要写成识伪能力对场域和因果的判断，不是单纯更懂妖。
第 36 章：- **修行承接**：三锚齐全只负责把追因条件做实，不得偷写成已经越到下一境。
第 36 章：- **代价显形**：三锚齐全后返流压力前压，宁无咎要先出现伤神伤骨的前兆。
```

- [ ] **Step 4: Verify acts 5–6 now have act duties and chapter anchors**

Run:

```bash
python3 - <<'PY'
from pathlib import Path
text = Path('planning/story/outline.md').read_text()
start = text.index('#### 第五幕：多方压案（25–30 章）')
end = text.index('#### 第七幕：公开驳卷（37–42 章）')
chunk = text[start:end]
print('act_blocks', chunk.count('**本幕修行职责**'))
print('cultivation_lines', chunk.count('**修行承接**'))
print('cost_lines', chunk.count('**代价显形**'))
PY
```

Expected:

```text
act_blocks 2
cultivation_lines 12
cost_lines 3
```

- [ ] **Step 5: Commit**

```bash
git add planning/story/outline.md
git commit -m "docs: bind cultivation to volume 1 acts 5-6"
```

### Task 7: Add Act Duties And Chapter Anchors For Volume 1 Acts 7–8, Then Run Final Consistency Checks

**Files:**
- Modify: `planning/story/outline.md`
- Reference: `docs/superpowers/specs/2026-04-13-outline-cultivation-binding-design.md`
- Reference: `planning/systems/power-system.md`
- Reference: `planning/characters/CAST_INDEX.md`
- Reference: `planning/characters/main_roles/宁无咎.md`
- Reference: `planning/characters/main_roles/卫听雪.md`
- Reference: `planning/characters/main_roles/裴观澜.md`
- Reference: `planning/characters/main_roles/谢停舟.md`

- [ ] **Step 1: Insert `本幕修行职责` blocks for acts 7 and 8**

Insert the following block under `#### 第七幕：公开驳卷（37–42 章）`:

```md
**本幕修行职责**
- 核卷修：公开卷场高潮只能写成卷一层级的卷场胜利，不得偷写成 `金丹·驳判`。
- 执刀战修：卫听雪、韩小镰把“护人 / 护证 / 护退路”的推进真正做实，谢停舟则承担“刀也会停”的成熟样本。
- 法统官修：裴观澜在这一幕完成“留门”和“掉印权”必须并线。
- 旧神祭脉修：只保留旧契回响对公开驳卷的支撑，不再额外扩样本。
- 代价重点：战修旧功裂缝、法统失印、卷场反压都要在高潮近章外露。
```

Insert the following block under `#### 第八幕：待核返流（43–45 章）`:

```md
**本幕修行职责**
- 核卷修：宁无咎只完成卷一应得的返流和炼气层抬升，收益必须重新钉回总母案。
- 执刀战修 / 法统官修：不再推新成长，重点承接高潮后的站位后果。
- 旧神祭脉修 / 仙门灵修：只保留余波，不另开新样本。
- 代价重点：返流不是奖励，必须写成冷、涩、旧纸灰、伤神伤骨和心魔上顶。
```

- [ ] **Step 2: Add exact `修行承接` and `代价显形` lines to chapters 37–45**

Add the following bullets inside the matching chapter entries:

```md
第 37 章：- **修行承接**：河魃开口是旧祭与核卷合力逼真相现身，不是给主角加一段新术法。
第 38 章：- **修行承接**：州府翻脸时，陆承策和整条州级法统压案线必须一起压上来。
第 39 章：- **修行承接**：卫听雪护人、韩小镰护证，要把执刀线的可见推进落在“护人 / 护证 / 护退路”而不是更能打。
第 39 章：- **代价显形**：韩小镰一旦站到护证这边，断前程甚至断命的代价就要当场出现。
第 40 章：- **修行承接**：谢停舟试探要立住成熟执刀样本的裂口：刀会停，旧功会反咬。
第 40 章：- **代价显形**：停刀比出刀更重，谢停舟的旧功裂缝必须第一次让人看见重量。
第 41 章：- **修行承接**：裴观澜留门要把法统可见推进和法统代价同时写出来，不能只剩聪明。
第 41 章：- **代价显形**：留门之后立刻伴随失印、失位或司内信任下坠的外露信号。
第 42 章：- **修行承接**：当众驳卷只写卷场胜利和公开打散假结论，不得把宁无咎提前写进“金丹·驳判”。
第 43 章：- **修行承接**：待核之门要写清这是卷一能拿到的最好结果：强开待核，不是高层改判。
第 44 章：- **修行承接**：归真返流要把卷一应得的核卷修收益和代价一起落地，统一写成冷、涩、旧纸灰、伤神伤骨。
第 44 章：- **代价显形**：返流不是奖励条，而是现实返流压身；宁无咎的心魔和身体代价都要同步显形。
第 45 章：- **修行承接**：旧水案尾页负责把卷一所有修行收益重新钉回父案与总母案，防止成长脱主线。
```

- [ ] **Step 3: Verify acts 7–8 now have act duties and chapter anchors**

Run:

```bash
python3 - <<'PY'
from pathlib import Path
text = Path('planning/story/outline.md').read_text()
start = text.index('#### 第七幕：公开驳卷（37–42 章）')
end = text.index('## 第二卷：尸祟卷（西陵州）')
chunk = text[start:end]
print('act_blocks', chunk.count('**本幕修行职责**'))
print('cultivation_lines', chunk.count('**修行承接**'))
print('cost_lines', chunk.count('**代价显形**'))
PY
```

Expected:

```text
act_blocks 2
cultivation_lines 9
cost_lines 4
```

- [ ] **Step 4: Run final full-file consistency checks against the spec, the system doc, and the character ledger**

Run:

```bash
python3 - <<'PY'
from pathlib import Path
text = Path('planning/story/outline.md').read_text()
print('volume_tables', text.count('### 本卷修行承接'))
print('act_blocks', text.count('**本幕修行职责**'))
print('chapter_cultivation_lines', text.count('**修行承接**'))
print('chapter_cost_lines', text.count('**代价显形**'))
PY
rg -n '金丹·驳判|每卷除了推进宁无咎的核卷修，也要顺带让读者看清|五条修路全部写满' planning/story/outline.md
rg -n '### 本卷修行承接|影子样本|后果回响|终局落位' planning/story/outline.md
```

Expected:

```text
volume_tables 7
act_blocks 8
chapter_cultivation_lines 45
chapter_cost_lines 11
```

And the `rg -n '金丹·驳判|每卷除了推进宁无咎的核卷修，也要顺带让读者看清|五条修路全部写满'` command should return no matches.

- [ ] **Step 5: Commit**

```bash
git add planning/story/outline.md
git commit -m "docs: bind cultivation across volume 1 outline"
```
