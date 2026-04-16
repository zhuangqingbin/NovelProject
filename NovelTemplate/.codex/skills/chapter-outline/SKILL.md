---
name: chapter-outline
description: 生成或重做单章大纲，输出 outlines/outline_vN.md。
---

# 章节大纲阶段

> 本文件是通用骨架。本书 brainstorm 约束、场景类型与 skill 选择见本书 `.codex/skills/chapter-outline/OVERRIDE.md`，执行前必须先读取。

> 仅负责大纲阶段，输出 `manuscript/chapters/chXXX/outlines/outline_vN.md`，不进入正文、清洗、评审或摘要。

## 共享基准输入

先读 `_shared/context-baseline.md`，按其共享读取规则建立本章上下文。同章内“一次整读、后续定点回查”。

## Skill 加载顺序

- 起步只读本 skill、共享基线、必要角色卡与上一章尾段
- 未进入大纲阶段前不预读脑暴 skill
- 未进入评审/归档阶段前不预读 `chapter-review`、`chapter-summary`
- 本 skill 自带脑暴步骤；脑暴 skill 选择见 OVERRIDE.md

## 本 skill 专属输入

- 当前章节实际需要的角色卡正文（按 `_shared/context-baseline.md` 的角色读取规则补读）
- 上一章定稿末尾 `500-800` 字（如存在）
  仅读取上一章定稿正文尾段；不得读取前章全文或其他文件，也不得用 `rg`、全文 `sed`、全文 `cat` 扫描。
- 默认不读取其他章节的 `versionX-review.md` 或其 `## 章节评审报告` 附录；跨章节衔接只认上一章正文尾段与共享 `summaries/`。

## 写之前必须先读

1. 先完整读取 `_shared/context-baseline.md`，并执行其中定义的全部共享读取规则。
2. 按 `_shared/context-baseline.md` 中的角色读取规则，补读本章实际需要的角色卡正文。
3. 如果存在上一章文件，读取最后 `500-800` 字，保持语气和钩子衔接。

同章复用规则：
- 同一章节任务的连续轮次内，默认复用已经读入的共享基线与共享文件，不重复逐文件读取。
- 只有命中 `_shared/context-baseline.md` 中定义的重读条件时，才重新执行这份读前清单。

## 执行硬约束 / 叙事与风格红线

> 覆写：本书题材定位、叙事规则、修行战力、人物情感、风格红线见本书 CLAUDE.md 与 OVERRIDE.md。

## 共享 Guardrails

见 `_shared/guardrails.md`。

## Canonical 写入纪律

通则见 `_shared/guardrails.md`。补充：
- `outline_vN.md` 一经写出即冻结；修改须新建 `outline_vN+1.md`
- 必须先在内存中整理完整版本再一次落盘

## 输出规则

1. 创建 `manuscript/chapters/chXXX/`、`outlines/`、`proses/` 目录
2. 首次进入本章时执行写前清单（全部完成）；同章连续改稿若基线未失效则复用已读上下文
3. **调用 OVERRIDE.md 中指定的脑暴 skill**（默认 `cw-brainstorming`）做脑暴和节拍捕捉，遵循其最小捕捉原则
4. > 覆写：本书配角修行场面信号标签见 OVERRIDE.md（如有）
5. 输出保存到 `outlines/outline_v1.md`
6. 等待用户决策。有修改意见时基于上一版生成新版（`outline_v1.md` 保留不动，新版为 `outline_v2.md`），循环至用户批准
7. **未经用户明确批准，绝不进入正文阶段**
