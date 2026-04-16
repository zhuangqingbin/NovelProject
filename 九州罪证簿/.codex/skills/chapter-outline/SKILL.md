---
name: chapter-outline
description: >
  写《九州罪证簿》章节大纲。用于新写、重做，或流水线进入 outline 阶段。
---

# 章节大纲阶段

> 仅负责大纲阶段，输出 `manuscript/chapters/chXXX/outlines/outline_vN.md`，不进入正文、清洗、评审或摘要。

## 共享基准输入

先读 `_shared/context-baseline.md`，按其共享读取规则建立本章上下文。同章内"一次整读、后续定点回查"。

## Skill 加载顺序

- 起步只读本 skill、共享基线、必要角色卡与上一章尾段
- 未进入大纲阶段前不预读 `cw-brainstorming`
- 未进入评审/归档阶段前不预读 `chapter-review`、`chapter-summary`
- 本 skill 自带脑暴步骤；只用 `cw-brainstorming`，不调用 generic superpower `brainstorming`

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

- 执行层硬数字见 `_shared/context-baseline.md` §六
- 本书题材定位、叙事规则、修行战力红线、人物情感、结构长线、反 AI 腔与风格红线见 `CLAUDE.md` §一~§七

## 共享 Guardrails

见 `_shared/guardrails.md`。

## Canonical 写入纪律

通则见 `_shared/guardrails.md`。补充：
- `outline_vN.md` 一经写出即冻结；修改须新建 `outline_vN+1.md`
- `outline_vN-context.md` 同等冻结；与 `outline_vN.md` 绑定同版本
- 两份文件必须先在内存中整理完整版本再一次落盘；禁止先落 outline 再补 snapshot 或反之
- 若 snapshot 落盘失败，删除 outline_vN.md 一起回滚，不允许只留 outline 没 snapshot 的半成品

## 输出规则

1. 创建 `manuscript/chapters/chXXX/`、`outlines/`、`proses/` 目录
2. 首次进入本章时执行写前清单（全部完成）；同章连续改稿若基线未失效则复用已读上下文
3. **只调用 `cw-brainstorming`** 做脑暴和节拍捕捉，遵循其最小捕捉原则；不调用 superpower `brainstorming`
本阶段不加载任何风格 skill，尤其不加载 `writer-chendong`；`writer-chendong` 仅在 `chapter-draft` 使用。
4. 如有活跃配角修行场面，大纲可记 `配角修路信号`：`展示/成长/代价/裂缝/收束`（不强制）
5. 输出保存到 `outlines/outline_vN.md`（N 从 1 起；重做时递增，旧版保留）
6. **同一 invocation 内按两步落盘 snapshot**（完整规范见 `_shared/context-baseline.md` §四）：
   - **步骤 A**：用 Write 一次性生成 `outlines/outline_vN-context.md` 头部（~1KB 的 YAML 风格元数据 + `source_manifest` 列表 + `warnings` + 尾部 `---` 分隔符）
   - **步骤 B**：用 shell `{ echo heading; cat source; echo; echo ---; ... } >> outlines/outline_vN-context.md` 机械拼接正文；**严禁** LLM 把读进来的 planning 内容再输出一遍当正文——那会让本阶段慢 10x、token 翻倍
   - 两份文件（outline_vN.md + outline_vN-context.md）同版本同批；禁止只写一个
7. 等待用户决策。有修改意见时基于上一版生成新版（`outline_v1.md` 与 `outline_v1-context.md` 都保留不动；新版为 `outline_v2.md` + `outline_v2-context.md`），循环至用户批准
8. **未经用户明确批准，绝不进入正文阶段**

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
