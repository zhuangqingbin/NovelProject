#!/usr/bin/env bash
set -euo pipefail

CORE_SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$CORE_SCRIPT_DIR/.." && pwd)"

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

PROJECT_ROOT="${NOVEL_PROJECT_ROOT:-}"
RUN_BASE_DIR="${NOVEL_RUN_BASE_DIR:-}"

START_CHAPTER="${1:-1}"
END_CHAPTER="${2:-20}"

if ! [[ "$START_CHAPTER" =~ ^[0-9]+$ && "$END_CHAPTER" =~ ^[0-9]+$ ]]; then
  echo "Usage: $0 [start_chapter_number] [end_chapter_number]" >&2
  exit 1
fi

if (( START_CHAPTER < 1 || END_CHAPTER < START_CHAPTER )); then
  echo "Invalid chapter range: $START_CHAPTER -> $END_CHAPTER" >&2
  exit 1
fi

if [[ -z "$PROJECT_ROOT" ]]; then
  echo "NOVEL_PROJECT_ROOT is required. Call this script via a novel-local scripts/run_chapters.sh wrapper." >&2
  exit 1
fi

PROJECT_ROOT="$(cd -- "$PROJECT_ROOT" && pwd)"

if [[ "$PROJECT_ROOT" == "$REPO_ROOT" ]]; then
  echo "NOVEL_PROJECT_ROOT must point to a novel directory, not the NovelProject repository root: $(display_path "$PROJECT_ROOT")" >&2
  exit 1
fi

if [[ ! -f "$PROJECT_ROOT/AGENTS.md" || ! -f "$PROJECT_ROOT/CLAUDE.md" || ! -d "$PROJECT_ROOT/planning" ]]; then
  echo "Invalid novel directory: $(display_path "$PROJECT_ROOT")" >&2
  echo "Expected AGENTS.md, CLAUDE.md, and planning/ under the novel root." >&2
  exit 1
fi

if [[ -z "$RUN_BASE_DIR" ]]; then
  RUN_BASE_DIR="$PROJECT_ROOT/scripts/.runs"
fi

RUN_ID="$(date '+%m%d%H%M%S')_${START_CHAPTER}-${END_CHAPTER}"
RUN_DIR="$RUN_BASE_DIR/$RUN_ID"
REPORT_FILE="$RUN_DIR/report.tsv"
BATCH_START_CHAPTER="$(printf 'ch%03d' "$START_CHAPTER")"
BATCH_END_CHAPTER="$(printf 'ch%03d' "$END_CHAPTER")"
BATCH_TITLE="Batch (${BATCH_START_CHAPTER} -> ${BATCH_END_CHAPTER})"

mkdir -p "$RUN_DIR"

# Keep this aligned with ~/.zshrc: alias codexfull='codex -s danger-full-access -a never'
CODEX_CMD=(codex -s danger-full-access -a never)
SECTION_RULE_MIN_WIDTH=86
SECTION_DIVIDER_MIN_WIDTH=86
HAS_PRINTED_SECTION=0

section_title_width() {
  local title="$1"
  local width="$SECTION_RULE_MIN_WIDTH"
  if (( ${#title} > width )); then
    width="${#title}"
  fi
  printf '%s\n' "$width"
}

section_divider_width() {
  local width="$1"
  if (( SECTION_DIVIDER_MIN_WIDTH > width )); then
    width="$SECTION_DIVIDER_MIN_WIDTH"
  fi
  printf '%s\n' "$width"
}

print_rule() {
  local width="$1"
  local char="$2"
  printf '%*s\n' "$width" '' | tr ' ' "$char"
}

print_centered_title() {
  local title="$1"
  local width="$2"
  local padding=$(( width - ${#title} ))
  local left_padding=$(( padding / 2 ))
  local right_padding=$(( padding - left_padding ))
  printf '%*s%s%*s\n' "$left_padding" '' "$title" "$right_padding" ''
}

print_block_header() {
  local title="$1"
  local title_width
  local divider_width
  title_width="$(section_title_width "$title")"
  divider_width="$(section_divider_width "$title_width")"

  if (( HAS_PRINTED_SECTION )); then
    echo
  else
    HAS_PRINTED_SECTION=1
  fi

  print_rule "$title_width" '='
  print_centered_title "$title" "$title_width"
  print_rule "$divider_width" '-'
}

print_block_divider() {
  local title="$1"
  local title_width
  local divider_width
  title_width="$(section_title_width "$title")"
  divider_width="$(section_divider_width "$title_width")"
  print_rule "$divider_width" '-'
}

print_block_footer() {
  local title="$1"
  local title_width
  title_width="$(section_title_width "$title")"
  print_rule "$title_width" '='
}

print_block_header "$BATCH_TITLE"
echo "Codex working dir: $(display_path "$PROJECT_ROOT")"
echo "Output dir: $(display_path "$RUN_DIR")"
echo "Command: ${CODEX_CMD[*]} exec"
print_block_footer "$BATCH_TITLE"

printf 'chapter\ttokens\tstatus\trounds\telapsed\tskills\n' > "$REPORT_FILE"

timestamp() {
  date '+%Y-%m-%d %H:%M:%S'
}

log_line() {
  local file="$1"
  local message="$2"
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

extract_token_metrics() {
  local log_file="$1"
  awk '
    function digits(value) {
      gsub(/[^0-9]/, "", value)
      return value
    }
    /Token usage:/ {
      line = $0
      sub(/^\[[^]]+\][[:space:]]*/, "", line)

      if (match(line, /total=[0-9,]+/)) {
        part = substr(line, RSTART, RLENGTH)
        sub(/total=/, "", part)
        total = digits(part)
      }

      if (match(line, /input=[0-9,]+/)) {
        part = substr(line, RSTART, RLENGTH)
        sub(/input=/, "", part)
        input = digits(part)
      }

      if (match(line, /\(\+[[:space:]]*[0-9,]+[[:space:]]+cached\)/)) {
        part = substr(line, RSTART, RLENGTH)
        cached = digits(part)
      }

      if (match(line, /output=[0-9,]+/)) {
        part = substr(line, RSTART, RLENGTH)
        sub(/output=/, "", part)
        output = digits(part)
      }

      if (match(line, /\(reasoning[[:space:]]+[0-9,]+\)/)) {
        part = substr(line, RSTART, RLENGTH)
        reasoning = digits(part)
      }
    }
    /tokens used/ {
      if (getline > 0) {
        token_line = $0
        sub(/^\[[^]]+\][[:space:]]*/, "", token_line)
        token_line = digits(token_line)
        if (token_line != "" && total == "") {
          total = token_line
        }
      }
    }
    END {
      if (total != "" || input != "" || cached != "" || output != "" || reasoning != "") {
        printf "%s\t%s\t%s\t%s\t%s\n", total, input, cached, output, reasoning
      }
    }
  ' "$log_file"
}

build_prompt() {
  local chapter="$1"
  local display_num="$2"
  cat <<EOF
开始写第 ${display_num} 章。

执行规则：
1. 本次只处理 \`$chapter\`，完成后立即停止，不要继续下一章。
2. 写完大纲直接确认，然后进入正文草稿写作，不要等我回复。
3. 如果正文草稿不能过审查，自动按照最新审查意见生成新的正文草稿，然后继续审查。
4. 最多 5 轮；如果第 5 轮后仍不能通过审查，就停止本章任务。
5. 如果任一轮通过审查，就直接定稿，完成本章。
6. 不要主动读取未来章节内容，不要沿用其他章节的临时记忆、评审意见或草稿措辞。

最终只输出一行 JSON, 不要输出额外解释:
{"chapter":"$chapter","status":"completed|stopped","rounds":1,"skills":["本次实际用到的skill名"],"reason":"null or stop reason"}
EOF
}

for chapter_num in $(seq "$START_CHAPTER" "$END_CHAPTER"); do
  chapter="$(printf 'ch%03d' "$chapter_num")"
  prompt_file="$RUN_DIR/${chapter}.prompt.txt"
  stdout_log="$RUN_DIR/${chapter}.stdout.log"
  result_file="$RUN_DIR/${chapter}.result.json"

  build_prompt "$chapter" "$chapter_num" > "$prompt_file"

  chapter_title="Chapter $chapter"
  print_block_header "$chapter_title"
  echo "status: starting"
  print_block_divider "$chapter_title"
  start_ts="$(date +%s)"
  : > "$stdout_log"
  log_line "$stdout_log" "chapter=$chapter"
  log_line "$stdout_log" "project_root=$(display_path "$PROJECT_ROOT")"
  log_line "$stdout_log" "started_at=$(timestamp)"
  log_line "$stdout_log" "prompt_file=$(display_path "$prompt_file")"
  log_line "$stdout_log" "result_file=$(display_path "$result_file")"
  log_line "$stdout_log" "--- codex output ---"

  if ! "${CODEX_CMD[@]}" exec \
    --ephemeral \
    -C "$PROJECT_ROOT" \
    --color never \
    -o "$result_file" \
    - < "$prompt_file" 2>&1 | append_with_timestamps >> "$stdout_log"; then
    echo "Codex execution failed for $chapter. See $(display_path "$stdout_log")" >&2
    exit 1
  fi

  end_ts="$(date +%s)"
  elapsed="$(( end_ts - start_ts ))"

  if ! jq empty "$result_file" >/dev/null 2>&1; then
    echo "Invalid JSON result for $chapter: $(display_path "$result_file")" >&2
    exit 1
  fi

  status="$(jq -r '.status' "$result_file")"
  rounds="$(jq -r '.rounds' "$result_file")"
  skills="$(jq -r 'if (.skills | type) == "array" then (.skills | join(",")) else "" end' "$result_file")"
  reason="$(jq -r '.reason' "$result_file")"
  token_metrics="$(extract_token_metrics "$stdout_log")"
  IFS=$'\t' read -r tokens input_tokens cached_input_tokens output_tokens reasoning_tokens <<< "$token_metrics"
  formatted_elapsed="$(format_duration "$elapsed")"
  report_token_summary="tokens: $tokens"
  log_line "$stdout_log" "--- report ---"
  log_line "$stdout_log" "status=$status"
  log_line "$stdout_log" "tokens=$tokens"
  if [[ -n "${input_tokens}${cached_input_tokens}${output_tokens}${reasoning_tokens}" ]]; then
    [[ -n "$input_tokens" ]] && log_line "$stdout_log" "input_tokens=$input_tokens"
    [[ -n "$cached_input_tokens" ]] && log_line "$stdout_log" "cached_input_tokens=$cached_input_tokens"
    [[ -n "$output_tokens" ]] && log_line "$stdout_log" "output_tokens=$output_tokens"
    [[ -n "$reasoning_tokens" ]] && log_line "$stdout_log" "reasoning_tokens=$reasoning_tokens"
    [[ -n "$input_tokens" ]] && report_token_summary+=" | input: $input_tokens"
    [[ -n "$cached_input_tokens" ]] && report_token_summary+=" | cached: $cached_input_tokens"
    [[ -n "$output_tokens" ]] && report_token_summary+=" | output: $output_tokens"
    [[ -n "$reasoning_tokens" ]] && report_token_summary+=" | reasoning: $reasoning_tokens"
  fi
  log_line "$stdout_log" "rounds=$rounds"
  log_line "$stdout_log" "elapsed=$formatted_elapsed"
  log_line "$stdout_log" "skills=$skills"
  log_line "$stdout_log" "reason=$reason"
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$chapter" "$tokens" "$status" "$rounds" "$formatted_elapsed" "$skills" >> "$REPORT_FILE"

  echo "status: $status"
  echo "$report_token_summary | rounds: $rounds | elapsed: $formatted_elapsed"
  echo "skills: $skills"
  echo "log: $(display_path "$stdout_log")"
  print_block_footer "$chapter_title"

  if [[ "$status" != "completed" ]]; then
    echo "Batch stopped at $chapter | reason: $reason"
    cat "$result_file"
    exit 1
  fi
done

print_block_header "Batch Summary"
echo "Batch finished successfully."
echo
echo "Results are in $(display_path "$RUN_DIR")"
column -ts $'\t' "$REPORT_FILE"
print_block_footer "Batch Summary"
