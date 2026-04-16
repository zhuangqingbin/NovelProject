# chapter-outline 书专属覆写 — 《九州罪证簿》

> 本文件覆写 NovelTemplate/.codex/skills/chapter-outline/SKILL.md 中标注 `> 覆写` 的注入点。

## 脑暴 skill

只调用 `cw-brainstorming`，不调用 generic superpower `brainstorming`。

## 配角修路信号

如有活跃配角修行场面，大纲可记 `配角修路信号`：`展示/成长/代价/裂缝/收束`（不强制）。

## 禁用 skill

本阶段不加载任何风格 skill，尤其不加载 `writer-chendong`；`writer-chendong` 仅在 `chapter-draft` 使用。

## 执行硬约束指针

- 执行层硬数字见 `_shared/context-baseline.md` §六
- 本书题材定位、叙事规则、修行战力红线、人物情感、结构长线、反 AI 腔与风格红线见 `CLAUDE.md` §一~§七

## segment-map 建议条目

大纲写完后，在输出末尾附加一段「建议 segment-map 条目」，格式：

```
建议 chapter-segment-map.md 条目（供人工确认后填入）：
chXXX: master-case/<file1>.md, institutions/<file2>.md, power-system/<file3>.md
```

根据本章涉及的案件分支、制度操作与修行场面推断，不确定时写 `?`。
本条目只是建议；人工填入 `planning/core/chapter-segment-map.md` 后生效。

## 本章涉及角色声明

大纲输出中必须显式列出「本章出场角色」清单（角色名，逐行列出）。
下游 `chapter-draft` 只需加载该清单中的角色卡，不加载全部角色卡。
格式：

```
本章出场角色：
- 宁无咎
- [配角名]
```
