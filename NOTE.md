# 初始化一部小说
/Users/qingbin.zhuang/Personal/NovelProject/掌诏 下除了 剧情整理稿.md 材料1.md 材料2.md(这三份文件,这三份文件是新小说的材料) 其他都是之前小说的框架, 我现在要你详细读取这三份材料内容  然后去
  1. 去更新.codex/skills 注意chapter-writer的 输出规则 流程不要变 只有细节如果需要再微改
  2. 去更新planning下的对应内容md文件，如果本小说不需要的部分就删了，需要增加的自己增加
  3. summaries/longline-dashboard.md 是否需要保留，如果需要你也要更新新版本，summaries/rolling-summary.md直接新建一个空的
  4. AGENTS.md 和 CLAUDE.md 他们的框架不变，就修改对应小说的细节就可以


改完第一遍之后重新review下全部内容，然后再校对一遍

planning 下面除了outline的文件  都以outline为整个故事  去校准润色修改 让内容更好 用上可用的skill

# 自动化写作
开始从第1章开始写到第20章
1. 写完大纲直接确认
2. 进入正文草稿写作：如果正文草稿不能过审查，自动按照审查意见生成新的正文草稿，然后继续看能不能pass，最多5轮，如果还没pass就停止任务；如果正文草稿过了审查直接定稿
3. 然后先clear一下session，进入下一章的写作（重复第1第2步，直到写到最后一章）

# 章节回滚

## 背景

每章定稿时，`summary-updater` 会更新以下状态文件：
- `summaries/rolling-summary.md`：按章追加，每章一个独立段落
- `summaries/longline-dashboard.md`：覆盖式更新，只保留当前状态快照
- `planning/canon.md` § 十一：按章追加坐实事实

其中 `longline-dashboard.md` 是覆盖式的，无法通过"删掉某章段落"来回滚。因此 `summary-updater` 每次更新前会先把当前版本保存到 `summaries/longline-snapshots/after-chXXX.md`。

## 需要回滚的 4 个位置

| 文件 | 回滚方式 |
|------|---------|
| `summaries/rolling-summary.md` | 删掉目标章之后的所有 `## 第X章` 段落 |
| `summaries/longline-dashboard.md` | 用 `summaries/longline-snapshots/after-chXXX.md` 覆盖（XXX = 目标章号） |
| `planning/canon.md` § 十一 | 删掉目标章之后的所有 `### chXXX` 小节 |
| `manuscript/chapters/chXXX/` | 删掉目标章之后的章节目录 |

注意：`planning/characters.md` 和 `planning/procedure-map.md` 不在定稿自动更新链里（手动维护的规划文件），一般不需要回滚。

## 场景一：从某章截断重写（如删 ch015-ch020，从 ch015 重写）

这是简单场景，线性截断：

```bash
# 1. 还原 longline-dashboard 到 ch014 状态
cp summaries/longline-snapshots/after-ch014.md summaries/longline-dashboard.md

# 2. 编辑 rolling-summary.md，删掉 "## 第15章" 及之后的所有内容

# 3. 编辑 canon.md，删掉 "### ch015" 及之后的所有小节

# 4. 删除章节目录
rm -rf manuscript/chapters/ch015 manuscript/chapters/ch016 ... manuscript/chapters/ch020
```

四步操作，每步都是机械的。

## 场景二：重写中间某一章（如重写 ch010，保留 ch011-ch020）

这比场景一复杂得多，取决于改动幅度：

### 小改（情节走向不变，只改写法/节奏/细节）

1. 重写 ch010 正文（走 chapter-writer 流程）
2. 只更新 `rolling-summary.md` 中 ch010 的段落
3. 只更新 `canon.md` 中 `### ch010` 的小节
4. `longline-dashboard.md` 和后续章节基本不受影响

### 大改（ch010 的关键事实/情节走向变了）

后续章节是建立在旧 ch010 事实上写出来的，不可能只改 ch010 而后面不动。需要先评估影响范围：

1. 看 `canon.md` 中 `### ch010` 的坐实事实列表
2. 在 ch011-ch020 的 rolling-summary 段落和正文中搜索这些事实关键词
3. 命中的章节 = 需要跟着改的章节
4. 如果传导范围很大，本质上退化为场景一——回滚到 ch009，从 ch010 开始全部重来

## 配合 git tag 使用（推荐）

每章定稿后打 git tag 作为安全网：

```bash
git add .
git commit -m "chXXX 定稿完成"
git tag chXXX-final
```

快照文件是主要回滚路径，git tag 是兜底——万一手动改乱了，可以精确还原任意文件到任意标签：

```bash
git checkout ch014-final -- summaries/longline-dashboard.md
```