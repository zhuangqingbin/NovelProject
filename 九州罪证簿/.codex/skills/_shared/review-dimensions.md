# Review 评分维度 — 《九州罪证簿》

> 本文件定义《九州罪证簿》的完整评分维度，覆盖 review-schema-skeleton.md 中的通用基础维度。
> `chapter-review/OVERRIDE.md` 引用本文件作为维度权威来源。

## 评分维度（满分 100 分）

| 维度键名 | 中文名称 | 权重 | 说明 |
| --- | --- | --- | --- |
| `institution_and_canon_consistency` | 制度链与正典一致性 | 18 | 三司/州册/总册等是否写准；制度压迫是否成立；与 planning 是否一致 |
| `power_system_and_boundary` | 修行体系与能力边界 | 13 | 核卷修公式是否守住；五条修路是否写准；升级是否绑死案件；配角修路有无可感知变化；破境是否有充足证据 |
| `knowledge_state_and_reveal_control` | 知识状态与信息揭示控制 | 13 | 是否越级；揭示量是否合适；公开/证据/推断/深层是否分清 |
| `character_voice_and_relationship_logic` | 角色声音与关系逻辑 | 14 | 人物是否仍是自己；关系推进是否顺当前张力方向；是否保留"结果派"与"证据派"互校 |
| `casefeel_and_substantive_progress` | 案感与实质推进 | 10 | 是否真在办案/核卷/追证；是否完成有效推进；是否完成 outline 核心任务 |
| `chapter_structure_and_hook` | 章节结构与钩子 | 8 | 开场是否抓人；中段是否清晰；章尾钩子是否有效 |
| `longline_and_dossier_progress` | 长线推进与卷宗状态价值 | 10 | 是否推进贯穿线；是否推进证据/卷宗/立场线；对总母案有无实质价值 |
| `pacing_and_growth_signal` | 节奏与成长感知 | 6 | "主线可深，单章体感必须快"；有无可感知成长；配角高光是否伴随状态推进 |
| `language_and_genre_fit` | 语言质感与类型贴合 | 8 | 是否保住诡案/制度/压迫感；有无 AI 腔/套话；四类场景写法是否匹配（案场=具体证物推理拆步骤；卷场=规则博弈对话短硬；战场=碰撞声音身体反馈不同修路不同主场；暗场=紧张试探每句带风险） |

权重合计：18+13+13+14+10+8+10+6+8 = **100**。

## 书专属 metadata 字段

- `metadata.breakthrough_chapter`（bool，可选）— 破境或摸境章节标记

## 与 chapter-review/OVERRIDE.md 的关系

本文件只定义维度与权重；各维度的锚点评分标准、blocker 绑定上限、判定阈值与分维度最低分要求，见 `.codex/skills/chapter-review/OVERRIDE.md`。
