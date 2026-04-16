# chapter-segment-map

> 本文件是《九州罪证簿》各章节在拆分后的 `planning/` 目录下**应读哪些段文件**的中心化映射。
> 人工维护稳定层的一部分，与 `canon.md` 同级。**skill 只读不写**：`chapter-summary` 等自动流程不得写入；`chapter-outline` 允许在人读版结论附"建议条目"，仍由用户手工回填。

## 读取规则（同步自 `_shared/context-baseline.md` §三 16、17 条）

- skill 读共享基线后，用 `rg '^chNNN\s' chapter-segment-map.md` 取当前章单行
- 各目录 README.md 永远列入（作为必读基线），无论 map 是否显式列出
- 子目录条目用 `paths/核卷修` 这种斜杠形式
- 当前 `ch_id` 在 map 中**无对应行**时，skill 按旧逻辑**全量读**对应目录下全部文件，并在人读版结论或产物 warn 字段输出：`chXXX 未登记在 chapter-segment-map，本次全量回退读 planning/{master-case,institutions,power-system}`

## 条目格式

`chNNN<space><space>master-case=[...]<space><space>institutions=[...]<space><space>power-system=[...]`

列表项用逗号分隔，**不含空格**；子目录层用 `/`。

## 条目

```text
ch001  master-case=[README,four-lines]  institutions=[README]  power-system=[README,paths/核卷修]
```

## 示例（不在 map 里生效，仅供参考）

```text
ch005  master-case=[README,four-lines]  institutions=[README,zuizheng-hierarchy,process]  power-system=[README,paths/核卷修]
ch006  master-case=[README,four-lines]  institutions=[README,zuizheng-hierarchy,night-library]  power-system=[README,paths/核卷修,paths/执刀战修]
```

（示例块不被 skill 读取；skill 只扫 `## 条目` 节下的 ` ```text ` 代码块内容。）
