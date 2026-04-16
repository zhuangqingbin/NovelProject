---
name: chapter-humanize
description: >
  清洗《九州罪证簿》正文原稿并输出 `versionX-anti.md`，不补剧情、设定或场景。
---

# 正文清洗阶段

> 仅 `versionX-raw.md → versionX-anti.md`。raw 冻结；只做修辞、节奏、措辞、去 AI 味清洗，不新增剧情、场景、对白或设定。

## 输入

- 正文原稿：`proses/versionX-raw.md`（**唯一输入**）
- AI 腔禁用词、统一术语表、人物语言指纹见 `CLAUDE.md` §7.1/§7.2（随会话自然载入）；本阶段通则见 `_shared/guardrails.md`

**不读**：`planning/*`、`summaries/*`、snapshot、其他章节产物、本章旧版 raw/anti/review。humanize 只做语言层清洗，不做剧情、事实、设定判断，无需 planning/summaries 语境。

**事实层不确定时**：保留原文对应句段，标记"humanize 阶段未动，建议 review 层复核"；不回头读 planning 补证。

## 输出规则

1. 复制 `versionX-raw.md` 得到 `versionX-anti.md`
2. 调用 `humanizer-zh` 做去 AI 味润色，按 `CLAUDE.md` §7.1/§7.2 清单排查替换
3. 只做修辞去 AI 味：不补字数、不加剧情、不补场景、不回填解释段；**禁止**段落重排、场景拆并、结构改写；不为贴近目标区间删结构、扩解释或压场景
4. 完整清洗文本先在内存中成形，再一次落盘；禁止来回改写
5. `versionX-anti.md` 只允许一次清洗成稿 + 最多一次局部 patch；需补剧情/场景时直接回到下一版 raw
6. `versionX-raw.md` 冻结，后续只处理 `versionX-anti.md`
