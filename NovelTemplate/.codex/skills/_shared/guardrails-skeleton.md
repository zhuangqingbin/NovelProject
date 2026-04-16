# 共享 Guardrails

> 本文件集中定义各 stage 共享的禁止项、写入纪律与读取纪律。
> 本文件是通用骨架。本书如有额外禁令，见本书 .codex/skills/_shared/guardrails.md。
> 各阶段如无专属覆写，默认直接适用本文件。

## 一、长度与计数

- `draft` / `humanize` 不运行 `wc`、`awk`、Python 计数字数脚本等正式长度统计命令
- 正式长度裁决只归 `chapter-review`
- 不因"疑似偏长 / 偏短"触发写后循环

## 二、Canonical 写入纪律

- 同阶段对同一 canonical 文件：一次整稿写入 + 最多一次定点 patch
- 落盘后只允许一次轻量检查
- 不做整文件 `diff` / `cmp` / `tail` / 回读循环
- `apply_patch` 或其他 canonical 写入校验失败时，只允许重读目标文件并**定点**重试一次；不得顺势扩散成整组文件重写

## 三、跨阶段边界

- 未进入某阶段前，不预创建该阶段 canonical 文件
- `review` 不改正文主文
- `summary` 不回写 `planning/`

## 四、读取纪律

- 同章共享输入一次整读、后续定点回查
- 不把 `summaries/` 反当稳定事实层
- 不因当前输出落盘结果重新整读共享基线
