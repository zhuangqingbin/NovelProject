#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/../.." && pwd)"
FIXTURE_NOVEL_NAME="${FIXTURE_NOVEL_NAME:-掌诏}"
FIXTURE_NOVEL_ROOT="$REPO_ROOT/$FIXTURE_NOVEL_NAME"
TMP_DIR="$(mktemp -d)"
CALL_LOG="$TMP_DIR/codex_calls.log"

cleanup() {
  rm -rf "$TMP_DIR"
}

trap cleanup EXIT

fail() {
  echo "run_chapters_test.sh: $1" >&2
  exit 1
}

assert_eq() {
  local actual="$1"
  local expected="$2"
  local message="$3"

  [[ "$actual" == "$expected" ]] || fail "$message: expected [$expected], got [$actual]"
}

assert_nonempty() {
  local value="$1"
  local message="$2"

  [[ -n "$value" ]] || fail "$message: value is empty"
}

assert_matches() {
  local value="$1"
  local pattern="$2"
  local message="$3"

  [[ "$value" =~ $pattern ]] || fail "$message: value [$value] does not match [$pattern]"
}

find_line_no_by_trimmed_text() {
  local file="$1"
  local title="$2"

  awk -v title="$title" '
    {
      line = $0
      sub(/^[[:space:]]+/, "", line)
      sub(/[[:space:]]+$/, "", line)
      if (line == title) {
        print NR
        exit
      }
    }
  ' "$file"
}

assert_title_banner() {
  local file="$1"
  local title="$2"
  local expected_title_width="$3"
  local expected_divider_width="$4"

  local title_line_no
  title_line_no="$(find_line_no_by_trimmed_text "$file" "$title")"
  assert_nonempty "$title_line_no" "missing section title [$title]"

  local rule_above title_line divider_below
  rule_above="$(sed -n "$(( title_line_no - 1 ))p" "$file")"
  title_line="$(sed -n "${title_line_no}p" "$file")"
  divider_below="$(sed -n "$(( title_line_no + 1 ))p" "$file")"

  assert_matches "$rule_above" "^={${expected_title_width}}$" "section rule above [$title] mismatch"
  assert_matches "$divider_below" "^-{${expected_divider_width}}$" "section divider below [$title] mismatch"
  assert_eq "${#title_line}" "$expected_title_width" "section title line width mismatch for [$title]"

  local trimmed_title
  trimmed_title="$(sed 's/^[[:space:]]*//; s/[[:space:]]*$//' <<< "$title_line")"
  assert_eq "$trimmed_title" "$title" "section title content mismatch for [$title]"
}

mkdir -p "$TMP_DIR/scripts" "$TMP_DIR/bin"
TEST_REPO_DIR="$TMP_DIR/NovelProject"
TEST_NOVEL_DIR="$TEST_REPO_DIR/$FIXTURE_NOVEL_NAME"

mkdir -p "$TEST_REPO_DIR/scripts" "$TEST_NOVEL_DIR/scripts" "$TEST_NOVEL_DIR/planning" "$TMP_DIR/bin"
cp "$REPO_ROOT/scripts/run_chapters_core.sh" "$TEST_REPO_DIR/scripts/run_chapters_core.sh"
cp "$FIXTURE_NOVEL_ROOT/scripts/run_chapters.sh" "$TEST_NOVEL_DIR/scripts/run_chapters.sh"
touch "$TEST_NOVEL_DIR/AGENTS.md" "$TEST_NOVEL_DIR/CLAUDE.md"

cat > "$TMP_DIR/bin/codex" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

output_file=""
project_root=""
effort=""
call_mode=""
resume_session_id=""
session_id="test-session-001"

while (($# > 0)); do
  case "$1" in
    exec)
      call_mode="exec"
      shift
      ;;
    resume)
      call_mode="resume"
      shift
      ;;
    -o)
      output_file="$2"
      shift 2
      ;;
    -C)
      project_root="$2"
      shift 2
      ;;
    -c)
      if [[ "$2" == model_reasoning_effort=* ]]; then
        effort="${2#model_reasoning_effort=}"
        effort="${effort%\"}"
        effort="${effort#\"}"
      fi
      shift 2
      ;;
    -C|-s|-a|--color)
      shift 2
      ;;
    --ephemeral|-)
      shift
      ;;
    *)
      if [[ "$call_mode" == "resume" && -z "$resume_session_id" ]]; then
        resume_session_id="$1"
      fi
      shift
      ;;
  esac
done

[[ -n "$output_file" ]]
[[ -n "$call_mode" ]]
if [[ "$call_mode" == "exec" ]]; then
  [[ -n "$project_root" ]]
  [[ "$project_root" == "$EXPECTED_PROJECT_ROOT" ]] || {
    echo "codex received unexpected project root: $project_root" >&2
    exit 1
  }
else
  [[ "$resume_session_id" == "$session_id" ]] || {
    echo "codex received unexpected resume session id: $resume_session_id" >&2
    exit 1
  }
fi

printf 'mode=%s\teffort=%s\tsession_id=%s\tresume_session_id=%s\n' \
  "$call_mode" \
  "${effort:-__empty__}" \
  "$session_id" \
  "${resume_session_id:-__empty__}" >> "$CALL_LOG"

prompt="$(cat)"
count=0
if [[ -f "$COUNTER_FILE" ]]; then
  count="$(cat "$COUNTER_FILE")"
fi
count=$(( count + 1 ))
printf '%s\n' "$count" > "$COUNTER_FILE"

prompt_file="$PROMPT_CAPTURE_DIR/prompt.$count.txt"
printf '%s' "$prompt" > "$prompt_file"

if grep -Fq 'from_stage = outline' "$prompt_file"; then
  stage="outline_review"
elif grep -Fq 'from_stage = draft' "$prompt_file"; then
  stage="draft_review"
elif grep -Fq 'from_stage = summary' "$prompt_file"; then
  stage="summary"
else
  echo "unknown prompt stage" >&2
  exit 1
fi

sleep 1
printf 'session id: %s\n' "$session_id"
case "${FAKE_CODEX_MODE:-old}:$stage" in
  old:outline_review)
    printf '%s\n' 'tokens used' '600'
    printf '%s\n' '{"chapter":"ch001","status":"stopped","rounds":1,"skills":["chapter-pipeline","chapter-outline","chapter-draft","chapter-humanize","chapter-review"],"reason":"review_revise"}' > "$output_file"
    ;;
  old:draft_review)
    printf '%s\n' 'tokens used' '400'
    printf '%s\n' '{"chapter":"ch001","status":"stopped","rounds":1,"skills":["chapter-pipeline","chapter-draft","chapter-humanize","chapter-review"],"reason":"review_pass"}' > "$output_file"
    ;;
  old:summary)
    printf '%s\n' 'tokens used' '234'
    printf '%s\n' '{"chapter":"ch001","status":"completed","rounds":1,"skills":["chapter-pipeline","chapter-summary"],"reason":null}' > "$output_file"
    ;;
  new:outline_review)
    printf '%s\n' 'Token usage: total=70,000 input=60,000 (+ 600,000 cached) output=10,000 (reasoning 3,000)'
    printf '%s\n' '{"chapter":"ch001","status":"stopped","rounds":1,"skills":["chapter-pipeline","chapter-outline","chapter-draft","chapter-humanize","chapter-review"],"reason":"review_revise"}' > "$output_file"
    ;;
  new:draft_review)
    printf '%s\n' 'Token usage: total=80,000 input=70,000 (+ 700,000 cached) output=10,000 (reasoning 4,000)'
    printf '%s\n' '{"chapter":"ch001","status":"stopped","rounds":1,"skills":["chapter-pipeline","chapter-draft","chapter-humanize","chapter-review"],"reason":"review_pass"}' > "$output_file"
    ;;
  new:summary)
    printf '%s\n' 'Token usage: total=35,456 input=30,967 (+ 493,280 cached) output=4,489 (reasoning 4,553)'
    printf '%s\n' '{"chapter":"ch001","status":"completed","rounds":1,"skills":["chapter-pipeline","chapter-summary"],"reason":null}' > "$output_file"
    ;;
  contaminated:outline_review)
    printf '%s\n' \
      '    /tokens used/ {' \
      '      if (getline > 0) {' \
      'warning: in-process app-server event stream lagged; dropped 1 events' \
      'tokens used' \
      '100,000'
    printf '%s\n' '{"chapter":"ch001","status":"stopped","rounds":1,"skills":["chapter-pipeline","chapter-outline","chapter-draft","chapter-humanize","chapter-review"],"reason":"review_revise"}' > "$output_file"
    ;;
  contaminated:draft_review)
    printf '%s\n' \
      '    /tokens used/ {' \
      '      if (getline > 0) {' \
      'warning: in-process app-server event stream lagged; dropped 1 events' \
      'tokens used' \
      '100,000'
    printf '%s\n' '{"chapter":"ch001","status":"stopped","rounds":1,"skills":["chapter-pipeline","chapter-draft","chapter-humanize","chapter-review"],"reason":"review_pass"}' > "$output_file"
    ;;
  contaminated:summary)
    printf '%s\n' \
      '    /tokens used/ {' \
      '      if (getline > 0) {' \
      'warning: in-process app-server event stream lagged; dropped 1 events' \
      'tokens used' \
      '53,672'
    printf '%s\n' '{"chapter":"ch001","status":"completed","rounds":1,"skills":["chapter-pipeline","chapter-summary"],"reason":null}' > "$output_file"
    ;;
  *)
    echo "unknown FAKE_CODEX_MODE/stage=${FAKE_CODEX_MODE:-}:$stage" >&2
    exit 1
    ;;
esac
EOF

chmod +x "$TMP_DIR/bin/codex"

run_case() {
  local mode="$1"
  local expected_tokens="$2"
  local expected_effort="$3"
  local expected_section_width="86"
  local expected_divider_width="86"
  shift 3

  local case_dir="$TMP_DIR/$mode"
  local prompt_capture_dir="$case_dir/prompts"
  mkdir -p "$case_dir" "$prompt_capture_dir"
  : > "$CALL_LOG"

  PATH="$TMP_DIR/bin:$PATH" EXPECTED_PROJECT_ROOT="$TEST_NOVEL_DIR" FAKE_CODEX_MODE="$mode" PROMPT_CAPTURE_DIR="$prompt_capture_dir" COUNTER_FILE="$case_dir/counter" \
    CALL_LOG="$CALL_LOG" \
    bash "$TEST_NOVEL_DIR/scripts/run_chapters.sh" "$@" \
    > "$case_dir/run.stdout" 2> "$case_dir/run.stderr"

  local prompt1="$prompt_capture_dir/prompt.1.txt"
  local prompt2="$prompt_capture_dir/prompt.2.txt"
  local prompt3="$prompt_capture_dir/prompt.3.txt"
  [[ -f "$prompt1" && -f "$prompt2" && -f "$prompt3" ]] || fail "runner should emit three prompts for $mode"

  grep -Fq '`chapter-pipeline`' "$prompt1" || fail "runner prompt should target chapter-pipeline"
  grep -Fq '开始自动执行第 1 章。' "$prompt1" || fail "runner prompt should use the pipeline start sentence"
  grep -Fq '只使用 `chapter-pipeline` 作为整章自动化入口，并把 `.codex/skills/chapter-pipeline/SKILL.md` 当作当前会话内的唯一编排规范；pipeline 参数固定：' "$prompt1" \
    || fail "runner prompt should lock the pipeline entrypoint"
  grep -Fq 'preset = deep-review' "$prompt1" || fail "runner prompt should fix preset"
  grep -Fq 'from_stage = outline' "$prompt1" || fail "runner prompt should fix outline review from_stage"
  grep -Fq 'stop_after = review' "$prompt1" || fail "runner prompt should stop after review in the first invocation"
  grep -Fq 'auto_approve_stages = outline,draft,humanize,review' "$prompt1" || fail "runner prompt should fix first invocation approvals"
  grep -Fq 'auto_retry_on_revise = false' "$prompt1" || fail "runner prompt should disable in-session review retries"
  grep -Fq 'max_review_retries = 4' "$prompt1" || fail "runner prompt should fix max_review_retries"
  grep -Fq '顶层安全：禁止再起 agent 子进程；禁止运行 `codex --help`、`codex exec --help`、`strings $(which codex)`、`find ~/.codex`、`rg ~/.codex`、`CODEX_HOME=... codex exec`；禁止调用其他模型 CLI 或再次启动新的 Codex/Claude/Gemini agent；当前这次批处理调用已经是唯一允许的顶层 Codex 进程。' "$prompt1" \
    || fail "runner prompt should forbid nested codex and home probing"
  grep -Fq '本 invocation 只跑到 `review` 为止：若 `review` 给出 `revise`，只落当前 `versionX-review.md` 并返回 `{"status":"stopped","reason":"review_revise"}`；若 `review` 给出 `pass`，只落当前批准版 `versionX-review.md` 并返回 `{"status":"stopped","reason":"review_pass"}`；不要在同一会话内继续写 `manuscript/chapters/chXXX.md`、`summaries/*` 或其他归档文件；不要在同一会话内自动进入下一版。' "$prompt1" \
    || fail "runner prompt should stop at review pass or revise before summary"
  grep -Fq '只有在缺少必需文件、canonical 产物不满足前置门禁，或按 `chapter-pipeline` 规则在当前会话内确实无法继续时，才输出失败 JSON；不要因为 review 给出 revise 就判定 failed。' "$prompt1" \
    || fail "runner prompt should only fail for real pipeline blockers"

  grep -Fq 'from_stage = draft' "$prompt2" || fail "runner prompt should resume retries from draft"
  grep -Fq 'stop_after = review' "$prompt2" || fail "runner prompt should stop after review in retry invocations"
  grep -Fq 'auto_approve_stages = draft,humanize,review' "$prompt2" || fail "runner prompt should tighten retry approvals"
  grep -Fq 'auto_retry_on_revise = false' "$prompt2" || fail "runner prompt should keep retry invocations single-round"
  grep -Fq '若本次 `from_stage = draft` 且同章已存在上一轮 `versionX-review.md`，必须先读取该上一轮评审稿，并以其中中文评审正文为本轮改稿主输入；其中 `Hard Blockers`、`Major Risks`、`Minor Risks`、`优先修改建议` 与 stable JSON `top_actions` 必须落实到新一版 `versionX+1-raw.md`，不得把 `review_revise` 当成自由重写。' "$prompt2" \
    || fail "runner prompt should force revise retries to read the previous review as the rewrite brief"
  grep -Fq '顶层 `skills` 必须填写本次 invocation 实际调用到的 skill，按实际调用顺序列出；至少包含 `chapter-pipeline`，并补上这次真正跑到的 stage skill。若某后续 stage 因提前 stop / fail 未真正执行，不要把它写进 `skills`。' "$prompt2" \
    || fail "runner prompt should require actual invoked skills for review invocations"

  grep -Fq 'from_stage = summary' "$prompt3" || fail "runner prompt should resume summary separately"
  grep -Fq 'auto_approve_stages = summary' "$prompt3" || fail "runner prompt should only auto-approve summary in the final invocation"
  grep -Fq '这一 invocation 只从 `summary` 阶段继续。前置 `pass` review 已经存在时，直接使用现有批准版 `versionX-review.md` 归档；不要回头重跑 outline / draft / humanize / review，也不要重做评分。' "$prompt3" \
    || fail "runner prompt should isolate summary invocation"
  grep -Fq '批准版 `versionX-review.md` 的稳定 JSON 是本次归档的主数据源：标题、卷次、字数、评分、decision、风险计数、章节定位信息默认都从这里取；不要为了这些字段再整读共享基线或整读 `planning/` 长文件；当批准版 JSON 完整时，禁止整读 `.codex/skills/_shared/context-baseline.md`、`planning/story/outline.md`、`planning/story/master-case/`、`planning/systems/institutions/`、`planning/systems/power-system/`、`planning/core/canon.md`、`planning/characters/CAST_INDEX.md`；若必须回退，只允许按当前 `chapter_id` 或角色名做定点局部读取。' "$prompt3" \
    || fail "runner prompt should default summary inputs to approved review JSON and forbid bulk planning reads"
  grep -Fq '`manuscript/chapters/chXXX.md`、`summaries/*` 与 snapshot 必须先全部在内存中整理完，再用一次多文件写入批次落盘；不要拆成多次 patch / 多次写盘。' "$prompt3" \
    || fail "runner prompt should require a single summary write batch"
  grep -Fq '只有在缺少已批准 review、canonical 产物不满足 `summary` 前置门禁，或按 `chapter-pipeline` 规则在当前会话内确实无法继续时，才输出失败 JSON。' "$prompt3" \
    || fail "runner prompt should only fail for real summary pipeline blockers"
  ! grep -Fq 'stop_after = review' "$prompt3" || fail "summary invocation should not keep stop_after=review"

  assert_title_banner "$case_dir/run.stdout" "Batch (ch001 -> ch001)" "$expected_section_width" "$expected_divider_width"
  grep -q "^Codex working dir: \\./$FIXTURE_NOVEL_NAME$" "$case_dir/run.stdout" \
    || fail "missing repo-relative codex working dir for $mode"
  local batch_line_no
  batch_line_no="$(find_line_no_by_trimmed_text "$case_dir/run.stdout" "Batch (ch001 -> ch001)")"
  local batch_closing_rule
  batch_closing_rule="$(sed -n "$(( batch_line_no + 5 ))p" "$case_dir/run.stdout")"
  assert_matches "$batch_closing_rule" "^={${expected_section_width}}$" "missing batch closing rule for $mode"

  assert_title_banner "$case_dir/run.stdout" "Chapter ch001" "$expected_section_width" "$expected_divider_width"
  local chapter_line_no
  chapter_line_no="$(find_line_no_by_trimmed_text "$case_dir/run.stdout" "Chapter ch001")"
  local chapter_status_line
  chapter_status_line="$(sed -n "$(( chapter_line_no + 2 ))p" "$case_dir/run.stdout")"
  local chapter_inner_divider
  chapter_inner_divider="$(sed -n "$(( chapter_line_no + 3 ))p" "$case_dir/run.stdout")"
  assert_matches "$chapter_status_line" '^\[[0-9-]{10} [0-9:]{8}\] STATUS: Starting$' "missing status line in chapter block for $mode"
  assert_matches "$chapter_inner_divider" "^-{${expected_divider_width}}$" "missing chapter inner divider for $mode"
  ! grep -q '^ *Report ch001 *$' "$case_dir/run.stdout" || fail "legacy report section should not appear for $mode"

  local latest_run_dir
  latest_run_dir="$(ls -1dt "$TEST_NOVEL_DIR/manuscript/logs"/* | head -n 1)"

  local report_file
  report_file="$latest_run_dir/report.tsv"
  assert_nonempty "$report_file" "report file should exist for $mode"

  expected_header=$'chapter\ttokens\tstatus\trounds\telapsed\tskills'
  header="$(head -n 1 "$report_file")"
  assert_eq "$header" "$expected_header" "report header mismatch for $mode"

  column_count="$(awk -F'\t' 'NR == 2 { print NF }' "$report_file")"
  assert_eq "$column_count" "6" "report column count mismatch for $mode"

  local row
  row="$(tail -n 1 "$report_file")"
  chapter="$(awk -F'\t' '{print $1}' <<< "$row")"
  tokens="$(awk -F'\t' '{print $2}' <<< "$row")"
  status="$(awk -F'\t' '{print $3}' <<< "$row")"
  rounds="$(awk -F'\t' '{print $4}' <<< "$row")"
  elapsed="$(awk -F'\t' '{print $5}' <<< "$row")"
  skills="$(awk -F'\t' '{print $6}' <<< "$row")"

  assert_eq "$chapter" "ch001" "chapter mismatch for $mode"
  assert_eq "$tokens" "$expected_tokens" "token count mismatch for $mode"
  assert_eq "$status" "completed" "status mismatch for $mode"
  assert_eq "$rounds" "2" "round count mismatch for $mode"
  assert_nonempty "$elapsed" "elapsed should be populated for $mode"
  assert_matches "$elapsed" '^([0-9]+s|[0-9]+m[0-9]{2}s|[0-9]+h[0-9]{2}m[0-9]{2}s)$' "elapsed format mismatch for $mode"
  assert_eq "$skills" "chapter-pipeline,chapter-outline,chapter-draft,chapter-humanize,chapter-review,chapter-summary" "skills mismatch for $mode"
  local expected_effort_marker="${expected_effort:-__empty__}"
  local call_count
  call_count="$(awk 'END { print NR }' "$CALL_LOG")"
  assert_eq "$call_count" "3" "codex invocation count mismatch for $mode"
  local call1 call2 call3
  call1="$(sed -n '1p' "$CALL_LOG")"
  call2="$(sed -n '2p' "$CALL_LOG")"
  call3="$(sed -n '3p' "$CALL_LOG")"
  assert_eq "$call1" "mode=exec	effort=$expected_effort_marker	session_id=test-session-001	resume_session_id=__empty__" "first codex call mismatch for $mode"
  assert_eq "$call2" "mode=resume	effort=$expected_effort_marker	session_id=test-session-001	resume_session_id=test-session-001" "second codex call mismatch for $mode"
  assert_eq "$call3" "mode=exec	effort=$expected_effort_marker	session_id=test-session-001	resume_session_id=__empty__" "third codex call mismatch for $mode"

  local stdout_log
  stdout_log="$(find "$latest_run_dir" -name '*.stdout.log' -print -quit)"
  assert_nonempty "$stdout_log" "stdout log should exist for $mode"
  grep -q -- '--- invocation 1 ---' "$stdout_log" || fail "missing invocation 1 header for $mode"
  grep -q -- '--- invocation 2 ---' "$stdout_log" || fail "missing invocation 2 header for $mode"
  grep -q -- '--- invocation 3 ---' "$stdout_log" || fail "missing invocation 3 header for $mode"
  grep -q 'session_mode=new' "$stdout_log" || fail "missing initial session mode for $mode"
  grep -q 'session_mode=resume' "$stdout_log" || fail "missing resume session mode for $mode"
  grep -q 'session_id=test-session-001' "$stdout_log" || fail "missing reused session id for $mode"
  grep -q 'reason=review_revise' "$stdout_log" || fail "missing review_revise attempt report for $mode"
  grep -q 'reason=review_pass' "$stdout_log" || fail "missing review_pass attempt report for $mode"

  if [[ "$mode" == "new" ]]; then
    grep -q 'input_tokens=160967' "$stdout_log" || fail "missing input_tokens breakdown for new footer"
    grep -q 'cached_input_tokens=1793280' "$stdout_log" || fail "missing cached_input_tokens breakdown for new footer"
    grep -q 'output_tokens=24489' "$stdout_log" || fail "missing output_tokens breakdown for new footer"
    grep -q 'reasoning_tokens=11553' "$stdout_log" || fail "missing reasoning_tokens breakdown for new footer"
    grep -Eq '^\[[0-9-]{10} [0-9:]{8}\] STATUS: Completed$' "$case_dir/run.stdout" || fail "missing status line in terminal summary for new footer"
    grep -q "^tokens: ${expected_tokens} | input: 160967 | cached: 1793280 | output: 24489 | reasoning: 11553 | rounds: 2 | elapsed: [0-9].*$" "$case_dir/run.stdout" \
      || fail "missing compact summary line in terminal summary for new footer"
  else
    grep -Eq '^\[[0-9-]{10} [0-9:]{8}\] STATUS: Completed$' "$case_dir/run.stdout" || fail "missing status line in terminal summary for old footer"
    grep -q "^tokens: ${expected_tokens} | rounds: 2 | elapsed: [0-9].*$" "$case_dir/run.stdout" \
      || fail "missing compact summary line in terminal summary for old footer"
  fi

  local chapter_closing_rule
  chapter_closing_rule="$(sed -n "$(( chapter_line_no + 8 ))p" "$case_dir/run.stdout")"
  assert_matches "$chapter_closing_rule" "^={${expected_section_width}}$" "missing chapter closing rule for $mode"

  assert_title_banner "$case_dir/run.stdout" "Batch Summary" "$expected_section_width" "$expected_divider_width"
}

run_case old 1234 "" 1 1
run_case new 185456 "" 1 1
run_case contaminated 253672 "" 1 1
run_case new 185456 "high" 1 1 --effort high

root_rejection_stdout="$TMP_DIR/root_rejection.stdout"
root_rejection_stderr="$TMP_DIR/root_rejection.stderr"
if NOVEL_PROJECT_ROOT="$TEST_REPO_DIR" NOVEL_RUN_BASE_DIR="$TEST_REPO_DIR/manuscript/logs" \
  bash "$TEST_REPO_DIR/scripts/run_chapters_core.sh" 1 1 \
  > "$root_rejection_stdout" 2> "$root_rejection_stderr"; then
  fail "core should reject repository root as novel root"
fi
grep -q 'must point to a novel directory, not the NovelProject repository root' "$root_rejection_stderr" \
  || fail "missing repository root rejection message"
grep -q '^NOVEL_PROJECT_ROOT must point to a novel directory, not the NovelProject repository root: \.$' "$root_rejection_stderr" \
  || fail "repository root rejection should render as dot"

echo "run_chapters_test.sh: ok"
