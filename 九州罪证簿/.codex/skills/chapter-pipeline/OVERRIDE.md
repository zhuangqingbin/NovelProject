# chapter-pipeline 书专属覆写 — 《九州罪证簿》

> 本文件覆写 NovelTemplate/.codex/skills/chapter-pipeline/SKILL.md 中标注 `> 覆写` 的注入点。

## preset 默认值

- `default_preset: standard`
- 与骨架 `presets.yaml` 相同，无额外覆写

## 上下文预算默认范围

- `planning/story/outline.md` 默认只读当前章条目、前后各 2 章条目与当前卷卷首概述段
- `rolling-summary.md` 默认只读 `读取约定`、`前情压缩`、`近章详细`
- `continuity-dashboard.md` 默认只读热区
