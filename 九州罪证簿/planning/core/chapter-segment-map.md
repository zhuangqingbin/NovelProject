# chapter-segment-map

> 本文件是《九州罪证簿》各章节在 `planning/` 分段目录下**应读哪些段文件**的中心化映射。
> 人工维护稳定层的一部分，与 `canon.md` 同级。**skill 只读不写**：`chapter-summary` 等自动流程不得写入；`chapter-outline` 允许在人读版结论附"建议条目"，仍由用户手工回填。

## 读取规则（权威定义见 `.codex/skills/chapter-outline/read-protocol.md` §三.12、§三.13）

- `chapter-outline` 用 `rg '^chNNN\s' planning/core/chapter-segment-map.md` 取当前章单行
- `chapter-draft` / `chapter-review` / `chapter-humanize` / `chapter-summary` **不读本文件**；下游阶段只读 outline 阶段产出的 `outlines/outline_vN-context.md` snapshot
- 分段目录各自的 `README.md` 永远列入（作为必读基线），无论 map 是否显式列出
- 单文件条目直接写文件名（不带 `.md` 后缀），如 `four-lines`、`paths`
- 子目录条目用 `dir/file` 斜杠形式，如 `paths/核卷修`；仅在子文件实际存在时生效
- 当前 `ch_id` 在 map 中**无对应行**时，`chapter-outline` 按全量回退读对应目录下全部文件，并在 snapshot `warnings` 或人读版结论输出：`chXXX 未登记在 chapter-segment-map，本次全量回退读 planning/{master-case,institutions,power-system}`

## 条目格式

`chNNN<space><space>master-case=[...]<space><space>institutions=[...]<space><space>power-system=[...]`

列表项用逗号分隔，**不含空格**；子目录层用 `/`。

## 条目

```text
ch001  master-case=[README,four-lines]  institutions=[README]  power-system=[README,paths/核卷修]
ch002  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README]
ch003  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README,paths]
ch004  master-case=[README,four-lines]  institutions=[README,zuizheng-hierarchy]  power-system=[README,paths,counter-map]
ch005  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README,paths]
ch006  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy,night-library]  power-system=[README,paths,counter-map]
ch007  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README,paths]
ch008  master-case=[README,four-lines]  institutions=[README,process]  power-system=[README,paths,counter-map]
ch009  master-case=[README,four-lines]  institutions=[README,zuizheng-hierarchy,night-library]  power-system=[README,paths]
ch010  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README,paths,counter-map]
ch011  master-case=[README,four-lines]  institutions=[README,other-orgs]  power-system=[README,paths]
ch012  master-case=[README,four-lines]  institutions=[README,process,other-orgs]  power-system=[README,paths]
ch013  master-case=[README,four-lines]  institutions=[README,night-library]  power-system=[README,paths]
ch014  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README,paths]
ch015  master-case=[README,four-lines]  institutions=[README,process]  power-system=[README,paths,counter-map]
ch016  master-case=[README,four-lines]  institutions=[README,process,other-orgs]  power-system=[README,paths]
ch017  master-case=[README,four-lines]  institutions=[README,process]  power-system=[README,paths,counter-map]
ch018  master-case=[README,four-lines]  institutions=[README,night-library]  power-system=[README,paths]
ch019  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README,paths]
ch020  master-case=[README,four-lines]  institutions=[README,process,other-orgs]  power-system=[README,paths,counter-map]
ch021  master-case=[README,four-lines,volumes-overview]  institutions=[README,night-library]  power-system=[README,paths]
ch022  master-case=[README,four-lines]  institutions=[README,other-orgs]  power-system=[README,paths,counter-map]
ch023  master-case=[README,four-lines]  institutions=[README,night-library]  power-system=[README,paths,counter-map]
ch024  master-case=[README,four-lines,volumes-overview]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README,paths]
ch025  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README,paths,counter-map]
ch026  master-case=[README,four-lines]  institutions=[README,zuizheng-hierarchy,other-orgs]  power-system=[README,paths,counter-map]
ch027  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README,paths,counter-map]
ch028  master-case=[README,four-lines]  institutions=[README,process]  power-system=[README,paths]
ch029  master-case=[README,four-lines]  institutions=[README,process]  power-system=[README,paths]
ch030  master-case=[README,four-lines,volumes-overview]  institutions=[README,night-library]  power-system=[README,paths]
ch031  master-case=[README,four-lines]  institutions=[README,night-library]  power-system=[README,paths]
ch032  master-case=[README,four-lines]  institutions=[README,night-library]  power-system=[README,paths]
ch033  master-case=[README,four-lines,volumes-overview]  institutions=[README,process,night-library]  power-system=[README,paths]
ch034  master-case=[README,four-lines]  institutions=[README,night-library]  power-system=[README,paths]
ch035  master-case=[README,four-lines,volumes-overview]  institutions=[README,night-library]  power-system=[README,paths,counter-map]
ch036  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README,paths]
ch037  master-case=[README,four-lines]  institutions=[README,process,night-library]  power-system=[README,paths,counter-map]
ch038  master-case=[README,four-lines]  institutions=[README,zuizheng-hierarchy,other-orgs]  power-system=[README,paths,counter-map]
ch039  master-case=[README,four-lines]  institutions=[README,process]  power-system=[README,paths,counter-map]
ch040  master-case=[README,four-lines]  institutions=[README,zuizheng-hierarchy]  power-system=[README,paths,counter-map]
ch041  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README,paths]
ch042  master-case=[README,four-lines,volumes-overview]  institutions=[README,process,zuizheng-hierarchy,night-library]  power-system=[README,paths,counter-map]
ch043  master-case=[README,four-lines]  institutions=[README,process,zuizheng-hierarchy]  power-system=[README,paths]
ch044  master-case=[README,four-lines]  institutions=[README,process]  power-system=[README,paths,breakthrough,counter-map]
ch045  master-case=[README,four-lines,volumes-overview,final-verdict]  institutions=[README,process,zuizheng-hierarchy,night-library]  power-system=[README,paths,counter-map]
```

（示例块已合入正式条目，skill 读取 `## 条目` 节下的 ` ```text ` 代码块即可。）
