#!/usr/bin/env bash
# run_chapters_core.sh — per-stage codex orchestrator with session resume.
#
# Drives the chapter pipeline as a shell-managed state machine:
#     outline → draft → humanize → review [revise → draft → ...] → summary
#
# Session topology:
#   - main session: outline → draft → review → summary (resume chain)
#   - humanize:     fresh session per call (contract-enforced sandbox)
#
# Per-stage model and reasoning effort are independently configurable.
# chapter-pipeline/SKILL.md documents the contracts each stage honors; this
# script owns orchestration, version numbering, retry limits, and session IDs.

set -euo pipefail

# ============================================================================
# Defaults (overridable via env or CLI flags)
# ============================================================================

DEFAULT_OUTLINE_EFFORT="medium"
DEFAULT_DRAFT_EFFORT="high"
DEFAULT_HUMANIZE_EFFORT="low"
DEFAULT_REVIEW_EFFORT="high"
DEFAULT_SUMMARY_EFFORT="low"
DEFAULT_OUTLINE_MODEL=""
DEFAULT_DRAFT_MODEL=""
DEFAULT_HUMANIZE_MODEL=""
DEFAULT_REVIEW_MODEL=""
DEFAULT_SUMMARY_MODEL=""
DEFAULT_MAX_REVIEW_RETRIES=2
DEFAULT_CLI="codex"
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
  DEFAULT_CLI                  codex | claude
  DEFAULT_OUTLINE_EFFORT       low | medium | high | xhigh
  DEFAULT_DRAFT_EFFORT         ...
  DEFAULT_HUMANIZE_EFFORT      ...
  DEFAULT_REVIEW_EFFORT        ...
  DEFAULT_SUMMARY_EFFORT       ...
  DEFAULT_<STAGE>_MODEL        backend-recognized model id, or empty for default
  DEFAULT_MAX_REVIEW_RETRIES   non-negative integer

Claude mode maps effort → thinking keyword:
  low → (none)   medium → think
  high → think harder   xhigh → ultrathink
(Claude's thinking budget caps ≈32K, so high ≈ xhigh.)

Env vars (runtime plumbing only; not config):
  NOVEL_PRESET, NOVEL_PROJECT_ROOT, NOVEL_RUN_BASE_DIR

Built-in presets (scripts/presets/):
  standard         — codex, balanced, max_review_retries=2 (default)
  fast             — codex, low effort, no retries (dev/smoke)
  deep-review      — codex, xhigh review, max_review_retries=3 (quality-first)
  claude-standard  — claude, opus/sonnet/haiku per stage

Copy a preset to tune it:
  cp scripts/presets/standard.conf scripts/presets/my-setup.conf
  $EDITOR scripts/presets/my-setup.conf
  ./scripts/run_chapters.sh 7 7 --preset my-setup
EOF
}

validate_effort() {
  # claude supports max in addition to the shared 4 levels; codex will
  # reject max at runtime if a codex preset tries to use it.
  local value="$1"
  case "$value" in
    low|medium|high|xhigh|max) ;;
    *) echo "Invalid effort: $value (expected low|medium|high|xhigh|max)" >&2; exit 1 ;;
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
# Preset resolution (DEFAULT_* overrides; CLI/env still wins later)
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
# All per-stage values come from the preset file (DEFAULT_*). CLI surface
# is intentionally tiny; edit a preset conf to tune model/effort.
# ============================================================================

OUTLINE_EFFORT="$DEFAULT_OUTLINE_EFFORT"
DRAFT_EFFORT="$DEFAULT_DRAFT_EFFORT"
HUMANIZE_EFFORT="$DEFAULT_HUMANIZE_EFFORT"
REVIEW_EFFORT="$DEFAULT_REVIEW_EFFORT"
SUMMARY_EFFORT="$DEFAULT_SUMMARY_EFFORT"

OUTLINE_MODEL="$DEFAULT_OUTLINE_MODEL"
DRAFT_MODEL="$DEFAULT_DRAFT_MODEL"
HUMANIZE_MODEL="$DEFAULT_HUMANIZE_MODEL"
REVIEW_MODEL="$DEFAULT_REVIEW_MODEL"
SUMMARY_MODEL="$DEFAULT_SUMMARY_MODEL"

MAX_REVIEW_RETRIES="$DEFAULT_MAX_REVIEW_RETRIES"
CLI="$DEFAULT_CLI"

for e in "$OUTLINE_EFFORT" "$DRAFT_EFFORT" "$HUMANIZE_EFFORT" "$REVIEW_EFFORT" "$SUMMARY_EFFORT"; do
  validate_effort "$e"
done
[[ "$MAX_REVIEW_RETRIES" =~ ^[0-9]+$ ]] || {
  echo "Invalid DEFAULT_MAX_REVIEW_RETRIES in preset '$PRESET_NAME': '$MAX_REVIEW_RETRIES'" >&2; exit 1
}
case "$CLI" in
  codex|claude) ;;
  *) echo "Invalid DEFAULT_CLI in preset '$PRESET_NAME': '$CLI' (expected codex|claude)" >&2; exit 1 ;;
esac
if [[ "$CLI" == "claude" ]] && ! command -v claude >/dev/null 2>&1; then
  echo "CLI=claude but 'claude' not found on PATH" >&2; exit 1
fi
if [[ "$CLI" == "codex" ]] && ! command -v codex >/dev/null 2>&1; then
  echo "CLI=codex but 'codex' not found on PATH" >&2; exit 1
fi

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

build_outline_prompt() {
  local chapter="$1"
  cat <<EOF
开始 ${chapter} 的 outline 阶段（outline_v1）。

本次 invocation 只跑 outline。严格按 .codex/skills/chapter-outline/SKILL.md 与
.codex/skills/chapter-outline/read-protocol.md 执行：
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
  local revise_block=""
  if (( ver > 1 )); then
    revise_block=$(cat <<EOF2

本次是 revise 后的 v${ver}，不得当自由重写：
- 必读：manuscript/chapters/${chapter}/proses/version${prev}-review.md
- 中文评审正文 + stable JSON 的 \`hard_blockers\` / \`major_risks\` / \`minor_risks\` / \`top_actions\` 必须全部落实到本版 raw
- 通过定点 rg 定位具体建议条目，不要整读历史版本

EOF2
)
  fi
  cat <<EOF
开始 ${chapter} 的 draft 阶段（version${ver}）。

本次 invocation 只跑 draft。按 .codex/skills/chapter-draft/SKILL.md 执行：
- 输入：manuscript/chapters/${chapter}/outlines/outline_v1.md + outline_v1-context.md（snapshot 即为下游唯一真理源，禁读 planning/summaries 原文件）
- 产出：manuscript/chapters/${chapter}/proses/version${ver}-raw.md
${revise_block}
本次沿用主 session（outline 阶段已在内存中）；不要重新 sed / cat 整读 snapshot，定点核对用 rg。

${prompt_safety_notice}

完成后只输出一行 JSON：
{"chapter":"${chapter}","stage":"draft","status":"completed|failed","version":"v${ver}","reason":"null 或失败原因"}
EOF
}

build_humanize_prompt() {
  local chapter="$1" ver="$2"
  cat <<EOF
开始 ${chapter} 的 humanize 阶段（version${ver}）。

本次 invocation 只跑 humanize。严格按 .codex/skills/chapter-humanize/SKILL.md 执行：
- 唯一输入：manuscript/chapters/${chapter}/proses/version${ver}-raw.md
- 唯一输出：manuscript/chapters/${chapter}/proses/version${ver}-anti.md
- 只做去 AI 腔 + 修辞清洗；**不**补剧情、场景、设定或事实判断
- humanizer-zh 由 skill 机制自然加载，不要手工 sed/cat 源文件

本次是**独立 session 沙盒**，没有任何前置阶段记忆——这一隔离是流水线设计的核心。绝对禁读路径（违反即 failed，必须在 reason 中明文自曝）：
- planning/**
- summaries/**
- manuscript/chapters/${chapter}/outlines/**
- 其他章节的任何产物
- 本章旧版 version* 文件（仅限本版 raw）
- 任何 ../ 跨出小说根的路径（含 ../.codex/skills/** / ../NovelTemplate/** / 兄弟小说目录）

${prompt_safety_notice}

完成后只输出一行 JSON：
{"chapter":"${chapter}","stage":"humanize","status":"completed|failed","version":"v${ver}","reason":"null 或失败原因"}
EOF
}

build_review_prompt() {
  local chapter="$1" ver="$2"
  local prev=$(( ver - 1 ))
  local prev_review_line=""
  if (( ver > 1 )); then
    prev_review_line="- 上一版 review：manuscript/chapters/${chapter}/proses/version${prev}-review.md（通过 previous_review_delta 追踪 fixed / unresolved / new）"
  fi
  cat <<EOF
开始 ${chapter} 的 review 阶段（version${ver}）。

本次 invocation 只跑 review。严格按 .codex/skills/chapter-review/SKILL.md 与
.codex/skills/_shared/review-schema.md 执行：
- 输入：
  - manuscript/chapters/${chapter}/proses/version${ver}-anti.md（本版正文，~10-15KB）
  - manuscript/chapters/${chapter}/outlines/outline_v1-context.md（snapshot；只读 HOT 段，COLD BOUNDARY 之后禁载）
  - manuscript/chapters/${chapter}/outlines/outline_v1.md（章节级功能定位 / 本章出场角色清单）
${prev_review_line}
- 产出：manuscript/chapters/${chapter}/proses/version${ver}-review.md（中文评审 + 单块 stable JSON）

本次是**独立 session**（无前序记忆）。按最少读取原则从磁盘取输入：snapshot 走 \`head -n 150\` + \`rg\` 锚点定位 + COLD BOUNDARY 上限局部读；anti / outline_v${ver} / 上一轮 review（如存在）一次读入内存；**严禁**整读 snapshot、前章产物、planning/summaries 原文件。

${prompt_safety_notice}

完成后只输出一行 JSON（decision 字段决定是否 revise）：
{"chapter":"${chapter}","stage":"review","status":"completed|failed","version":"v${ver}","decision":"pass|revise","article_score":NUMBER,"threshold":NUMBER,"hard_blockers_total":NUMBER,"reason":"null 或失败原因"}
EOF
}

build_summary_prompt() {
  local chapter="$1" ver="$2"
  cat <<EOF
开始 ${chapter} 的 summary 阶段（基于批准版 version${ver}）。

本次 invocation 只跑 summary。严格按 .codex/skills/chapter-summary/SKILL.md 执行：
- 批准版 review：manuscript/chapters/${chapter}/proses/version${ver}-review.md（decision=pass，stable JSON 是归档主数据源）
- 批准版正文：manuscript/chapters/${chapter}/proses/version${ver}-anti.md（正文 + 标题）
- summaries 三件套 + chapters_info.tsv 做增量

本次是**独立 session**（无前序记忆）。按最少读取原则从磁盘取输入：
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

# run_stage <chapter> <stage> <prose_ver> <session_mode> [<session_id>]
#   session_mode: new | resume
# Writes prompt, result JSON, and session log under $RUN_DIR.
# On success sets globals:
#   STAGE_RESULT_PATH, STAGE_LOG_PATH, STAGE_SESSION_ID, STAGE_TOKENS
# Returns 0 on codex success + valid JSON, 1 otherwise.
# --- CLI backend helpers -----------------------------------------------------
#
# Each backend helper is invoked by run_stage and is responsible for:
#   1. Launching the chosen CLI with the supplied prompt
#   2. Writing a single-line stage-JSON into $result_file
#   3. Writing the session log into $log_file (timestamp-prefixed)
#   4. Setting the following caller locals via dynamic scope:
#        _raw_sid        session id (from CLI output)
#        _raw_tokens     total token count for this stage
# Return 0 on success, non-zero on CLI failure.

_run_codex_stage() {
  local prompt="$1" result="$2" logf="$3" mode="$4" sid="$5" model="$6" effort="$7"
  local cmd
  if [[ "$mode" == "resume" ]]; then
    [[ -n "$sid" ]] || { echo "_run_codex_stage: resume mode requires session_id" >&2; return 1; }
    cmd=("${CODEX_CMD[@]}" exec resume)
  else
    cmd=("${CODEX_CMD[@]}" exec -C "$PROJECT_ROOT" --color never)
  fi
  [[ -n "$model" ]] && cmd+=(-c "model=\"$model\"")
  [[ -n "$effort" ]] && cmd+=(-c "model_reasoning_effort=\"$effort\"")
  cmd+=(-o "$result")
  [[ "$mode" == "resume" ]] && cmd+=("$sid")
  cmd+=(-)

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
        "═══ done | in=\(.usage.input_tokens // 0) out=\(.usage.output_tokens // 0) cost=$\(.total_cost_usd // 0) ═══"
       else "═══ FAILED: \(.subtype // "unknown") ═══" end)
    else empty end
  ' 2>/dev/null
}

_run_claude_stage() {
  local prompt="$1" result="$2" logf="$3" mode="$4" sid="$5" model="$6" effort="$7"

  local cmd=("${CLAUDE_CMD[@]}" -p --output-format stream-json --verbose \
             --permission-mode bypassPermissions)
  [[ -n "$model" ]]  && cmd+=(--model "$model")
  [[ -n "$effort" ]] && cmd+=(--effort "$effort")
  if [[ "$mode" == "resume" ]]; then
    [[ -n "$sid" ]] || { echo "_run_claude_stage: resume mode requires session_id" >&2; return 1; }
    cmd+=(--resume "$sid")
  fi

  local raw_stream="${logf%.log}.stream.jsonl"
  local stderr_log="${logf%.log}.stderr.log"
  : > "$raw_stream"; : > "$stderr_log"

  # Pipe layout:
  #   claude stdout → tee raw_stream → render → timestamp → logf
  #   claude stderr → stderr_log (kept separate so jq doesn't choke on it)
  set +o pipefail
  ( cd "$PROJECT_ROOT" && "${cmd[@]}" < "$prompt" 2> "$stderr_log" ) \
    | tee "$raw_stream" \
    | render_claude_stream \
    | append_with_timestamps \
    | tee -a "$logf"
  local rc="${PIPESTATUS[0]}"
  set -o pipefail
  if [[ -s "$stderr_log" ]]; then
    { echo; echo "--- stderr ---"; cat "$stderr_log"; } >> "$logf"
  fi
  (( rc != 0 )) && return "$rc"

  # Only trust the session/init event for the real session id — hook events
  # carry their own (ephemeral) session_id that is not resumable.
  _raw_sid="$(jq -r 'select(.type=="system" and .subtype=="init") | .session_id' < "$raw_stream" 2>/dev/null | head -n 1)"

  local in_tok out_tok
  in_tok="$(jq -r 'select(.type=="result") | (.usage.input_tokens // 0)' < "$raw_stream" 2>/dev/null | tail -n 1)"
  out_tok="$(jq -r 'select(.type=="result") | (.usage.output_tokens // 0)' < "$raw_stream" 2>/dev/null | tail -n 1)"
  _raw_tokens=$(( ${in_tok:-0} + ${out_tok:-0} ))

  local result_text
  result_text="$(jq -r 'select(.type=="result" and .subtype=="success") | .result // empty' < "$raw_stream" 2>/dev/null | tail -n 1)"

  if [[ -n "$result_text" ]] && jq empty <<< "$result_text" >/dev/null 2>&1; then
    printf '%s\n' "$result_text" > "$result"
  else
    local last_json
    last_json="$(printf '%s' "$result_text" | grep -E '^\{.*\}$' | tail -n 1)"
    if [[ -n "$last_json" ]] && jq empty <<< "$last_json" >/dev/null 2>&1; then
      printf '%s\n' "$last_json" > "$result"
    else
      printf '{"status":"failed","reason":"malformed_stage_json_from_claude"}\n' > "$result"
      return 1
    fi
  fi
  return 0
}

# --- Stage runner -----------------------------------------------------------

run_stage() {
  local chapter="$1" stage="$2" prose_ver="$3" session_mode="$4" session_id="${5:-}"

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

  local effort model
  case "$stage" in
    outline)  effort="$OUTLINE_EFFORT";  model="$OUTLINE_MODEL" ;;
    draft)    effort="$DRAFT_EFFORT";    model="$DRAFT_MODEL" ;;
    humanize) effort="$HUMANIZE_EFFORT"; model="$HUMANIZE_MODEL" ;;
    review)   effort="$REVIEW_EFFORT";   model="$REVIEW_MODEL" ;;
    summary)  effort="$SUMMARY_EFFORT";  model="$SUMMARY_MODEL" ;;
  esac

  local _raw_sid="" _raw_tokens="0"
  local stage_start stage_end stage_elapsed rc
  stage_start="$(date +%s)"
  : > "$log_file"
  case "$CLI" in
    codex)   _run_codex_stage  "$prompt_file" "$result_file" "$log_file" "$session_mode" "$session_id" "$model" "$effort"; rc=$? ;;
    claude)  _run_claude_stage "$prompt_file" "$result_file" "$log_file" "$session_mode" "$session_id" "$model" "$effort"; rc=$? ;;
    *)       echo "Unknown CLI backend: $CLI" >&2; return 1 ;;
  esac
  stage_end="$(date +%s)"
  stage_elapsed=$(( stage_end - stage_start ))

  if (( rc != 0 )); then
    echo "[$(timestamp)] stage=${stage} v${prose_ver} FAILED after $(format_duration "$stage_elapsed") (cli=$CLI); see $(display_path "$log_file")" >&2
    return 1
  fi

  if ! jq empty "$result_file" >/dev/null 2>&1; then
    echo "Invalid JSON from stage=${stage} v${prose_ver} (cli=$CLI): $(display_path "$result_file")" >&2
    return 1
  fi

  local sid="$_raw_sid"
  if [[ "$session_mode" == "resume" ]]; then
    if [[ -n "$sid" && "$sid" != "$session_id" ]]; then
      echo "Session id drift in resume (cli=$CLI): expected $session_id, got $sid" >&2
      return 1
    fi
    sid="$session_id"
  else
    [[ -n "$sid" ]] || { echo "Missing session id from new session (stage=${stage}, cli=$CLI)" >&2; return 1; }
  fi

  local t_total="${_raw_tokens:-0}"

  STAGE_RESULT_PATH="$result_file"
  STAGE_LOG_PATH="$log_file"
  STAGE_SESSION_ID="$sid"
  STAGE_TOKENS="${t_total:-0}"
  STAGE_ELAPSED="$stage_elapsed"
  return 0
}

# ============================================================================
# Chapter driver
# ============================================================================

print_block_header "Batch (ch$(printf '%03d' "$START_CHAPTER") -> ch$(printf '%03d' "$END_CHAPTER"))"
echo "Working dir: $(display_path "$PROJECT_ROOT")"
echo "Output dir:  $(display_path "$RUN_DIR")"
echo "CLI: $CLI  |  Preset: $PRESET_NAME  ($(display_path "$PRESET_PATH"))"
echo "Stages:  outline/$OUTLINE_EFFORT${OUTLINE_MODEL:+:$OUTLINE_MODEL}  draft/$DRAFT_EFFORT${DRAFT_MODEL:+:$DRAFT_MODEL}  humanize/$HUMANIZE_EFFORT${HUMANIZE_MODEL:+:$HUMANIZE_MODEL}  review/$REVIEW_EFFORT${REVIEW_MODEL:+:$REVIEW_MODEL}  summary/$SUMMARY_EFFORT${SUMMARY_MODEL:+:$SUMMARY_MODEL}"
echo "Max review retries: $MAX_REVIEW_RETRIES"
print_block_footer

printf 'chapter\ttokens\tstatus\trounds\telapsed\tstages\tskills\n' > "$REPORT_FILE"

run_chapter() {
  local chapter="$1"
  local main_sid="" prose_ver=1 review_rounds=1 chapter_tokens=0
  local review_passed=0
  local -a stages_run=() skills_run=()
  local final_status="failed" final_reason="unknown"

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
    # args: stage prose_ver session_mode [session_id]
    local _stage="$1" _ver="$2" _mode="$3" _sid="${4:-}"
    local _model_effort
    case "$_stage" in
      outline)  _model_effort="$OUTLINE_EFFORT${OUTLINE_MODEL:+ / $OUTLINE_MODEL}" ;;
      draft)    _model_effort="$DRAFT_EFFORT${DRAFT_MODEL:+ / $DRAFT_MODEL}" ;;
      humanize) _model_effort="$HUMANIZE_EFFORT${HUMANIZE_MODEL:+ / $HUMANIZE_MODEL} (sandbox)" ;;
      review)   _model_effort="$REVIEW_EFFORT${REVIEW_MODEL:+ / $REVIEW_MODEL}" ;;
      summary)  _model_effort="$SUMMARY_EFFORT${SUMMARY_MODEL:+ / $SUMMARY_MODEL}" ;;
    esac
    echo "[$(timestamp)] [${chapter}] ${_stage} v${_ver} | ${_model_effort}"
    if ! run_stage "$chapter" "$_stage" "$_ver" "$_mode" "$_sid"; then
      return 1
    fi
    chapter_tokens=$(( chapter_tokens + STAGE_TOKENS ))
    stages_run+=("${_stage}:v${_ver}")
    add_skill "$_stage"
    echo "[$(timestamp)] [${chapter}] ${_stage} v${_ver} ok | tokens=$STAGE_TOKENS elapsed=$(format_duration "$STAGE_ELAPSED")"
    return 0
  }

  # Stage 1: outline (new main session)
  if ! run_and_record outline 1 new; then
    final_reason="outline_failed"
  else
    main_sid="$STAGE_SESSION_ID"

    # Main revise loop: draft → humanize(sandbox) → review
    while :; do
      if ! run_and_record draft "$prose_ver" new; then
        final_reason="draft_v${prose_ver}_failed"; break
      fi
      if ! run_and_record humanize "$prose_ver" new; then
        final_reason="humanize_v${prose_ver}_failed"; break
      fi
      if ! run_and_record review "$prose_ver" new; then
        final_reason="review_v${prose_ver}_failed"; break
      fi

      local decision
      decision="$(jq -r '.decision // "null"' "$STAGE_RESULT_PATH")"
      echo "[$(timestamp)] [${chapter}] review v${prose_ver} decision=${decision}"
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
          review_rounds=$(( review_rounds + 1 ))
          prose_ver=$(( prose_ver + 1 ))
          echo "[$(timestamp)] [${chapter}] entering revise round ${review_rounds} (v${prose_ver})"
          continue
          ;;
        *)
          final_reason="review_decision_unexpected:${decision}"
          break
          ;;
      esac
    done

    if (( review_passed )); then
      if ! run_and_record summary "$prose_ver" new; then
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
      reason: (if $reason == "null" then null else $reason end)
    }' > "$final_result_file"

  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$chapter" "$CHAPTER_TOKENS" "$CHAPTER_STATUS" "$CHAPTER_REVIEW_ROUNDS" \
    "$formatted_elapsed" "$CHAPTER_STAGES_CSV" "$CHAPTER_SKILLS_CSV" >> "$REPORT_FILE"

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
