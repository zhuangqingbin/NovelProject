# Review 产物 Schema 骨架

> 本文件定义所有书通用的 Machine Readable JSON 块结构与字段口径。
> 5 个通用基础维度（占 60 分）在此定义；书专属维度（占剩余 40 分）由各书 `_shared/review-dimensions.md` 定义。
> `chapter-review/SKILL.md` 按本文件产生，下游（`chapter-summary`、runner）按本文件读取，不重定义。

## Machine Readable 示例

```json
{
  "schema_version": 4,
  "skill": "chapter-review",
  "metadata": {
    "chapter_id": "ch005",
    "volume": "第一卷",
    "volume_index": 1,
    "draft_version": "v2",
    "body_word_count": 4000,
    "outline_function": "主角完成本章核心推进",
    "scene_types_detected": ["场景A", "场景B"],
    "chapter_function": "推进章",
    "volume_boundary": false
  },
  "threshold": 86,
  "article_score": 88,
  "decision": "pass",
  "previous_review_delta": {
    "fixed": [],
    "unresolved": [],
    "new": []
  },
  "hard_blockers_total": 0,
  "major_risks_total": 0,
  "minor_risks_total": 0,
  "hard_blockers": [],
  "major_risks": [],
  "minor_risks": [],
  "dimension_scores": {
    "plot_coherence":         { "weight": 18, "anchor_score": 4.5, "weighted_score": 16 },
    "character_consistency":  { "weight": 13, "anchor_score": 4,   "weighted_score": 10 },
    "pacing_and_rhythm":      { "weight": 13, "anchor_score": 4.5, "weighted_score": 12 },
    "language_quality":       { "weight": 10, "anchor_score": 4.5, "weighted_score": 9  },
    "continuity_check":       { "weight": 6,  "anchor_score": 5,   "weighted_score": 6  }
  },
  "top_actions": [
    "动作1",
    "动作2",
    "动作3"
  ]
}
```

## Stable JSON Schema

字段由 `chapter-review` 生产；下游只读取，不重定义。

公共字段（均为必填）：

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `schema_version` | int | JSON 结构版本号；字段变化时递增 |
| `skill` | string | 固定 `chapter-review` |
| `metadata.chapter_id` | string | 如 `ch005`；优先从路径提取 |
| `metadata.volume` | string | 卷名；从大纲锚定 |
| `metadata.volume_index` | int | 卷序号 |
| `metadata.draft_version` | string | 如 `v2`；从文件名提取 |
| `metadata.body_word_count` | int | 正文本体 Unicode 字符数；不含正文内部换行，不含标题行/附录/分隔线/说明文字 |
| `metadata.outline_function` | string | 大纲预定功能 |
| `metadata.scene_types_detected` | string[] | 中文标签数组 |
| `metadata.chapter_function` | string | 功能短标签 |
| `metadata.volume_boundary` | bool | 是否卷边界 |
| `threshold` | int | 通过阈值 |
| `article_score` | int | 总分 |
| `decision` | string | `pass`/`revise` |
| `previous_review_delta` | object | `fixed`/`unresolved`/`new` 数组；无上一版输出空数组 |
| `hard_blockers_total` | int | 真实总数（数组可截短，total 不可少） |
| `major_risks_total` | int | 同上 |
| `minor_risks_total` | int | 同上 |
| `hard_blockers` | array | 问题列表；可只保留前 2 条 |
| `major_risks` | array | 可只保留前 3 条 |
| `minor_risks` | array | 可只保留前 3 条 |
| `dimension_scores` | object | 各书评分维度键名由 OVERRIDE.md 定义；仅 weight/anchor_score/weighted_score 结构不变 |
| `top_actions` | string[] | 最多 3 条 |

书专属 metadata 字段（可选）：由各书 `chapter-review/OVERRIDE.md` 定义，例如 `breakthrough_chapter`（bool）。

## 通用基础维度（占 60 分）

以下 5 个维度为骨架层，所有书适用；书专属维度（占剩余 40 分）由各书 `_shared/review-dimensions.md` 定义。

| 键名 | 中文名称 | 默认权重 |
| --- | --- | --- |
| `plot_coherence` | 情节连贯性 | 18 |
| `character_consistency` | 角色一致性 | 13 |
| `pacing_and_rhythm` | 节奏与韵律 | 13 |
| `language_quality` | 语言质感 | 10 |
| `continuity_check` | 连续性核验 | 6 |

各书可在 OVERRIDE.md 中重命名/重权重，但 weight/anchor_score/weighted_score 三元组结构不变。

## 字段口径与要求

- v4 起 `*_total` 记录真实总数，数组允许截短；`*_total >= 数组长度`
- `body_word_count` 口径固定；人读版同步显示；去掉所有换行后按 Unicode 字符计数；字数不参与文章分换算，但会决定是否命中 `length_out_of_range` 过稿 blocker
- 若使用脚本统计 `body_word_count`，默认使用 `python3` 按 UTF-8 读取后计数字符；不要使用 `awk length()`、`wc -c` 或其他字节口径命令
- 若当前 `draft_version` 不是首轮且同章上一轮评审存在，`previous_review_delta` 必须基于上一轮真实评审填写；人读版 `上一版变化` 不得写 `无上一版可对照`
- 证据落到具体句子/段落，不写空泛判断
- 人读版与 JSON 核心结论（`article_score`/`decision`/`threshold`）必须一致
- 键名保持英文稳定
