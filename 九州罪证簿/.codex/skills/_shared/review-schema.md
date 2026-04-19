# Review 产物 Schema

> 本文件定义 `chapter-review` 输出的 `versionX-review.md` 中 Machine Readable JSON 块的字段结构、口径与示例。`chapter-review/SKILL.md` 按本文件产生，下游（`chapter-summary`、runner）按本文件读取，不重定义。

## Machine Readable 示例

```json
{
  "schema_version": 5,
  "skill": "chapter-review",
  "metadata": {
    "chapter_id": "ch005",
    "volume": "第一卷·河妖卷",
    "volume_index": 1,
    "draft_version": "v2",
    "body_word_count": 4268,
    "outline_function": "宁无咎第一次在案场使用校痕能力，拆出假案破口",
    "scene_types_detected": ["案场", "暗场"],
    "chapter_function": "案场推进章",
    "breakthrough_chapter": false,
    "volume_boundary": false
  },
  "threshold": 86,
  "article_score": 88,
  "decision": "pass",
  "revise_mode": null,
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
    "institution_and_canon_consistency": { "weight": 18, "anchor_score": 4.5, "weighted_score": 16 },
    "power_system_and_boundary": { "weight": 13, "anchor_score": 4, "weighted_score": 10 },
    "knowledge_state_and_reveal_control": { "weight": 13, "anchor_score": 4.5, "weighted_score": 12 },
    "character_voice_and_relationship_logic": { "weight": 14, "anchor_score": 4, "weighted_score": 11 },
    "casefeel_and_substantive_progress": { "weight": 10, "anchor_score": 4.5, "weighted_score": 9 },
    "chapter_structure_and_hook": { "weight": 8, "anchor_score": 4.5, "weighted_score": 7 },
    "longline_and_dossier_progress": { "weight": 10, "anchor_score": 4.5, "weighted_score": 9 },
    "pacing_and_growth_signal": { "weight": 6, "anchor_score": 5, "weighted_score": 6 },
    "language_and_genre_fit": { "weight": 8, "anchor_score": 5, "weighted_score": 8 }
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
| `metadata.volume` | string | 如 `第一卷·河妖卷`；从大纲锚定 |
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
| `revise_mode` | string / null | `"local"` / `"restructure"` / `null`；仅 `decision=revise` 时非 null。决定 draft v${next} 输入策略：`local` 以 v${prev}-anti 为基做局部修；`restructure` 依 outline + review 重写。判定规则见 `chapter-review/SKILL.md` §判 revise_mode |
| `previous_review_delta` | object | `fixed`/`unresolved`/`new` 数组；无上一版输出空数组 |
| `hard_blockers_total` | int | 真实总数（数组可截短，total 不可少） |
| `major_risks_total` | int | 同上 |
| `minor_risks_total` | int | 同上 |
| `hard_blockers` | array | 问题列表；可只保留前 2 条 |
| `major_risks` | array | 可只保留前 3 条 |
| `minor_risks` | array | 可只保留前 3 条 |
| `dimension_scores` | object | 键名稳定、结构稳定 |
| `top_actions` | string[] | 最多 3 条 |

本书特有：`metadata.breakthrough_chapter`（bool，可选）— 破境或摸境章节标记

## 字段口径与要求

- v5 起新增 `revise_mode`，决定 draft v${next} 输入策略
  - `decision=pass` ⇒ `revise_mode=null`；`decision=revise` ⇒ `revise_mode ∈ {"local", "restructure"}`
  - `local`：下游 draft 以 `version${prev}-anti.md` 为基做局部修，未 flagged 段落逐字保留
  - `restructure`：下游 draft 不读 anti，依 outline + review 重写
  - 判定规则见 `chapter-review/SKILL.md` §判 revise_mode；**疑似情况一律判 restructure**（保守兜底）
- v4 起 `*_total` 记录真实总数，数组允许截短；`*_total >= 数组长度`
- `body_word_count` 口径固定；人读版同步显示；去掉所有换行后按 Unicode 字符计数；字数不参与文章分换算，但会决定是否命中 `length_out_of_range` 过稿 blocker
- 若使用脚本统计 `body_word_count`，默认使用 `python3` 按 UTF-8 读取后计数字符；不要使用 `awk length()`、`wc -c` 或其他字节口径命令
- 若当前 `draft_version` 不是首轮且同章上一轮评审存在，`previous_review_delta` 必须基于上一轮真实评审填写；人读版 `上一版变化` 不得写 `无上一版可对照`
- 证据落到具体句子/段落，不写空泛判断
- 人读版与 JSON 核心结论（`article_score`/`decision`/`threshold`）必须一致
- 键名保持英文稳定
