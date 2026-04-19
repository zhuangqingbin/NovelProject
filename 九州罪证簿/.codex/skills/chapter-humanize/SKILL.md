---
name: chapter-humanize
description: >
  清洗《九州罪证簿》正文原稿并输出 `versionX-anti.md`，不补剧情、设定或场景。
---

# 正文清洗阶段

`versionX-raw.md → versionX-anti.md`。本阶段只做修辞 / 节奏 / 措辞 / 去 AI 味清洗；不补剧情、场景、对白或设定。

- 输入：`manuscript/chapters/<chapter_id>/proses/version<N>-raw.md`
- 输出：`manuscript/chapters/<chapter_id>/proses/version<N>-anti.md`
- 本阶段为**独立 session 沙盒**：无门禁、无 snapshot、无前序记忆

## 硬纪律

1. 唯一可打开的文件 = `version<N>-raw.md`；其他文件一律不得 `cat` / `sed` / `head` / `tail` / `rg` / Read。`only_raw[仅限raw]`
2. `.codex/skills/**` 的任何 SKILL.md 已 skill 自动加载，禁手工 cat（历史教训：cat `humanizer-zh/SKILL.md` 烧 355k tokens 整章失败）。`skill_reread[重读skill]`
3. `CLAUDE.md` session 启动已自动载入，禁 `cat`/`sed`/`head` 重读。`claude_reread[重读CLAUDE]`
4. 只做修辞 / 节奏 / 去 AI 味；禁补剧情、加场景、改对白、改设定；禁段落重排、场景拆并、结构改写。`scope_break[越界改剧情]`
5. 一次清洗成稿 + 最多一次定点 patch；需补剧情/场景回到下一版 raw，不在 anti 里补。`multi_pass[多次回写]`
6. 前置自检：`test -f version<N>-raw.md`；缺失即 failed。`raw_missing[raw缺失]`
7. 事实不确定的句段保留原文并标注 "humanize 未动，review 复核"；**不**回源读 planning。`fact_backtrack[回源planning]`

## 读取边界

**允许**

- `manuscript/chapters/<chapter_id>/proses/version<N>-raw.md` — 整读一次

**禁读**

- `planning/**`、`summaries/**`
- `manuscript/chapters/<chapter_id>/outlines/**`（含 snapshot 和大纲本体）
- 其他章节的任何产物（outline / snapshot / raw / anti / review / 定稿正文）
- 本章旧版 `version<Y>-{raw,anti,review}.md`（Y ≠ 当前版 N）
- 以 `../` 跨出小说根的路径（`../.codex/skills/**` / `../NovelTemplate/**` / `../scripts/**` / 兄弟小说目录）

## 执行流程

1. `test -f version<N>-raw.md`；缺失 → failed `raw_missing[raw缺失]`
2. 整读 raw 一次；禁分段多轮回读
3. 调用 `humanizer-zh`（skill 机制自动加载）做去 AI 味润色
4. 按 `CLAUDE.md` §7.1/§7.2 的 AI 腔清单 + 统一术语表排查替换
5. 全文在内存中成形后一次落盘 `version<N>-anti.md`
6. 落盘后最多一次定点 patch；不做整文 diff / tail / 回读循环
7. `version<N>-raw.md` 冻结，后续只处理 anti

## 输出文件结构（必须）

anti.md 必须按以下顺序落盘，缺任一段触发 `head_schema_break[头结构错]`：

1. YAML frontmatter 沿用 raw 的元数据；允许补/改 `stage: humanize` / `source: version<N>-raw.md` / `title: <章节题目>`；**不得删除** raw 的 `self_check_*` 字段
2. 空行
3. `# chXXX <章节题目>` —— 第一条非 frontmatter 行必须是 Markdown H1；raw 漏写时 humanize 必须补上
4. 空行
5. 正文

说明：frontmatter 是 pipeline 内部元数据，不是读者可见内容；summary 阶段 cp 到定稿 `chXXX.md` 时会机械剥除 frontmatter 并保留 `# ...` 标题行。humanize 侧不得把 frontmatter 挪到文末或省略首行 H1。

## Reason 代码表

| 短码 | 中文 | 触发 |
|---|---|---|
| `only_raw` | 仅限raw | 读了 raw 以外的文件 |
| `skill_reread` | 重读skill | 手工 cat / sed / head / rg 任何 `.codex/skills/**` |
| `claude_reread` | 重读CLAUDE | 手工 cat / sed / head 读了 `CLAUDE.md` |
| `scope_break` | 越界改剧情 | humanize 改了剧情 / 场景 / 对白 / 设定 / 结构 |
| `multi_pass` | 多次回写 | anti.md 做了超过"一次成稿 + 一次 patch"的写入 |
| `raw_missing` | raw缺失 | 前置自检 raw 文件不存在 |
| `fact_backtrack` | 回源planning | 为查事实回读了 planning / summaries |
| `head_schema_break` | 头结构错 | anti.md 缺 frontmatter / 首行不是 `# chXXX <题目>` / frontmatter 被挪动 |
