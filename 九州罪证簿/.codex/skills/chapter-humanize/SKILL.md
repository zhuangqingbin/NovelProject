---
name: chapter-humanize
description: >
  清洗《九州罪证簿》正文原稿并输出 `versionX-anti.md`，不补剧情、设定或场景。
---

# 正文清洗阶段

> 仅负责 `versionX-raw.md → versionX-anti.md`。进入后 raw 冻结；只做修辞、节奏、措辞与去 AI 味清洗，不新增剧情、场景、对白或设定。

## 共享基准输入

**本阶段不读任何共享基线文件。** humanize 只做语言层清洗（去 AI 腔、措辞、节奏、修辞），不做剧情、事实、设定判断，无需 planning/summaries 语境。

**不读 snapshot、不读 `_shared/context-baseline.md`、不读 `planning/`、不读 `summaries/`。** CLAUDE.md 里的 AI 腔禁用词、统一术语表、人物语言指纹会随会话自然载入，humanize 凭此完成本阶段工作即可。

## 本 skill 专属输入

- 正文原稿：`proses/versionX-raw.md`（**唯一输入**）
- 清洗输出：`proses/versionX-anti.md`

本阶段不依赖 snapshot、不依赖 planning、不依赖 summaries。若清洗过程中感到事实层不确定，应在 `versionX-anti.md` 保留原文对应句段，标记为 "humanize 阶段未动，建议 review 层复核"，而不是回头读 planning 补证。

## Canonical 写入纪律

通则见 `_shared/guardrails.md`。补充：
- `versionX-anti.md` 只允许一次清洗成稿 + 最多一次局部 patch
- 需补剧情/场景时直接回到下一版 raw

## 输出规则

1. 复制 `versionX-raw.md` 得到 `versionX-anti.md`
2. **调用 `humanizer-zh`** 做去 AI 味润色并保存
3. `versionX-raw.md` 冻结；后续只处理 `versionX-anti.md`
4. `humanizer-zh` 只做修辞去 AI 味；不补字数、加剧情、补场景或回填解释段；不得做段落重排、场景拆并、结构改写等任何结构级调整，也不为贴近目标区间而删结构、扩解释或压场景
5. 完整清洗文本先成形，再一次落盘；禁止来回改写

## 本书专属 AI 腔清单

完整清单见 `CLAUDE.md §7.2`（高频 AI 腔与玄幻套话）与 `CLAUDE.md §7.1`（禁用套话与替代）。
本阶段执行时直接按 CLAUDE.md 清单排查替换，不在本文件复列词条。
