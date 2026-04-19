#!/usr/bin/env bash
# run_chapters_core.sh — per-stage codex/claude orchestrator.
#
# Drives the chapter pipeline as a shell-managed state machine:
#     outline → draft → humanize → review [revise → draft → ...] → summary
#
# Session topology: every stage runs in a fresh session. Stage isolation is
# enforced by the snapshot-gate contract (downstream stages re-establish
# ground truth from canon/vol/ch snapshots, not session memory), so there is
# no resume chain — each stage's SKILL.md treats its inputs as the only
# knowable facts and starts cold.
#
# Per-stage model and reasoning effort are independently configurable via
# scripts/presets/*.conf. chapter-pipeline/SKILL.md documents the contracts
# each stage honors; this script owns orchestration, version numbering,
# retry limits, and revise_mode routing.

set -euo pipefail

# ============================================================================
# Preset selection default
# ============================================================================

DEFAULT_PRESET="standard"

# ============================================================================
# Bootstrapping
# ============================================================================

CORE_SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$CORE_SCRIPT_DIR/.." && pwd)"
ARCHIVE_SCRIPT="$CORE_SCRIPT_DIR/archive_chapter.sh"

display_path() {
  local path="$1"
  if [[ "$path" == "$REPO_ROOT" ]]; then
    printf '.\n'
  elif [[ "$path" == "$REPO_ROOT"/* ]]; then
    printf './%s\n' "${path#"$REPO_ROOT"/}"
  else
    printf '%s\n' "$path"
  fi
}

usage() {
  cat <<'EOF' >&2
Usage: run_chapters_core.sh [start] [end] [--preset NAME|PATH] [-h|--help]

All pipeline behavior is driven by a single preset file. Everything else
(CLI backend, per-stage model + effort, max review retries) lives there.
CLI surface is intentionally minimal: pick chapters and pick a preset.

Positional:
  start, end              Chapter range (integers, defaults: 1 20)

Options:
  --preset NAME|PATH      Named preset (see `scripts/presets/*.conf`) or
                          absolute/relative path to a preset file. Default: standard.
                          Novel-local `<novel>/scripts/presets/NAME.conf` is
                          searched before the shared `scripts/presets/NAME.conf`.

Preset file schema (bash-sourceable key=value):
  OUTLINE_CLI=codex|claude
  OUTLINE_MODEL=<model id or "">
  OUTLINE_EFFORT=<effort>

  DRAFT_CLI=codex|claude
  DRAFT_MODEL=<model id or "">
  DRAFT_EFFORT=<effort>

  HUMANIZE_CLI=codex|claude
  HUMANIZE_MODEL=<model id or "">
  HUMANIZE_EFFORT=<effort>

  REVIEW_CLI=codex|claude
  REVIEW_MODEL=<model id or "">
  REVIEW_EFFORT=<effort>

  SUMMARY_CLI=codex|claude
  SUMMARY_MODEL=<model id or "">
  SUMMARY_EFFORT=<effort>

  MAX_REVIEW_RETRIES=<non-negative integer>

Rules:
  - Every key above is required in every preset.
  - No stage inherits CLI/model/effort from any global key.
  - If you want provider default model selection for a stage, write
    STAGE_MODEL="" explicitly.

Effort notes:
  - codex stages accept none|low|medium|high|xhigh at runner validation time
  - claude stages accept low|medium|high|xhigh|max
  - model-specific backend restrictions still apply at runtime

Env vars (runtime plumbing only; not config):
  NOVEL_PRESET, NOVEL_PROJECT_ROOT, NOVEL_RUN_BASE_DIR

Built-in presets (scripts/presets/):
  standard         — codex, balanced, max_review_retries=3 (default)
  fast             — codex, low effort, no retries (dev/smoke)
  deep-review      — codex, xhigh review, max_review_retries=3 (quality-first)
  mixed            — codex + claude mixed routing
  claude-standard  — claude-only preset with explicit pinned models

See also:
  scripts/presets/README.md

Copy a preset to tune it:
  cp scripts/presets/standard.conf scripts/presets/my-setup.conf
  $EDITOR scripts/presets/my-setup.conf
  ./scripts/run_chapters.sh 7 7 --preset my-setup
EOF
}

validate_effort_for_stage() {
  local stage="$1" cli="$2" effort="$3"
  case "$cli" in
    codex)
      case "$effort" in
        none|low|medium|high|xhigh) ;;
        *)
          echo "Invalid effort for stage '$stage' in preset '$PRESET_NAME': '$effort' (codex expects none|low|medium|high|xhigh)" >&2
          exit 1
          ;;
      esac
      ;;
    claude)
      case "$effort" in
        low|medium|high|xhigh|max) ;;
        *)
          echo "Invalid effort for stage '$stage' in preset '$PRESET_NAME': '$effort' (claude expects low|medium|high|xhigh|max)" >&2
          exit 1
          ;;
      esac
      ;;
  esac
}

# ============================================================================
# Argument parsing
# ============================================================================

PROJECT_ROOT="${NOVEL_PROJECT_ROOT:-}"
RUN_BASE_DIR="${NOVEL_RUN_BASE_DIR:-}"
PRESET_NAME="${NOVEL_PRESET:-}"

POSITIONAL_ARGS=()
while (($# > 0)); do
  case "$1" in
    --preset)   PRESET_NAME="$2"; shift 2 ;;
    -h|--help)  usage; exit 0 ;;
    --) shift; POSITIONAL_ARGS+=("$@"); break ;;
    *) POSITIONAL_ARGS+=("$1"); shift ;;
  esac
done

if (( ${#POSITIONAL_ARGS[@]} > 2 )); then usage; exit 1; fi

START_CHAPTER="${POSITIONAL_ARGS[0]:-1}"
END_CHAPTER="${POSITIONAL_ARGS[1]:-20}"

[[ "$START_CHAPTER" =~ ^[0-9]+$ && "$END_CHAPTER" =~ ^[0-9]+$ ]] || { usage; exit 1; }
(( START_CHAPTER >= 1 && END_CHAPTER >= START_CHAPTER )) || {
  echo "Invalid chapter range: $START_CHAPTER -> $END_CHAPTER" >&2; exit 1
}
# ============================================================================
# Environment validation (needed early so preset search can look at novel dir)
# ============================================================================

if [[ -z "$PROJECT_ROOT" ]]; then
  echo "NOVEL_PROJECT_ROOT is required. Call via a novel-local scripts/run_chapters.sh wrapper." >&2
  exit 1
fi
PROJECT_ROOT="$(cd -- "$PROJECT_ROOT" && pwd)"
[[ "$PROJECT_ROOT" != "$REPO_ROOT" ]] || {
  echo "NOVEL_PROJECT_ROOT must point to a novel directory, not the repo root: $(display_path "$PROJECT_ROOT")" >&2
  exit 1
}
[[ -f "$PROJECT_ROOT/CLAUDE.md" && -f "$PROJECT_ROOT/AGENTS.md" && -d "$PROJECT_ROOT/planning" ]] || {
  echo "Invalid novel directory: $(display_path "$PROJECT_ROOT")" >&2
  echo "Expected AGENTS.md, CLAUDE.md, and planning/ under the novel root." >&2
  exit 1
}

[[ -x "$ARCHIVE_SCRIPT" ]] || {
  echo "archive_chapter.sh not found or not executable: $ARCHIVE_SCRIPT" >&2; exit 1
}

# ============================================================================
# Preset resolution (preset file provides stage config; CLI/env still wins later)
# ============================================================================

: "${PRESET_NAME:=$DEFAULT_PRESET}"
PRESET_PATH=""

if [[ "$PRESET_NAME" == /* || "$PRESET_NAME" == */* ]]; then
  PRESET_PATH="$PRESET_NAME"
else
  for candidate in \
    "$PROJECT_ROOT/scripts/presets/${PRESET_NAME}.conf" \
    "$CORE_SCRIPT_DIR/presets/${PRESET_NAME}.conf"; do
    if [[ -f "$candidate" ]]; then PRESET_PATH="$candidate"; break; fi
  done
  if [[ -z "$PRESET_PATH" ]]; then
    echo "Preset not found: '$PRESET_NAME'. Searched:" >&2
    echo "  - $(display_path "$PROJECT_ROOT/scripts/presets/${PRESET_NAME}.conf")" >&2
    echo "  - $(display_path "$CORE_SCRIPT_DIR/presets/${PRESET_NAME}.conf")" >&2
    exit 1
  fi
fi

[[ -f "$PRESET_PATH" ]] || { echo "Preset file missing: $PRESET_PATH" >&2; exit 1; }
# shellcheck source=/dev/null
source "$PRESET_PATH"

# ============================================================================
# Final per-stage resolution
# All preset keys are explicit and required. Missing keys fail fast.
# ============================================================================

require_preset_value() {
  local key="$1"
  if [[ ! ${!key+x} ]]; then
    echo "Preset '$PRESET_NAME' missing required key: $key" >&2
    exit 1
  fi
  printf '%s\n' "${!key}"
}

OUTLINE_CLI="$(require_preset_value OUTLINE_CLI)"
OUTLINE_MODEL="$(require_preset_value OUTLINE_MODEL)"
OUTLINE_EFFORT="$(require_preset_value OUTLINE_EFFORT)"

DRAFT_CLI="$(require_preset_value DRAFT_CLI)"
DRAFT_MODEL="$(require_preset_value DRAFT_MODEL)"
DRAFT_EFFORT="$(require_preset_value DRAFT_EFFORT)"

HUMANIZE_CLI="$(require_preset_value HUMANIZE_CLI)"
HUMANIZE_MODEL="$(require_preset_value HUMANIZE_MODEL)"
HUMANIZE_EFFORT="$(require_preset_value HUMANIZE_EFFORT)"

REVIEW_CLI="$(require_preset_value REVIEW_CLI)"
REVIEW_MODEL="$(require_preset_value REVIEW_MODEL)"
REVIEW_EFFORT="$(require_preset_value REVIEW_EFFORT)"

SUMMARY_CLI="$(require_preset_value SUMMARY_CLI)"
SUMMARY_MODEL="$(require_preset_value SUMMARY_MODEL)"
SUMMARY_EFFORT="$(require_preset_value SUMMARY_EFFORT)"

MAX_REVIEW_RETRIES="$(require_preset_value MAX_REVIEW_RETRIES)"
[[ "$MAX_REVIEW_RETRIES" =~ ^[0-9]+$ ]] || {
  echo "Invalid MAX_REVIEW_RETRIES in preset '$PRESET_NAME': '$MAX_REVIEW_RETRIES'" >&2; exit 1
}

# Validate each stage's resolved CLI and ensure its binary is on PATH.
validate_cli_for_stage() {
  local stage="$1" cli="$2"
  case "$cli" in
    codex|claude) ;;
    *) echo "Invalid CLI for stage '$stage' in preset '$PRESET_NAME': '$cli' (expected codex|claude)" >&2; exit 1 ;;
  esac
  command -v "$cli" >/dev/null 2>&1 || {
    echo "stage '$stage' needs '$cli' on PATH, but '$cli' not found" >&2; exit 1
  }
}
validate_cli_for_stage outline  "$OUTLINE_CLI"
validate_cli_for_stage draft    "$DRAFT_CLI"
validate_cli_for_stage humanize "$HUMANIZE_CLI"
validate_cli_for_stage review   "$REVIEW_CLI"
validate_cli_for_stage summary  "$SUMMARY_CLI"

validate_effort_for_stage outline  "$OUTLINE_CLI"  "$OUTLINE_EFFORT"
validate_effort_for_stage draft    "$DRAFT_CLI"    "$DRAFT_EFFORT"
validate_effort_for_stage humanize "$HUMANIZE_CLI" "$HUMANIZE_EFFORT"
validate_effort_for_stage review   "$REVIEW_CLI"   "$REVIEW_EFFORT"
validate_effort_for_stage summary  "$SUMMARY_CLI"  "$SUMMARY_EFFORT"

[[ -z "$RUN_BASE_DIR" ]] && RUN_BASE_DIR="$PROJECT_ROOT/manuscript/logs"

RUN_ID="$(date '+%m%d%H%M%S')_${START_CHAPTER}-${END_CHAPTER}"
RUN_DIR="$RUN_BASE_DIR/$RUN_ID"
REPORT_FILE="$RUN_DIR/report.tsv"
mkdir -p "$RUN_DIR"

CODEX_CMD=(codex -s danger-full-access -a never)
CLAUDE_CMD=(claude)

# ============================================================================
# Utilities (formatting + metric extraction)
# ============================================================================

timestamp() { date '+%Y-%m-%d %H:%M:%S'; }

log_line() {
  local file="$1" message="$2"
  printf '[%s] %s\n' "$(timestamp)" "$message" >> "$file"
}

append_with_timestamps() {
  while IFS= read -r line || [[ -n "$line" ]]; do
    printf '[%s] %s\n' "$(timestamp)" "$line"
  done
}

format_duration() {
  local total="$1"
  local hours=$(( total / 3600 ))
  local minutes=$(( (total % 3600) / 60 ))
  local seconds=$(( total % 60 ))
  if (( hours > 0 )); then
    printf '%dh%02dm%02ds' "$hours" "$minutes" "$seconds"
  elif (( minutes > 0 )); then
    printf '%dm%02ds' "$minutes" "$seconds"
  else
    printf '%ds' "$seconds"
  fi
}

capitalize_first() {
  local value="$1"
  [[ -z "$value" ]] && { printf '\n'; return; }
  local first="${value%"${value#?}"}" rest="${value#?}"
  printf '%s%s\n' "$(printf '%s' "$first" | tr '[:lower:]' '[:upper:]')" "$rest"
}

SECTION_WIDTH=86
STAGE_NAME_WIDTH=8
STAGE_LABEL_WIDTH=12
STAGE_MODEL_WIDTH=18

print_rule() { printf '%*s\n' "$SECTION_WIDTH" '' | tr ' ' "$1"; }

print_centered_title() {
  local title="$1"
  local padding=$(( SECTION_WIDTH - ${#title} ))
  local left_padding=$(( padding / 2 ))
  local right_padding=$(( padding - left_padding ))
  printf '%*s%s%*s\n' "$left_padding" '' "$title" "$right_padding" ''
}

HAS_PRINTED_SECTION=0
print_block_header() {
  if (( HAS_PRINTED_SECTION )); then echo; else HAS_PRINTED_SECTION=1; fi
  print_rule '='
  print_centered_title "$1"
  print_rule '-'
}
print_block_divider() { print_rule '-'; }
print_block_footer() { print_rule '='; }

display_stage_model() {
  local cli="$1" model="$2"
  if [[ -n "$model" ]]; then
    printf '%s\n' "$model"
  else
    printf '%s(default)\n' "$cli"
  fi
}

print_stage_overview_line() {
  local stage="$1" cli="$2" model="$3" effort="$4"
  printf '  %-*s |  %-*s /  %s\n' \
    "$STAGE_NAME_WIDTH" "$stage" \
    "$STAGE_MODEL_WIDTH" "$(display_stage_model "$cli" "$model")" \
    "$effort"
}

print_stage_start_line() {
  local chapter="$1" stage="$2" ver="$3" cli="$4" model="$5" effort="$6" suffix="${7:-}"
  printf '[%s] [%s] %-*s |  %-*s /  %s%s\n' \
    "$(timestamp)" "$chapter" \
    "$STAGE_LABEL_WIDTH" "${stage} v${ver}" \
    "$STAGE_MODEL_WIDTH" "$(display_stage_model "$cli" "$model")" \
    "$effort" "$suffix"
}

print_stage_done_line() {
  local chapter="$1" tokens="$2" elapsed="$3"
  printf '[%s] [%s]    [DONE]   tokens = %-8s |   elapsed = %s\n' \
    "$(timestamp)" "$chapter" "$tokens" "$elapsed"
}

print_stage_result_line() {
  local chapter="$1" stage="$2" ver="$3" detail="$4"
  printf '[%s] [%s]    [RESULT] %s v%s %s\n' \
    "$(timestamp)" "$chapter" "$stage" "$ver" "$detail"
}

extract_token_metrics() {
  local log_file="$1"
  awk '
    function digits(v) { gsub(/[^0-9]/, "", v); return v }
    {
      line = $0
      sub(/^\[[^]]+\][[:space:]]*/, "", line)
    }
    line ~ /^Token usage:/ {
      if (match(line, /total=[0-9,]+/)) { p = substr(line, RSTART, RLENGTH); sub(/total=/, "", p); total = digits(p) }
      if (match(line, /input=[0-9,]+/)) { p = substr(line, RSTART, RLENGTH); sub(/input=/, "", p); input = digits(p) }
      if (match(line, /\(\+[[:space:]]*[0-9,]+[[:space:]]+cached\)/)) { cached = digits(substr(line, RSTART, RLENGTH)) }
      if (match(line, /output=[0-9,]+/)) { p = substr(line, RSTART, RLENGTH); sub(/output=/, "", p); output = digits(p) }
      if (match(line, /\(reasoning[[:space:]]+[0-9,]+\)/)) { reasoning = digits(substr(line, RSTART, RLENGTH)) }
    }
    line == "tokens used" {
      if (getline > 0) {
        t = $0
        sub(/^\[[^]]+\][[:space:]]*/, "", t)
        t = digits(t)
        if (t != "" && total == "") total = t
      }
    }
    END { printf "%s\t%s\t%s\t%s\t%s\n", total, input, cached, output, reasoning }
  ' "$log_file"
}

extract_session_id() {
  awk '
    { line = $0; sub(/^\[[^]]+\][[:space:]]*/, "", line) }
    line ~ /^session id:/ { v = line; sub(/^session id:[[:space:]]*/, "", v); last = v }
    END { if (last != "") print last }
  ' "$1"
}

sum_metric() {
  local a="${1:-}" b="${2:-}"
  if [[ -z "$b" ]]; then printf '%s\n' "$a"
  elif [[ -z "$a" ]]; then printf '%s\n' "$b"
  else printf '%s\n' "$(( a + b ))"
  fi
}

# ============================================================================
# Prompt builders (one per stage)
# ============================================================================

prompt_safety_notice='顶层安全：禁止再起 agent 子进程；禁止 CLI 自检（codex --help / strings $(which codex) / find ~/.codex / CODEX_HOME=... codex exec / 其他模型 CLI）；禁止调用其他章节产物；禁止跨阶段自动继续。'

# ----------------------------------------------------------------------------
# extract_hard_rules — single source of truth for stage hard rules.
#
# Reads the "## 硬纪律" section from chapter-<stage>/SKILL.md, substitutes
# placeholders, and emits ready-to-inject prompt text. Lets build_*_prompt()
# mirror SKILL.md automatically, so editing SKILL.md is sufficient to keep
# prompt and skill in lockstep.
#
# Placeholders substituted (all occurrences, case-sensitive):
#   <chapter_id>  ->  $chapter          (e.g. ch011)
#   v<N>          ->  v${ver}           (e.g. v1)
#   ch0(N-1)      ->  prev chapter id   (fallback "（无前章）" when ch001)
#   ${prev}       ->  ver - 1           (empty when ver == 1)
#   ${ver}        ->  $ver              (integer)
#
# Exits non-zero (returns 1) if SKILL.md missing or extracted block looks
# broken (sanity check: >= 3 lines and >= 200 chars). Never returns a
# silently-empty string — a broken extract is a build-time bug.
# ----------------------------------------------------------------------------
extract_hard_rules() {
  local stage="$1" chapter="$2" ver="$3"
  local skill_file="$PROJECT_ROOT/.codex/skills/chapter-${stage}/SKILL.md"
  [[ -f "$skill_file" ]] || {
    echo "extract_hard_rules: SKILL.md missing: $skill_file" >&2
    return 1
  }
  local num=$(( 10#${chapter#ch} ))
  local prev_chapter="" prev_tail_cmd
  if (( num > 1 )); then
    prev_chapter="$(printf 'ch%03d' "$(( num - 1 ))")"
    prev_tail_cmd="tail -c 1500 manuscript/chapters/${prev_chapter}.md"
  else
    prev_chapter="（无前章）"
    prev_tail_cmd="# 本章是第一章，无前章取读；此命令不适用"
  fi
  local prev=""
  (( ver > 1 )) && prev=$(( ver - 1 ))

  # Substitute placeholders. The `tail -c ... ch0(N-1).md` pattern gets a special
  # rewrite because for ch001 the whole command is inapplicable; leaving a bare
  # ch0(N-1) → "（无前章）" substitution would produce a broken path literal.
  local extracted
  extracted="$(
    awk '/^## /{inside = ($0 ~ /^## 硬纪律/)} inside{print}' "$skill_file" \
      | sed -e 's|tail -c 1500 manuscript/chapters/ch0(N-1)\.md|'"$prev_tail_cmd"'|g' \
            -e 's|<chapter_id>|'"$chapter"'|g' \
            -e 's|v<N>|v'"$ver"'|g' \
            -e 's|ch0(N-1)|'"$prev_chapter"'|g' \
            -e 's|${prev}|'"$prev"'|g' \
            -e 's|${ver}|'"$ver"'|g'
  )"

  local line_count char_count
  line_count="$(printf '%s\n' "$extracted" | wc -l | tr -d ' ')"
  char_count="${#extracted}"
  if (( line_count < 3 || char_count < 200 )); then
    echo "extract_hard_rules: extracted block looks broken for stage=$stage (lines=$line_count chars=$char_count). Check '## 硬纪律' heading in $skill_file" >&2
    return 1
  fi
  printf '%s\n' "$extracted"
}

# extract_shared_guardrails — inline the shared `_shared/guardrails.md` file
# into every stage prompt. The skill-loader only auto-loads the matching
# `chapter-<stage>/SKILL.md`; `_shared/guardrails.md` is never seen unless we
# literally paste it into the prompt. Centralizing the hard numbers (word-count
# range, beat count, longline cadence) here keeps one source of truth.
extract_shared_guardrails() {
  local guardrails_file="$PROJECT_ROOT/.codex/skills/_shared/guardrails.md"
  [[ -f "$guardrails_file" ]] || {
    echo "extract_shared_guardrails: file missing: $guardrails_file" >&2
    return 1
  }
  {
    printf '## 共享 guardrails（_shared/guardrails.md 注入，skill 机制不会自动加载）\n\n'
    cat "$guardrails_file"
  }
}

build_outline_prompt() {
  local chapter="$1"
  local hard_rules
  hard_rules="$(extract_hard_rules outline "$chapter" 1)" || return 1

  cat <<EOF
开始 ${chapter} 的 outline 阶段（outline_v1）。

${hard_rules}

> \`chapter-outline/SKILL.md\` 已通过 skill 机制自动加载；**但 \`read-protocol.md\` 是配套文件，不自动加载**——rebuild 跑完**之后**按需 \`cat .codex/skills/chapter-outline/read-protocol.md\` 读取 Layer 3 详细 schema（§3.2 头部字段 / §3.3 shell 机械拼接 / §3.4 收录范围），不要凭记忆或 markdown 直觉发明格式。

**【Layer 3 头部 schema（必须严格 flat YAML，禁 \`## Meta\` 段、禁 \`- \` 前缀、禁 markdown 语法）】**

\`\`\`
# ${chapter} context snapshot

generated_by: chapter-outline
generated_at: <ISO 8601 timestamp>
outline_version: v1
chapter_id: ${chapter}
volume: <纯数字，例 1；不是 vol1、不是"第一卷">
canon_core_snapshot_hash: <rebuild_snapshots.sh stdout 里的 CANON_CORE_SHA，40 hex>
canon_ext_snapshot_hash: <CANON_EXT_SHA 值，40 hex>
vol_snapshot_hash: <VOL_SHA 值，40 hex>

source_manifest:
  - <path> (<range 说明>)
  - ...

warnings:
  - <string>  # 可空数组

---

## <path> (<range 说明>)
<shell cat/sed 机械拼接原文>

---
\`\`\`

下游 \`snapshot_gate.sh\` 按 awk \`^volume:\` / \`^canon_core_snapshot_hash:\` 等正则抽值；任何一行前面有 \`- \` 或缩进都会匹配失败。

**【正文段（\`---\` 之后）硬纪律：shell 机械拼接，禁 LLM 改写】**

每一段正文必须是：

\`\`\`
{ echo "## <path> (<range>)"; sed -n '<a>,<b>p' <path>; echo; echo '---'; echo; } >> manuscript/chapters/${chapter}/outlines/outline_v1-context.md
\`\`\`

**严禁**先 \`sed -n '1,220p' <file>\` 让 LLM 读一遍再凭记忆写回正文——这是 outline token 翻倍的直接原因。LLM 只负责定哪些文件/哪些 range 入 snapshot，拼接由 shell 直接 append。违反视为 \`redundant_planning_read\`。

本次 invocation 只跑 outline。严格按 .codex/skills/chapter-outline/SKILL.md 与 read-protocol.md 执行：
- 按 read-protocol §一~§三 读 planning / summaries（必须遵守 chapter-segment-map 白名单；越界读必须在 snapshot \`warnings\` 里明文自曝）
- 按 read-protocol §四 落两份同版产物：
  - manuscript/chapters/${chapter}/outlines/outline_v1.md
  - manuscript/chapters/${chapter}/outlines/outline_v1-context.md（snapshot）
- 先落 snapshot 再写 outline；两份缺一不可

${prompt_safety_notice}

完成后只输出一行 JSON，不要加任何解释或附录：
{"chapter":"${chapter}","stage":"outline","status":"completed|failed","version":"v1","reason":"null 或失败原因"}
EOF
}

build_draft_prompt() {
  local chapter="$1" ver="$2"
  local prev=$(( ver - 1 ))
  local mode="${REVISE_MODE:-restructure}"
  local hard_rules guardrails
  hard_rules="$(extract_hard_rules draft "$chapter" "$ver")" || return 1
  guardrails="$(extract_shared_guardrails)" || return 1

  local revise_block=""
  if (( ver > 1 )); then
    if [[ "$mode" == "local" ]]; then
      revise_block=$(cat <<EOF2

**【本轮 revise_mode = local】** 以 version${prev}-anti 为基做局部修。

必读：
- manuscript/chapters/${chapter}/proses/version${prev}-review.md（改稿清单，通过定点 rg 定位 hard_blockers / major_risks / minor_risks / top_actions）
- manuscript/chapters/${chapter}/proses/version${prev}-anti.md（本轮**基准稿**；未被 review flagged 的段落必须逐字保留）

改法纪律：
- 对每条反馈仅改其明确涉及的段落，其他段落**整段复制**保留（不是"改写后措辞一致"，是逐字粘贴）
- 本轮总行数变动 ≤ 20%（超过说明 review 的 revise_mode 判错；失败 reason 填 \`local_mode_overscope\`）
- 保持 v${prev}-anti 的叙事调门、视角、人物声音；不新开场景、不换节拍

EOF2
)
    else
      revise_block=$(cat <<EOF2

**【本轮 revise_mode = restructure】** 依 outline + review 重写，v${prev}-anti 不参与本轮。

必读：
- manuscript/chapters/${chapter}/proses/version${prev}-review.md（改稿清单；hard_blockers / major_risks / top_actions 必须全部落实到本版 raw）

禁读本轮：
- manuscript/chapters/${chapter}/proses/version${prev}-anti.md / version${prev}-raw.md（本轮是重写，不锚 v${prev} 结构；违反 reason \`read_anti_in_restructure_mode\`）

通过定点 rg 定位 review 具体建议条目，不要整读历史版本。

EOF2
)
    fi
  fi

  cat <<EOF
开始 ${chapter} 的 draft 阶段（version${ver}）。

${hard_rules}

${guardrails}

本次 invocation 只跑 draft：
- 输入：门禁返回的 \$CANON_CORE / \$CANON_EXT / \$VOL_CTX / \$CH_CTX + manuscript/chapters/${chapter}/outlines/outline_v1.md（snapshot 即为下游唯一真理源）
- 产出：manuscript/chapters/${chapter}/proses/version${ver}-raw.md
${revise_block}
本阶段是**独立 session**（无 outline 记忆）；门禁成功后按 SKILL.md §本阶段读取硬纪律 做最少读取，定点核对用 rg。

${prompt_safety_notice}

完成后只输出一行 JSON：
{"chapter":"${chapter}","stage":"draft","status":"completed|failed","version":"v${ver}","reason":"null 或失败原因"}
EOF
}

build_humanize_prompt() {
  local chapter="$1" ver="$2"
  local hard_rules
  hard_rules="$(extract_hard_rules humanize "$chapter" "$ver")" || return 1

  cat <<EOF
开始 ${chapter} 的 humanize 阶段（version${ver}）。

${hard_rules}

本次 invocation 只跑 humanize：
- 唯一输入：manuscript/chapters/${chapter}/proses/version${ver}-raw.md
- 唯一输出：manuscript/chapters/${chapter}/proses/version${ver}-anti.md

${prompt_safety_notice}

完成后只输出一行 JSON：
{"chapter":"${chapter}","stage":"humanize","status":"completed|failed","version":"v${ver}","reason":"null 或失败原因"}
EOF
}

build_review_prompt() {
  local chapter="$1" ver="$2"
  local prev=$(( ver - 1 ))
  local hard_rules
  hard_rules="$(extract_hard_rules review "$chapter" "$ver")" || return 1

  local prev_review_line=""
  if (( ver > 1 )); then
    prev_review_line="- 上一版 review：manuscript/chapters/${chapter}/proses/version${prev}-review.md（通过 previous_review_delta 追踪 fixed / unresolved / new；其 stable JSON 的 \`revise_mode\` 已由 runner 注入 \$REVISE_MODE）"
  fi

  cat <<EOF
开始 ${chapter} 的 review 阶段（version${ver}）。

${hard_rules}

打分基准只来自本章 \$CANON_CORE + \$CANON_EXT + \$VOL_CTX + \$CH_CTX + 本章 anti/outline（+ revise 时的上一轮 review）。

本次 invocation 只跑 review。严格按 .codex/skills/chapter-review/SKILL.md 与
.codex/skills/_shared/review-schema.md 执行：
- 输入（门禁成功后再读）：
  - 门禁返回的 \$CANON_CORE / \$CANON_EXT / \$VOL_CTX / \$CH_CTX（snapshot 语境唯一源）
  - manuscript/chapters/${chapter}/proses/version${ver}-anti.md（本版正文，~10-15KB）
  - manuscript/chapters/${chapter}/outlines/outline_v1.md（章节级功能定位 / 本章出场角色清单）
${prev_review_line}
- 产出：manuscript/chapters/${chapter}/proses/version${ver}-review.md（中文评审 + 单块 stable JSON）

本次是**独立 session**（无前序记忆）。按最少读取原则从磁盘取输入：snapshot 走 \`head -n 150\` + \`rg\` 锚点定位 + COLD BOUNDARY 上限局部读；anti / outline_v1 / 上一轮 review（如存在）一次读入内存；**严禁**整读 snapshot、前章产物、planning/summaries 原文件。

${prompt_safety_notice}

完成后只输出一行 JSON（decision 字段决定是否 revise）：
{"chapter":"${chapter}","stage":"review","status":"completed|failed","version":"v${ver}","decision":"pass|revise","article_score":NUMBER,"threshold":NUMBER,"hard_blockers_total":NUMBER,"reason":"null 或失败原因"}
EOF
}

build_summary_prompt() {
  local chapter="$1" ver="$2"
  local hard_rules
  hard_rules="$(extract_hard_rules summary "$chapter" "$ver")" || return 1

  cat <<EOF
开始 ${chapter} 的 summary 阶段（基于批准版 version${ver}）。

${hard_rules}

本次 invocation 只跑 summary。严格按 .codex/skills/chapter-summary/SKILL.md 执行：
- 批准版 review：manuscript/chapters/${chapter}/proses/version${ver}-review.md（decision=pass，stable JSON 是归档主数据源）
- 批准版正文：manuscript/chapters/${chapter}/proses/version${ver}-anti.md（正文 + 标题）
- summaries 三件套 + chapters_info.tsv 做增量

本次是**独立 session**（无前序记忆）。门禁成功后按最少读取原则从磁盘取输入：
  - review.md 整读（~5KB，stable JSON 是归档主数据源）
  - anti.md 取标题行（\`head -n 3\`），正文仅在最终 shell \`cp\` 时使用，不做阅读理解
  - snapshot 仅 \`head -n 20\` 校验头部；不整读
  - dashboards 按 SKILL 定义的锚点局部读（前情压缩尾部 / 近章详细本章段 / 热区尾部）
  - 禁止整读 snapshot / planning/**  / 前章产物

产出按文件类型分流（见 chapter-summary/SKILL.md 步骤 7）：
  - **shell 机械搬运（禁 apply_patch）**：
      cp manuscript/chapters/${chapter}/proses/version${ver}-anti.md manuscript/chapters/${chapter}.md
      printf '%s\n' "<拼好的一行>" >> summaries/chapters_info.tsv
  - **apply_patch 增量编辑**：仅 3 个 dashboard（rolling-summary.md / continuity-dashboard.md / stable-facts-dashboard.md）；每文件 ≤ 1 次、hunk ≤ 30 行、总改动 ≤ 80 行；可合并入同一 apply_patch 调用
  - apply_patch 失败禁同 hash 重试，立即 failed

产物全部落盘后**必须**执行一次 shell：
  ../scripts/archive_chapter.sh . ${chapter}
脚本做 mkdir -p + 3 次 cp 到 snapshot 目录 + 前置 4 文件校验；由 shell 幂等保证，不走 apply_patch，不由模型生成 snapshot 内容。脚本失败即 failed。

${prompt_safety_notice}

完成后只输出一行 JSON：
{"chapter":"${chapter}","stage":"summary","status":"completed|failed","version":"v${ver}","archived":true|false,"reason":"null 或失败原因"}
EOF
}

# ============================================================================
# Stage runner
# ============================================================================

# run_stage <chapter> <stage> <prose_ver>
# Writes prompt, result JSON, and session log under $RUN_DIR.
# On success sets globals:
#   STAGE_RESULT_PATH, STAGE_LOG_PATH, STAGE_SESSION_ID, STAGE_TOKENS
# Returns 0 on codex success + valid JSON, 1 otherwise.
# --- CLI backend helpers -----------------------------------------------------
#
# Each backend helper is invoked by run_stage in a fresh session and is
# responsible for:
#   1. Launching the chosen CLI with the supplied prompt
#   2. Writing a single-line stage-JSON into $result_file
#   3. Writing the session log into $log_file (timestamp-prefixed)
#   4. Setting the following caller locals via dynamic scope:
#        _raw_sid        session id (from CLI output)
#        _raw_tokens     total token count for this stage
# Return 0 on success, non-zero on CLI failure.

_run_codex_stage() {
  local prompt="$1" result="$2" logf="$3" model="$4" effort="$5"
  local cmd=("${CODEX_CMD[@]}" exec -C "$PROJECT_ROOT" --color never)
  [[ -n "$model" ]] && cmd+=(-c "model=\"$model\"")
  [[ -n "$effort" ]] && cmd+=(-c "model_reasoning_effort=\"$effort\"")
  cmd+=(-o "$result" -)

  "${cmd[@]}" < "$prompt" 2>&1 | append_with_timestamps | tee -a "$logf" >/dev/null || return $?

  _raw_sid="$(extract_session_id "$logf")"
  local _tl
  _tl="$(extract_token_metrics "$logf")"
  IFS=$'\t' read -r _raw_tokens _ _ _ _ <<< "$_tl"
  return 0
}

# Render stream-json events (one JSON per stdin line) to human-readable text.
# Unknown / malformed lines are silently dropped. Used to keep the primary
# session.log readable while a sidecar .stream.jsonl preserves the raw events
# for programmatic parsing.
render_claude_stream() {
  jq --unbuffered -r '
    if type != "object" then empty
    elif .type == "system" and .subtype == "init" then
      "═══ session: \(.session_id) | model: \(.model // "?") | cwd: \(.cwd // "?") ═══"
    elif .type == "assistant" then
      (.message.content // [] | .[]
        | if .type == "text" then (.text // "")
          elif .type == "thinking" then "» [thinking] \((.thinking // "") | .[0:160])…"
          elif .type == "tool_use" then "→ \(.name)(\((.input // {}) | tojson | .[0:180]))"
          else empty end)
    elif .type == "user" then
      (.message.content // [] | .[]
        | if .type == "tool_result" then
            (if (.content | type) == "string" then
              "  ← " + ((.content // "") | split("\n")[0] | .[0:200])
             elif (.content | type) == "array" then
              "  ← " + (.content | map(if .type == "text" then (.text // "") else "" end) | join(" ") | .[0:200])
             else "  ← (structured result)" end)
          else empty end)
    elif .type == "result" then
      (if .subtype == "success" then
        "═══ done | in=\(.usage.input_tokens // 0) out=\(.usage.output_tokens // 0) cache_r=\(.usage.cache_read_input_tokens // 0) cache_w=\(.usage.cache_creation_input_tokens // 0) cost=$\(.total_cost_usd // 0) ═══"
       else "═══ FAILED: \(.subtype // "unknown") ═══" end)
    else empty end
  ' 2>/dev/null
}

_run_claude_stage() {
  local prompt="$1" result="$2" logf="$3" model="$4" effort="$5"

  local cmd=("${CLAUDE_CMD[@]}" -p --output-format stream-json --verbose \
             --permission-mode bypassPermissions)
  [[ -n "$model" ]]  && cmd+=(--model "$model")
  [[ -n "$effort" ]] && cmd+=(--effort "$effort")

  local raw_stream="${logf%.log}.stream.jsonl"
  local stderr_log="${logf%.log}.stderr.log"
  : > "$raw_stream"; : > "$stderr_log"

  # Keep the final artifact set parallel to codex: only prompt / result / log.
  # raw_stream and stderr_log are working files for parse/diagnostics; drop
  # them on every return path (success, early fail, parse fail) via RETURN trap.
  # shellcheck disable=SC2064
  trap "rm -f '$raw_stream' '$stderr_log'" RETURN

  # Pipe layout (log-only — terminal stays silent during claude stages):
  #   claude stdout → tee raw_stream → tee fifo → /dev/null
  #                                    └─→ render_full → timestamp → session.log (background)
  # session.log updates in real time; terminal is quiet (the per-chapter banner
  # from the outer runner is enough to see progress).
  local fifo="${logf%.log}.fifo"
  rm -f "$fifo"
  mkfifo "$fifo"
  render_claude_stream < "$fifo" | append_with_timestamps >> "$logf" &
  local log_pid=$!

  set +o pipefail
  ( cd "$PROJECT_ROOT" && "${cmd[@]}" < "$prompt" 2> "$stderr_log" ) \
    | tee "$raw_stream" \
    | tee "$fifo" \
    > /dev/null
  local rc="${PIPESTATUS[0]}"
  set -o pipefail

  wait "$log_pid" 2>/dev/null || true
  rm -f "$fifo"

  if [[ -s "$stderr_log" ]]; then
    { echo; echo "--- stderr ---"; cat "$stderr_log"; } >> "$logf"
  fi
  (( rc != 0 )) && return "$rc"

  # Trust only the session/init event for the real session id — hook events
  # carry their own ephemeral session_id.
  _raw_sid="$(jq -r 'select(.type=="system" and .subtype=="init") | .session_id' < "$raw_stream" 2>/dev/null | head -n 1)"

  # Token total: prompt caching splits claude usage into 4 fields. Only summing
  # input+output (as we used to) underreports by ~30x because the snapshot /
  # outline prefix is almost entirely cache_read on subsequent stages.
  local in_tok out_tok cache_r cache_w
  in_tok="$(jq -sr 'map(select(.type=="result")) | last.usage.input_tokens // 0'              < "$raw_stream" 2>/dev/null)"
  out_tok="$(jq -sr 'map(select(.type=="result")) | last.usage.output_tokens // 0'             < "$raw_stream" 2>/dev/null)"
  cache_r="$(jq -sr 'map(select(.type=="result")) | last.usage.cache_read_input_tokens // 0'   < "$raw_stream" 2>/dev/null)"
  cache_w="$(jq -sr 'map(select(.type=="result")) | last.usage.cache_creation_input_tokens // 0' < "$raw_stream" 2>/dev/null)"
  _raw_tokens=$(( ${in_tok:-0} + ${out_tok:-0} + ${cache_r:-0} + ${cache_w:-0} ))

  # Stream-JSON parsing is multi-layered because claude can fail at several
  # stages: (1) no `result` event at all (CLI crash / interrupted), (2) a
  # non-success result subtype (error_max_turns / error_during_execution), or
  # (3) success with stage JSON wrapped in prose + ```json fence. Each case
  # gets its own reason code so the pipeline report shows the real failure
  # rather than a generic parse error.
  local have_result
  have_result="$(jq -sr 'any(.type=="result")' < "$raw_stream" 2>/dev/null)"
  if [[ "$have_result" != "true" ]]; then
    printf '{"status":"failed","reason":"no_result_event_from_claude"}\n' > "$result"
    return 1
  fi

  local result_subtype
  result_subtype="$(jq -sr 'map(select(.type=="result")) | last.subtype // "unknown"' < "$raw_stream" 2>/dev/null)"
  if [[ "$result_subtype" != "success" ]]; then
    printf '{"status":"failed","reason":"claude_result_%s"}\n' "$result_subtype" > "$result"
    return 1
  fi

  # Slurp the whole stream and keep `.result` intact (may be multi-line — don't
  # `tail -n 1` it, or a closing ```fence would be all that's left).
  local result_text
  result_text="$(jq -sr 'map(select(.type=="result" and .subtype=="success")) | last.result // empty' < "$raw_stream" 2>/dev/null)"

  # Try 1: `.result` is already valid JSON (prompt-compliant output).
  if [[ -n "$result_text" ]] && jq empty <<< "$result_text" >/dev/null 2>&1; then
    printf '%s\n' "$result_text" > "$result"
    return 0
  fi

  # Try 2: strip ```json / ``` fences and retry (handles fenced but otherwise
  # standalone JSON, including multi-line pretty-printed blocks).
  local stripped
  stripped="$(printf '%s' "$result_text" | sed -e 's/^```[a-zA-Z]*$//' -e 's/^```$//' | awk 'NF')"
  if [[ -n "$stripped" ]] && jq empty <<< "$stripped" >/dev/null 2>&1; then
    printf '%s\n' "$stripped" > "$result"
    return 0
  fi

  # Try 3: scan for the last single-line JSON object embedded in prose + fence.
  # Strip inline backticks and leading bullets/quotes so `{...}` / > {...} lines
  # still match. Claude sometimes wraps the final JSON in single backticks.
  local last_json
  last_json="$(printf '%s' "$result_text" \
    | sed -e 's/^```[a-zA-Z]*$//' -e 's/^```$//' \
    | sed -E 's/^[[:space:]]*[>*-][[:space:]]*//' \
    | sed -E 's/^`+//; s/`+$//' \
    | grep -E '^\{.*\}$' | tail -n 1)"
  if [[ -n "$last_json" ]] && jq empty <<< "$last_json" >/dev/null 2>&1; then
    printf '%s\n' "$last_json" > "$result"
    return 0
  fi

  # Try 4: last-resort — extract the last `{...}` substring anywhere in the
  # text (handles cases where JSON is glued to prose on the same line, or
  # wrapped in inline backticks without newlines).
  local extracted
  extracted="$(printf '%s' "$result_text" \
    | tr -d '`' \
    | grep -oE '\{[^{}]*"stage"[^{}]*\}' \
    | tail -n 1)"
  if [[ -n "$extracted" ]] && jq empty <<< "$extracted" >/dev/null 2>&1; then
    printf '%s\n' "$extracted" > "$result"
    return 0
  fi

  printf '{"status":"failed","reason":"malformed_stage_json_from_claude"}\n' > "$result"
  return 1
}

# --- Stage runner -----------------------------------------------------------

run_stage() {
  local chapter="$1" stage="$2" prose_ver="$3"

  local prompt_file="$RUN_DIR/${chapter}.${stage}.v${prose_ver}.prompt.txt"
  local result_file="$RUN_DIR/${chapter}.${stage}.v${prose_ver}.result.json"
  local log_file="$RUN_DIR/${chapter}.${stage}.v${prose_ver}.session.log"

  case "$stage" in
    outline)  build_outline_prompt  "$chapter"           > "$prompt_file" ;;
    draft)    build_draft_prompt    "$chapter" "$prose_ver" > "$prompt_file" ;;
    humanize) build_humanize_prompt "$chapter" "$prose_ver" > "$prompt_file" ;;
    review)   build_review_prompt   "$chapter" "$prose_ver" > "$prompt_file" ;;
    summary)  build_summary_prompt  "$chapter" "$prose_ver" > "$prompt_file" ;;
    *) echo "Unknown stage: $stage" >&2; return 1 ;;
  esac

  local effort model stage_cli
  case "$stage" in
    outline)  effort="$OUTLINE_EFFORT";  model="$OUTLINE_MODEL";  stage_cli="$OUTLINE_CLI" ;;
    draft)    effort="$DRAFT_EFFORT";    model="$DRAFT_MODEL";    stage_cli="$DRAFT_CLI" ;;
    humanize) effort="$HUMANIZE_EFFORT"; model="$HUMANIZE_MODEL"; stage_cli="$HUMANIZE_CLI" ;;
    review)   effort="$REVIEW_EFFORT";   model="$REVIEW_MODEL";   stage_cli="$REVIEW_CLI" ;;
    summary)  effort="$SUMMARY_EFFORT";  model="$SUMMARY_MODEL";  stage_cli="$SUMMARY_CLI" ;;
  esac

  local _raw_sid="" _raw_tokens="0"
  local stage_start stage_end stage_elapsed rc
  stage_start="$(date +%s)"
  : > "$log_file"
  case "$stage_cli" in
    codex)   _run_codex_stage  "$prompt_file" "$result_file" "$log_file" "$model" "$effort"; rc=$? ;;
    claude)  _run_claude_stage "$prompt_file" "$result_file" "$log_file" "$model" "$effort"; rc=$? ;;
    *)       echo "Unknown CLI backend for stage $stage: $stage_cli" >&2; return 1 ;;
  esac
  stage_end="$(date +%s)"
  stage_elapsed=$(( stage_end - stage_start ))

  if (( rc != 0 )); then
    echo "[$(timestamp)] stage=${stage} v${prose_ver} FAILED after $(format_duration "$stage_elapsed") (cli=$stage_cli); see $(display_path "$log_file")" >&2
    return 1
  fi

  if ! jq empty "$result_file" >/dev/null 2>&1; then
    echo "Invalid JSON from stage=${stage} v${prose_ver} (cli=$stage_cli): $(display_path "$result_file")" >&2
    return 1
  fi

  local sid="$_raw_sid"
  [[ -n "$sid" ]] || { echo "Missing session id (stage=${stage}, cli=$stage_cli)" >&2; return 1; }

  STAGE_RESULT_PATH="$result_file"
  STAGE_LOG_PATH="$log_file"
  STAGE_SESSION_ID="$sid"
  STAGE_TOKENS="${_raw_tokens:-0}"
  STAGE_ELAPSED="$stage_elapsed"

  # Gate check: a stage whose JSON reports status != completed is a hard
  # failure, regardless of any other fields (e.g. review with status=failed +
  # decision=revise must NOT trigger another revise round — that is how we
  # leaked gate_fail past the first stage and ran 3 useless drafts).
  local _stage_status
  _stage_status=$(jq -r '.status // "failed"' "$result_file" 2>/dev/null || echo failed)
  if [[ "$_stage_status" != "completed" ]]; then
    return 1
  fi
  return 0
}

# ============================================================================
# Chapter driver
# ============================================================================

print_block_header "Batch (ch$(printf '%03d' "$START_CHAPTER") -> ch$(printf '%03d' "$END_CHAPTER"))"
echo "Working dir: $(display_path "$PROJECT_ROOT")"
echo "Output dir:  $(display_path "$RUN_DIR")"
echo "Preset:      $PRESET_NAME  ($(display_path "$PRESET_PATH"))"
echo "Stages:"
print_stage_overview_line outline  "$OUTLINE_CLI"  "$OUTLINE_MODEL"  "$OUTLINE_EFFORT"
print_stage_overview_line draft    "$DRAFT_CLI"    "$DRAFT_MODEL"    "$DRAFT_EFFORT"
print_stage_overview_line humanize "$HUMANIZE_CLI" "$HUMANIZE_MODEL" "$HUMANIZE_EFFORT"
print_stage_overview_line review   "$REVIEW_CLI"   "$REVIEW_MODEL"   "$REVIEW_EFFORT"
print_stage_overview_line summary  "$SUMMARY_CLI"  "$SUMMARY_MODEL"  "$SUMMARY_EFFORT"
echo "Max review retries: $MAX_REVIEW_RETRIES"
print_block_footer

printf 'chapter\ttokens\tstatus\trounds\telapsed\tstages\tskills\n' > "$REPORT_FILE"

run_chapter() {
  local chapter="$1"
  local prose_ver=1 review_rounds=1 chapter_tokens=0
  local review_passed=0
  local -a stages_run=() skills_run=() revise_modes_arr=()
  local final_status="failed" final_reason="unknown"
  # Reset revise mode each chapter; ver=1 draft ignores it anyway.
  unset REVISE_MODE

  add_skill() {
    local name="chapter-$1" already
    if (( ${#skills_run[@]} > 0 )); then
      for already in "${skills_run[@]}"; do
        [[ "$already" == "$name" ]] && return
      done
    fi
    skills_run+=("$name")
  }

  run_and_record() {
    # args: stage prose_ver
    local _stage="$1" _ver="$2"
    local _stage_cli _stage_model _stage_effort _stage_suffix=""
    case "$_stage" in
      outline)
        _stage_cli="$OUTLINE_CLI"
        _stage_model="$OUTLINE_MODEL"
        _stage_effort="$OUTLINE_EFFORT"
        ;;
      draft)
        _stage_cli="$DRAFT_CLI"
        _stage_model="$DRAFT_MODEL"
        _stage_effort="$DRAFT_EFFORT"
        ;;
      humanize)
        _stage_cli="$HUMANIZE_CLI"
        _stage_model="$HUMANIZE_MODEL"
        _stage_effort="$HUMANIZE_EFFORT"
        _stage_suffix=" (sandbox)"
        ;;
      review)
        _stage_cli="$REVIEW_CLI"
        _stage_model="$REVIEW_MODEL"
        _stage_effort="$REVIEW_EFFORT"
        ;;
      summary)
        _stage_cli="$SUMMARY_CLI"
        _stage_model="$SUMMARY_MODEL"
        _stage_effort="$SUMMARY_EFFORT"
        ;;
    esac
    print_stage_start_line "$chapter" "$_stage" "$_ver" "$_stage_cli" "$_stage_model" "$_stage_effort" "$_stage_suffix"
    if ! run_stage "$chapter" "$_stage" "$_ver"; then
      return 1
    fi
    chapter_tokens=$(( chapter_tokens + STAGE_TOKENS ))
    stages_run+=("${_stage}:v${_ver}")
    add_skill "$_stage"
    print_stage_done_line "$chapter" "$STAGE_TOKENS" "$(format_duration "$STAGE_ELAPSED")"
    return 0
  }

  # Stage 1: outline
  if ! run_and_record outline 1; then
    final_reason="outline_failed"
  else
    # Main revise loop: draft → humanize(sandbox) → review
    while :; do
      if ! run_and_record draft "$prose_ver"; then
        final_reason="draft_v${prose_ver}_failed"; break
      fi
      # Draft length gate: re-run draft if raw body char count falls outside
      # review's hard range [4000, 5500]. One extra draft (~80k token) is far
      # cheaper than a full restructure round (~1M+ token) triggered later by
      # review's length_out_of_range. Bounded retries; on exhaustion we fall
      # through and let review do its job.
      local _draft_low=4000 _draft_high=5500 _draft_max_retries=2
      local _draft_retries=0 _body_chars=""
      local _body_chars_sh="$PROJECT_ROOT/.codex/skills/_shared/body_chars.sh"
      local _raw_file="$PROJECT_ROOT/manuscript/chapters/${chapter}/proses/version${prose_ver}-raw.md"
      while [[ -x "$_body_chars_sh" && -f "$_raw_file" ]]; do
        _body_chars="$(bash "$_body_chars_sh" "$_raw_file" 2>/dev/null || echo 0)"
        if (( _body_chars >= _draft_low && _body_chars <= _draft_high )); then
          break
        fi
        if (( _draft_retries >= _draft_max_retries )); then
          echo "[$(timestamp)] [${chapter}] [warn] draft v${prose_ver} body=${_body_chars} out of [${_draft_low},${_draft_high}] after ${_draft_retries} retries; proceeding — review will judge" >&2
          break
        fi
        _draft_retries=$(( _draft_retries + 1 ))
        echo "[$(timestamp)] [${chapter}] [warn] draft v${prose_ver} body=${_body_chars} out of [${_draft_low},${_draft_high}]; retry ${_draft_retries}/${_draft_max_retries}" >&2
        mv "$_raw_file" "${_raw_file%.md}.rejected-${_draft_retries}.md" 2>/dev/null || rm -f "$_raw_file"
        if ! run_and_record draft "$prose_ver"; then
          final_reason="draft_v${prose_ver}_failed"; break 2
        fi
      done
      if ! run_and_record humanize "$prose_ver"; then
        final_reason="humanize_v${prose_ver}_failed"; break
      fi
      if ! run_and_record review "$prose_ver"; then
        final_reason="review_v${prose_ver}_failed"; break
      fi

      local decision
      decision="$(jq -r '.decision // "null"' "$STAGE_RESULT_PATH")"
      print_stage_result_line "$chapter" review "$prose_ver" "decision=${decision}"
      case "$decision" in
        pass)
          review_passed=1
          break
          ;;
        revise)
          if (( review_rounds > MAX_REVIEW_RETRIES )); then
            final_reason="review_retry_limit_reached"
            break
          fi
          # Extract revise_mode from just-completed review's JSON block; default to
          # "restructure" on any parse failure or unknown value (safe fallback).
          local _rv_mode _rv_md
          _rv_md="$PROJECT_ROOT/manuscript/chapters/${chapter}/proses/version${prose_ver}-review.md"
          _rv_mode="$(
            awk '/^```json/{flag=1; next} /^```$/{flag=0} flag' "$_rv_md" 2>/dev/null \
              | jq -r '.revise_mode // "restructure"' 2>/dev/null
          )"
          if [[ "$_rv_mode" != "local" && "$_rv_mode" != "restructure" ]]; then
            echo "[$(timestamp)] [${chapter}] [warn] revise_mode unresolved ('$_rv_mode'); falling back to restructure" >&2
            _rv_mode="restructure"
          fi
          revise_modes_arr+=("$_rv_mode")
          export REVISE_MODE="$_rv_mode"
          review_rounds=$(( review_rounds + 1 ))
          prose_ver=$(( prose_ver + 1 ))
          print_block_divider
          echo "[$(timestamp)] [${chapter}] ==> entering revise round ${review_rounds} (v${prose_ver}, mode=${_rv_mode})"
          continue
          ;;
        *)
          final_reason="review_decision_unexpected:${decision}"
          break
          ;;
      esac
    done

    if (( review_passed )); then
      if ! run_and_record summary "$prose_ver"; then
        final_reason="summary_v${prose_ver}_failed"
      else
        final_status="completed"
        final_reason="null"
      fi
    fi
  fi

  CHAPTER_TOKENS="$chapter_tokens"
  CHAPTER_STATUS="$final_status"
  CHAPTER_REASON="$final_reason"
  CHAPTER_REVIEW_ROUNDS="$review_rounds"
  if (( ${#stages_run[@]} > 0 )); then
    CHAPTER_STAGES_CSV="$(IFS=,; echo "${stages_run[*]}")"
  else
    CHAPTER_STAGES_CSV=""
  fi
  if (( ${#skills_run[@]} > 0 )); then
    CHAPTER_SKILLS_CSV="chapter-pipeline,$(IFS=,; echo "${skills_run[*]}")"
  else
    CHAPTER_SKILLS_CSV="chapter-pipeline"
  fi
  if (( ${#revise_modes_arr[@]} > 0 )); then
    CHAPTER_REVISE_MODES_CSV="$(IFS=,; echo "${revise_modes_arr[*]}")"
  else
    CHAPTER_REVISE_MODES_CSV=""
  fi
}

# ============================================================================
# Batch loop
# ============================================================================

for chapter_num in $(seq "$START_CHAPTER" "$END_CHAPTER"); do
  chapter="$(printf 'ch%03d' "$chapter_num")"
  chapter_title="Chapter $chapter"
  print_block_header "$chapter_title"
  echo "[$(timestamp)] STATUS: Starting"
  print_block_divider

  start_ts="$(date +%s)"
  CHAPTER_TOKENS=0
  CHAPTER_STATUS="failed"
  CHAPTER_REASON="null"
  CHAPTER_REVIEW_ROUNDS=1
  CHAPTER_STAGES_CSV=""
  CHAPTER_SKILLS_CSV="chapter-pipeline"
  CHAPTER_REVISE_MODES_CSV=""

  run_chapter "$chapter" || true
  end_ts="$(date +%s)"
  elapsed=$(( end_ts - start_ts ))
  formatted_elapsed="$(format_duration "$elapsed")"

  final_result_file="$RUN_DIR/${chapter}.result.json"
  jq -n \
    --arg chapter "$chapter" \
    --arg status "$CHAPTER_STATUS" \
    --argjson rounds "$CHAPTER_REVIEW_ROUNDS" \
    --arg stages_csv "$CHAPTER_STAGES_CSV" \
    --arg skills_csv "$CHAPTER_SKILLS_CSV" \
    --arg revise_modes_csv "$CHAPTER_REVISE_MODES_CSV" \
    --arg reason "$CHAPTER_REASON" \
    --arg tokens "$CHAPTER_TOKENS" \
    --arg elapsed "$formatted_elapsed" \
    '{
      chapter: $chapter,
      status: $status,
      rounds: $rounds,
      tokens: ($tokens | tonumber),
      elapsed: $elapsed,
      stages: (if $stages_csv == "" then [] else ($stages_csv | split(",")) end),
      skills: (if $skills_csv == "" then [] else ($skills_csv | split(",")) end),
      revise_modes: (if $revise_modes_csv == "" then [] else ($revise_modes_csv | split(",")) end),
      reason: (if $reason == "null" then null else $reason end)
    }' > "$final_result_file"

  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$chapter" "$CHAPTER_TOKENS" "$CHAPTER_STATUS" "$CHAPTER_REVIEW_ROUNDS" \
    "$formatted_elapsed" "$CHAPTER_STAGES_CSV" "$CHAPTER_SKILLS_CSV" >> "$REPORT_FILE"

  print_block_divider
  echo "[$(timestamp)] STATUS: $(capitalize_first "$CHAPTER_STATUS")"
  echo "tokens: $CHAPTER_TOKENS | rounds: $CHAPTER_REVIEW_ROUNDS | elapsed: $formatted_elapsed | reason: $CHAPTER_REASON"
  echo "stages: $CHAPTER_STAGES_CSV"
  print_block_footer

  if [[ "$CHAPTER_STATUS" != "completed" ]]; then
    echo "Batch stopped at $chapter | reason: $CHAPTER_REASON"
    cat "$final_result_file"
    exit 1
  fi
done

print_block_header "Batch Summary"
echo "Batch finished successfully."
echo
echo "Results are in $(display_path "$RUN_DIR")"
column -ts $'\t' "$REPORT_FILE"
print_block_footer
