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
REASONING_EFFORT="${NOVEL_REASONING_EFFORT:-}"

usage() {
  echo "Usage: $0 [start_chapter_number] [end_chapter_number] [--effort low|medium|high|xhigh]" >&2
}

validate_effort() {
  local value="$1"
  case "$value" in
    low|medium|high|xhigh)
      ;;
    *)
      echo "Invalid effort: $value" >&2
      echo "Expected one of: low, medium, high, xhigh" >&2
      exit 1
      ;;
  esac
}

POSITIONAL_ARGS=()
while (($# > 0)); do
  case "$1" in
    --effort)
      if (($# < 2)); then
        echo "--effort requires a value" >&2
        exit 1
      fi
      REASONING_EFFORT="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      while (($# > 0)); do
        POSITIONAL_ARGS+=("$1")
        shift
      done
      ;;
    *)
      POSITIONAL_ARGS+=("$1")
      shift
      ;;
  esac
done

if (( ${#POSITIONAL_ARGS[@]} > 2 )); then
  usage
  exit 1
fi

START_CHAPTER="${POSITIONAL_ARGS[0]:-1}"
END_CHAPTER="${POSITIONAL_ARGS[1]:-20}"

if ! [[ "$START_CHAPTER" =~ ^[0-9]+$ && "$END_CHAPTER" =~ ^[0-9]+$ ]]; then
  usage
  exit 1
fi

if (( START_CHAPTER < 1 || END_CHAPTER < START_CHAPTER )); then
  echo "Invalid chapter range: $START_CHAPTER -> $END_CHAPTER" >&2
  exit 1
fi

if [[ -n "$REASONING_EFFORT" ]]; then
  validate_effort "$REASONING_EFFORT"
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
  RUN_BASE_DIR="$PROJECT_ROOT/manuscript/logs"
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

capitalize_first() {
  local value="$1"
  local first_char
  local rest

  if [[ -z "$value" ]]; then
    printf '\n'
    return
  fi

  first_char="${value%"${value#?}"}"
  rest="${value#?}"
  printf '%s%s\n' "$(printf '%s' "$first_char" | tr '[:lower:]' '[:upper:]')" "$rest"
}

extract_token_metrics() {
  local log_file="$1"
  awk '
    BEGIN {
      total = ""
      input = ""
      cached = ""
      output = ""
      reasoning = ""
    }
    function digits(value) {
      gsub(/[^0-9]/, "", value)
      return value
    }
    {
      line = $0
      sub(/^\[[^]]+\][[:space:]]*/, "", line)
    }
    line ~ /^Token usage:/ {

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
    line == "tokens used" {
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

extract_session_id() {
  local log_file="$1"
  awk '
    {
      line = $0
      sub(/^\[[^]]+\][[:space:]]*/, "", line)
    }
    line ~ /^session id:/ {
      session_id = line
      sub(/^session id:[[:space:]]*/, "", session_id)
      last = session_id
    }
    END {
      if (last != "") {
        print last
      }
    }
  ' "$log_file"
}

sum_metric() {
  local current="${1:-}"
  local delta="${2:-}"

  if [[ -z "$delta" ]]; then
    printf '%s\n' "$current"
  elif [[ -z "$current" ]]; then
    printf '%s\n' "$delta"
  else
    printf '%s\n' "$(( current + delta ))"
  fi
}

append_skill_csv() {
  local current="${1:-}"
  local skill="${2:-}"

  if [[ -z "$skill" ]]; then
    printf '%s\n' "$current"
  elif [[ ",$current," == *",$skill,"* ]]; then
    printf '%s\n' "$current"
  else
    printf '%s%s\n' "${current:+$current,}" "$skill"
  fi
}

merge_skills_csv() {
  local current="${1:-}"
  local additions="${2:-}"
  local merged="$current"
  local skill

  if [[ -z "$additions" ]]; then
    printf '%s\n' "$merged"
    return
  fi

  while IFS= read -r skill; do
    merged="$(append_skill_csv "$merged" "$skill")"
  done < <(tr ',' '\n' <<< "$additions")

  printf '%s\n' "$merged"
}

default_invocation_skills_csv() {
  local from_stage="$1"

  case "$from_stage" in
    outline)
      printf '%s\n' 'chapter-pipeline,chapter-outline,chapter-draft,chapter-humanize,chapter-review'
      ;;
    draft)
      printf '%s\n' 'chapter-pipeline,chapter-draft,chapter-humanize,chapter-review'
      ;;
    humanize)
      printf '%s\n' 'chapter-pipeline,chapter-humanize,chapter-review'
      ;;
    review)
      printf '%s\n' 'chapter-pipeline,chapter-review'
      ;;
    summary)
      printf '%s\n' 'chapter-pipeline,chapter-summary'
      ;;
    *)
      printf '%s\n' 'chapter-pipeline'
      ;;
  esac
}

skills_csv_to_json() {
  local skills_csv="${1:-}"
  jq -cn --arg skills_csv "$skills_csv" '
    if $skills_csv == "" then
      []
    else
      ($skills_csv | split(","))
    end
  '
}

extract_skills_csv() {
  local result_file="$1"
  jq -r '
    if (.skills | type) == "array" then
      [ .skills[] | select(type == "string" and length > 0) ] | join(",")
    else
      ""
    end
  ' "$result_file"
}

build_prompt() {
  local chapter="$1"
  local display_num="$2"
  local from_stage="$3"
  local stop_after="$4"
  local auto_approve_stages="$5"
  local auto_retry_on_revise="$6"
  local max_review_retries="$7"
  local invocation_kind="$8"
  local stage_sequence="$from_stage"
  local stop_after_line=""
  local expected_skills_json

  case "$from_stage" in
    outline)
      stage_sequence='outline / draft / humanize / review'
      ;;
    draft)
      stage_sequence='draft / humanize / review'
      ;;
    humanize)
      stage_sequence='humanize / review'
      ;;
    review)
      stage_sequence='review'
      ;;
    summary)
      stage_sequence='summary'
      ;;
    *)
      stage_sequence="$from_stage"
      ;;
  esac

  if [[ -n "$stop_after" ]]; then
    stop_after_line="   - \`stop_after = $stop_after\`"
  fi

  expected_skills_json="$(skills_csv_to_json "$(default_invocation_skills_csv "$from_stage")")"

  if [[ "$invocation_kind" == "review" ]]; then
  cat <<EOF
开始自动执行第 ${display_num} 章。

执行规则：
1. 本次只处理 \`$chapter\`，完成后立即停止，不要继续下一章，不要写其他章的 canonical 产物。
2. 只使用 \`chapter-pipeline\` 作为整章自动化入口，并把 \`.codex/skills/chapter-pipeline/SKILL.md\` 当作当前会话内的唯一编排规范；pipeline 参数固定：
   - \`preset = deep-review\`
   - \`from_stage = $from_stage\`
$stop_after_line
   - \`auto_approve_stages = $auto_approve_stages\`
   - \`auto_retry_on_revise = $auto_retry_on_revise\`
   - \`max_review_retries = $max_review_retries\`
3. 顶层安全：禁止再起 agent 子进程；禁止运行 \`codex --help\`、\`codex exec --help\`、\`strings \$(which codex)\`、\`find ~/.codex\`、\`rg ~/.codex\`、\`CODEX_HOME=... codex exec\`；禁止调用其他模型 CLI 或再次启动新的 Codex/Claude/Gemini agent；当前这次批处理调用已经是唯一允许的顶层 Codex 进程。
4. 本 invocation 只跑到 \`review\` 为止：若 \`review\` 给出 \`revise\`，只落当前 \`versionX-review.md\` 并返回 \`{"status":"stopped","reason":"review_revise"}\`；若 \`review\` 给出 \`pass\`，只落当前批准版 \`versionX-review.md\` 并返回 \`{"status":"stopped","reason":"review_pass"}\`；不要在同一会话内继续写 \`manuscript/chapters/chXXX.md\`、\`summaries/*\` 或其他归档文件；不要在同一会话内自动进入下一版。
5. 若本次 \`from_stage = draft\` 且同章已存在上一轮 \`versionX-review.md\`，必须先读取该上一轮评审稿，并以其中中文评审正文为本轮改稿主输入；其中 \`Hard Blockers\`、\`Major Risks\`、\`Minor Risks\`、\`优先修改建议\` 与 stable JSON \`top_actions\` 必须落实到新一版 \`versionX+1-raw.md\`，不得把 \`review_revise\` 当成自由重写。
6. 只有在缺少必需文件、canonical 产物不满足前置门禁，或按 \`chapter-pipeline\` 规则在当前会话内确实无法继续时，才输出失败 JSON；不要因为 review 给出 revise 就判定 failed。

最终只输出一行 JSON, 不要输出额外解释:
{"chapter":"$chapter","status":"stopped|failed","rounds":1,"skills":$expected_skills_json,"reason":"review_pass|review_revise|null or stop/fail reason"}
EOF
  else
    cat <<EOF
开始自动执行第 ${display_num} 章。

执行规则：
1. 本次只处理 \`$chapter\`，完成后立即停止，不要继续下一章。
2. 只使用 \`chapter-pipeline\` 作为整章自动化入口。这里的意思是：把 \`.codex/skills/chapter-pipeline/SKILL.md\` 当作当前会话内的唯一编排规范，并在当前这次 Codex 会话里按它推进；不要把它理解成还需要再找一个 CLI、shell 脚本或再次启动 \`codex exec\` 的外部入口。
3. pipeline 参数固定为：
   - \`preset = deep-review\`
   - \`from_stage = $from_stage\`
   - \`auto_approve_stages = $auto_approve_stages\`
   - \`auto_retry_on_revise = $auto_retry_on_revise\`
   - \`max_review_retries = $max_review_retries\`
4. 若 \`chapter-pipeline\` 返回 \`status = stopped\` 或 \`failed\`，立即停止本章任务。
5. 若 pipeline 编排需要补读阶段 skill 文档、读取既有 canonical 产物，或在当前会话内顺序完成 ${stage_sequence:-$from_stage}，这些都属于 \`chapter-pipeline\` 的内部执行，仍算遵守“只使用 \`chapter-pipeline\` 入口”。
6. 不要为了“验证入口”做工具层自检、CLI 帮助查询、环境探查或再次启动 agent 子进程；尤其不要去读取 \`scripts/run_chapters*.sh\`、\`../scripts/run_chapters*_core.sh\` 之类 runner 脚本来推断是否需要另起进程。
7. 禁止运行 \`codex --help\`、\`codex exec --help\`、\`strings \$(which codex)\`、\`find ~/.codex\`、\`rg ~/.codex\`、\`CODEX_HOME=... codex exec\`，也不要调用其他模型 CLI 或再次启动新的 Codex/Claude/Gemini agent；当前这次批处理调用已经是唯一允许的顶层 Codex 进程。
8. 这一 invocation 只从 \`summary\` 阶段继续。前置 \`pass\` review 已经存在时，直接使用现有批准版 \`versionX-review.md\` 归档；不要回头重跑 outline / draft / humanize / review，也不要重做评分。
9. 这次独立 \`summary\` invocation 的默认输入只有两类：当前批准版 \`versionX-review.md\` 与现有 \`summaries/*\`。批准版 \`versionX-review.md\` 的稳定 JSON 是本次归档的主数据源：标题、卷次、字数、评分、decision、风险计数、章节定位信息默认都从这里取。
10. 当批准版 \`versionX-review.md\` 已存在时，不得再读取同章旧版 \`versionY-review.md\`、旧 \`revise\` 报告或历史评审附录；除非批准版缺失、损坏或关键字段缺失，否则不允许回退到旧 review 版本。
11. \`planning/*\` 与 \`.codex/skills/_shared/context-baseline.md\` 不是这次独立 \`summary\` invocation 的默认输入。只有在批准版 \`versionX-review.md\` 缺少必要字段、现有 \`summaries/*\` 与 \`planning/\` 出现明确冲突信号，或需要补卷次 / 术语 / 制度硬边界时，才允许按当前 \`chapter_id\`、角色名或术语做定点局部读取；不得整读 \`.codex/skills/_shared/context-baseline.md\`、\`planning/outline.md\`、\`planning/master-case.md\`、\`planning/canon.md\`、\`planning/institutions.md\`、\`planning/procedure-map.md\`、\`planning/characters/CAST_INDEX.md\`。
12. \`manuscript/chapters/chXXX.md\`、\`summaries/*\` 与 snapshot 必须先全部在内存中整理完，再用一次多文件写入批次落盘；优先一次多文件 \`apply_patch\` 或一次批量写入脚本。不要拆成多次 patch / 多次写盘。
13. 若 \`apply_patch\` 或其他 canonical 写入校验失败，只允许重读目标文件并定点重试一次；不要扩散成整组摘要文件重写。
14. 一旦这唯一一次写入批次成功，且 \`summary\` 已满足完成门禁并且顶层 JSON 已可确定为 \`completed\`，立刻停止；不要继续做同文件重复审计、重复统计或“再确认一遍”式自检。
15. 只有在缺少已批准 review、canonical 产物不满足 \`summary\` 前置门禁，或按 \`chapter-pipeline\` 规则在当前会话内确实无法继续时，才输出失败 JSON。
16. 不要主动读取未来章节内容，不要沿用其他章节的临时记忆、评审意见或草稿措辞。
17. 顶层 \`skills\` 必须填写本次 invocation 实际调用到的 skill，按实际调用顺序列出；至少包含 \`chapter-pipeline\`，并补上本次真正执行到的 \`chapter-summary\` 或其他 stage skill。不要再写死成固定数组。

最终只输出一行 JSON, 不要输出额外解释:
{"chapter":"$chapter","status":"completed|stopped|failed","rounds":1,"skills":$expected_skills_json,"reason":"null or stop/fail reason"}
EOF
  fi
}

for chapter_num in $(seq "$START_CHAPTER" "$END_CHAPTER"); do
  chapter="$(printf 'ch%03d' "$chapter_num")"
  stdout_log="$RUN_DIR/${chapter}.stdout.log"
  final_result_file="$RUN_DIR/${chapter}.result.json"

  chapter_title="Chapter $chapter"
  print_block_header "$chapter_title"
  echo "[$(timestamp)] STATUS: Starting"
  print_block_divider "$chapter_title"
  start_ts="$(date +%s)"
  : > "$stdout_log"
  log_line "$stdout_log" "chapter=$chapter"
  log_line "$stdout_log" "project_root=$(display_path "$PROJECT_ROOT")"
  log_line "$stdout_log" "started_at=$(timestamp)"
  log_line "$stdout_log" "final_result_file=$(display_path "$final_result_file")"
  if [[ -n "$REASONING_EFFORT" ]]; then
    log_line "$stdout_log" "effort=$REASONING_EFFORT"
  fi
  log_line "$stdout_log" "--- chapter orchestration ---"

  max_review_retries=4
  max_total_review_rounds=$(( max_review_retries + 1 ))
  review_rounds=1
  invocation_index=0
  next_stage="outline"
  review_session_id=""
  aggregated_skills_csv=""
  final_status=""
  final_reason="null"
  total_tokens=""
  total_input_tokens=""
  total_cached_input_tokens=""
  total_output_tokens=""
  total_reasoning_tokens=""

  while :; do
    invocation_index=$(( invocation_index + 1 ))

    if [[ "$next_stage" == "summary" ]]; then
      stop_after=""
      auto_approve_stages="summary"
      auto_retry_on_revise="false"
      invocation_kind="summary"
    else
      stop_after="review"
      if [[ "$next_stage" == "outline" ]]; then
        auto_approve_stages="outline,draft,humanize,review"
      else
        auto_approve_stages="draft,humanize,review"
      fi
      auto_retry_on_revise="false"
      invocation_kind="review"
    fi

    prompt_file="$RUN_DIR/${chapter}.attempt${invocation_index}.prompt.txt"
    result_file="$RUN_DIR/${chapter}.attempt${invocation_index}.result.json"
    attempt_log="$RUN_DIR/${chapter}.attempt${invocation_index}.session.log"

    build_prompt \
      "$chapter" \
      "$chapter_num" \
      "$next_stage" \
      "$stop_after" \
      "$auto_approve_stages" \
      "$auto_retry_on_revise" \
      "$max_review_retries" \
      "$invocation_kind" > "$prompt_file"

    log_line "$stdout_log" "--- invocation ${invocation_index} ---"
    log_line "$stdout_log" "from_stage=$next_stage"
    [[ -n "$stop_after" ]] && log_line "$stdout_log" "stop_after=$stop_after"
    log_line "$stdout_log" "auto_approve_stages=$auto_approve_stages"
    log_line "$stdout_log" "auto_retry_on_revise=$auto_retry_on_revise"
    log_line "$stdout_log" "max_review_retries=$max_review_retries"
    if [[ "$invocation_kind" == "summary" ]]; then
      log_line "$stdout_log" "session_mode=new"
    elif [[ -z "$review_session_id" ]]; then
      log_line "$stdout_log" "session_mode=new"
    else
      log_line "$stdout_log" "session_mode=resume"
      log_line "$stdout_log" "session_id=$review_session_id"
    fi
    log_line "$stdout_log" "prompt_file=$(display_path "$prompt_file")"
    log_line "$stdout_log" "result_file=$(display_path "$result_file")"
    log_line "$stdout_log" "--- codex output ---"

    : > "$attempt_log"
    if [[ "$invocation_kind" == "summary" || -z "$review_session_id" ]]; then
      cmd=("${CODEX_CMD[@]}" exec -C "$PROJECT_ROOT" --color never)
      if [[ -n "$REASONING_EFFORT" ]]; then
        cmd+=(-c "model_reasoning_effort=\"$REASONING_EFFORT\"")
      fi
      cmd+=(-o "$result_file" -)
    else
      cmd=("${CODEX_CMD[@]}" exec resume)
      if [[ -n "$REASONING_EFFORT" ]]; then
        cmd+=(-c "model_reasoning_effort=\"$REASONING_EFFORT\"")
      fi
      cmd+=(-o "$result_file" "$review_session_id" -)
    fi

    if ! "${cmd[@]}" < "$prompt_file" 2>&1 | append_with_timestamps | tee "$attempt_log" >> "$stdout_log"; then
      echo "Codex execution failed for $chapter. See $(display_path "$stdout_log")" >&2
      exit 1
    fi

    if ! jq empty "$result_file" >/dev/null 2>&1; then
      echo "Invalid JSON result for $chapter: $(display_path "$result_file")" >&2
      exit 1
    fi

    attempt_session_id="$(extract_session_id "$attempt_log")"
    if [[ -z "$attempt_session_id" ]]; then
      echo "Missing session id for $chapter attempt $invocation_index: $(display_path "$attempt_log")" >&2
      exit 1
    fi

    if [[ "$invocation_kind" == "summary" ]]; then
      current_session_id="$attempt_session_id"
    else
      if [[ -z "$review_session_id" ]]; then
        review_session_id="$attempt_session_id"
      elif [[ "$attempt_session_id" != "$review_session_id" ]]; then
        echo "Session id changed for $chapter: expected $review_session_id, got $attempt_session_id" >&2
        exit 1
      fi
      current_session_id="$review_session_id"
    fi

    status="$(jq -r '.status' "$result_file")"
    reason="$(jq -r '.reason' "$result_file")"
    attempt_skills_csv="$(extract_skills_csv "$result_file")"
    if [[ -z "$attempt_skills_csv" ]]; then
      attempt_skills_csv="$(default_invocation_skills_csv "$next_stage")"
    fi
    aggregated_skills_csv="$(merge_skills_csv "$aggregated_skills_csv" "$attempt_skills_csv")"
    token_metrics="$(extract_token_metrics "$attempt_log")"
    IFS=$'\t' read -r attempt_tokens attempt_input_tokens attempt_cached_input_tokens attempt_output_tokens attempt_reasoning_tokens <<< "$token_metrics"
    total_tokens="$(sum_metric "$total_tokens" "$attempt_tokens")"
    total_input_tokens="$(sum_metric "$total_input_tokens" "$attempt_input_tokens")"
    total_cached_input_tokens="$(sum_metric "$total_cached_input_tokens" "$attempt_cached_input_tokens")"
    total_output_tokens="$(sum_metric "$total_output_tokens" "$attempt_output_tokens")"
    total_reasoning_tokens="$(sum_metric "$total_reasoning_tokens" "$attempt_reasoning_tokens")"

    log_line "$stdout_log" "--- invocation ${invocation_index} report ---"
    log_line "$stdout_log" "status=$status"
    [[ -n "$attempt_tokens" ]] && log_line "$stdout_log" "tokens=$attempt_tokens"
    [[ -n "$attempt_input_tokens" ]] && log_line "$stdout_log" "input_tokens=$attempt_input_tokens"
    [[ -n "$attempt_cached_input_tokens" ]] && log_line "$stdout_log" "cached_input_tokens=$attempt_cached_input_tokens"
    [[ -n "$attempt_output_tokens" ]] && log_line "$stdout_log" "output_tokens=$attempt_output_tokens"
    [[ -n "$attempt_reasoning_tokens" ]] && log_line "$stdout_log" "reasoning_tokens=$attempt_reasoning_tokens"
    [[ -n "$attempt_skills_csv" ]] && log_line "$stdout_log" "skills=$attempt_skills_csv"
    log_line "$stdout_log" "session_id=$current_session_id"
    log_line "$stdout_log" "reason=$reason"

    if [[ "$invocation_kind" == "summary" ]]; then
      final_status="$status"
      final_reason="$reason"
      break
    fi

    if [[ "$status" == "stopped" && "$reason" == "review_revise" ]]; then
      if (( review_rounds >= max_total_review_rounds )); then
        final_status="stopped"
        final_reason="review_retry_limit_reached"
        break
      fi
      review_rounds=$(( review_rounds + 1 ))
      next_stage="draft"
      continue
    fi

    if [[ "$status" == "stopped" && "$reason" == "review_pass" ]]; then
      next_stage="summary"
      continue
    fi

    final_status="$status"
    final_reason="$reason"
    break
  done

  end_ts="$(date +%s)"
  elapsed="$(( end_ts - start_ts ))"

  jq -n \
    --arg chapter "$chapter" \
    --arg status "$final_status" \
    --argjson rounds "$review_rounds" \
    --arg skills_csv "$aggregated_skills_csv" \
    --arg reason "$final_reason" \
    '{chapter:$chapter,status:$status,rounds:$rounds,skills:(if $skills_csv == "" then [] else ($skills_csv | split(",")) end),reason:(if $reason == "null" then null else $reason end)}' \
    > "$final_result_file"

  status="$(jq -r '.status' "$final_result_file")"
  rounds="$(jq -r '.rounds' "$final_result_file")"
  skills="$(jq -r 'if (.skills | type) == "array" then (.skills | join(",")) else "" end' "$final_result_file")"
  reason="$(jq -r '.reason' "$final_result_file")"
  formatted_elapsed="$(format_duration "$elapsed")"
  report_token_summary="tokens: $total_tokens"
  log_line "$stdout_log" "--- report ---"
  log_line "$stdout_log" "status=$status"
  log_line "$stdout_log" "tokens=$total_tokens"
  if [[ -n "${total_input_tokens}${total_cached_input_tokens}${total_output_tokens}${total_reasoning_tokens}" ]]; then
    [[ -n "$total_input_tokens" ]] && log_line "$stdout_log" "input_tokens=$total_input_tokens"
    [[ -n "$total_cached_input_tokens" ]] && log_line "$stdout_log" "cached_input_tokens=$total_cached_input_tokens"
    [[ -n "$total_output_tokens" ]] && log_line "$stdout_log" "output_tokens=$total_output_tokens"
    [[ -n "$total_reasoning_tokens" ]] && log_line "$stdout_log" "reasoning_tokens=$total_reasoning_tokens"
    [[ -n "$total_input_tokens" ]] && report_token_summary+=" | input: $total_input_tokens"
    [[ -n "$total_cached_input_tokens" ]] && report_token_summary+=" | cached: $total_cached_input_tokens"
    [[ -n "$total_output_tokens" ]] && report_token_summary+=" | output: $total_output_tokens"
    [[ -n "$total_reasoning_tokens" ]] && report_token_summary+=" | reasoning: $total_reasoning_tokens"
  fi
  log_line "$stdout_log" "rounds=$rounds"
  log_line "$stdout_log" "elapsed=$formatted_elapsed"
  log_line "$stdout_log" "skills=$skills"
  log_line "$stdout_log" "reason=$reason"
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$chapter" "$total_tokens" "$status" "$rounds" "$formatted_elapsed" "$skills" >> "$REPORT_FILE"

  echo "[$(timestamp)] STATUS: $(capitalize_first "$status")"
  echo "$report_token_summary | rounds: $rounds | elapsed: $formatted_elapsed"
  echo "skills: $skills"
  echo "log: $(display_path "$stdout_log")"
  print_block_footer "$chapter_title"

  if [[ "$status" != "completed" ]]; then
    echo "Batch stopped at $chapter | reason: $reason"
    cat "$final_result_file"
    exit 1
  fi
done

print_block_header "Batch Summary"
echo "Batch finished successfully."
echo
echo "Results are in $(display_path "$RUN_DIR")"
column -ts $'\t' "$REPORT_FILE"
print_block_footer "Batch Summary"
