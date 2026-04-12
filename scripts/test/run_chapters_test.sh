#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/../.." && pwd)"
FIXTURE_NOVEL_NAME="${FIXTURE_NOVEL_NAME:-掌诏}"
FIXTURE_NOVEL_ROOT="$REPO_ROOT/$FIXTURE_NOVEL_NAME"
TMP_DIR="$(mktemp -d)"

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

while (($# > 0)); do
  case "$1" in
    -o)
      output_file="$2"
      shift 2
      ;;
    -C)
      project_root="$2"
      shift 2
      ;;
    -C|-s|-a|--color)
      shift 2
      ;;
    exec|--ephemeral|-)
      shift
      ;;
    *)
      shift
      ;;
  esac
done

[[ -n "$output_file" ]]
[[ -n "$project_root" ]]
[[ "$project_root" == "$EXPECTED_PROJECT_ROOT" ]] || {
  echo "codex received unexpected project root: $project_root" >&2
  exit 1
}

cat > /dev/null
sleep 1
case "${FAKE_CODEX_MODE:-old}" in
  old)
    printf '%s\n' 'tokens used' '1,234'
    ;;
  new)
    printf '%s\n' 'Token usage: total=185,456 input=160,967 (+ 1,793,280 cached) output=24,489 (reasoning 11,553)'
    ;;
  *)
    echo "unknown FAKE_CODEX_MODE=${FAKE_CODEX_MODE:-}" >&2
    exit 1
    ;;
esac
printf '%s\n' '{"chapter":"ch001","status":"completed","rounds":2,"skills":["chapter-writer","chapter-review"],"reason":null}' > "$output_file"
EOF

chmod +x "$TMP_DIR/bin/codex"

run_case() {
  local mode="$1"
  local expected_tokens="$2"
  local expected_section_width="86"
  local expected_divider_width="86"

  local case_dir="$TMP_DIR/$mode"
  mkdir -p "$case_dir"

  PATH="$TMP_DIR/bin:$PATH" EXPECTED_PROJECT_ROOT="$TEST_NOVEL_DIR" FAKE_CODEX_MODE="$mode" \
    bash "$TEST_NOVEL_DIR/scripts/run_chapters.sh" 1 1 \
    > "$case_dir/run.stdout" 2> "$case_dir/run.stderr"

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
  assert_eq "$chapter_status_line" "status: starting" "missing status line in chapter block for $mode"
  assert_matches "$chapter_inner_divider" "^-{${expected_divider_width}}$" "missing chapter inner divider for $mode"
  ! grep -q '^ *Report ch001 *$' "$case_dir/run.stdout" || fail "legacy report section should not appear for $mode"

  local latest_run_dir
  latest_run_dir="$(ls -1dt "$TEST_NOVEL_DIR/scripts/.runs"/* | head -n 1)"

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
  assert_eq "$skills" "chapter-writer,chapter-review" "skills mismatch for $mode"

  local stdout_log
  stdout_log="$(find "$latest_run_dir" -name '*.stdout.log' -print -quit)"
  assert_nonempty "$stdout_log" "stdout log should exist for $mode"

  if [[ "$mode" == "new" ]]; then
    grep -q 'input_tokens=160967' "$stdout_log" || fail "missing input_tokens breakdown for new footer"
    grep -q 'cached_input_tokens=1793280' "$stdout_log" || fail "missing cached_input_tokens breakdown for new footer"
    grep -q 'output_tokens=24489' "$stdout_log" || fail "missing output_tokens breakdown for new footer"
    grep -q 'reasoning_tokens=11553' "$stdout_log" || fail "missing reasoning_tokens breakdown for new footer"
    grep -q '^status: completed$' "$case_dir/run.stdout" || fail "missing status line in terminal summary for new footer"
    grep -q '^tokens: 185456 | input: 160967 | cached: 1793280 | output: 24489 | reasoning: 11553 | rounds: 2 | elapsed: [0-9].*$' "$case_dir/run.stdout" \
      || fail "missing compact summary line in terminal summary for new footer"
  else
    grep -q '^status: completed$' "$case_dir/run.stdout" || fail "missing status line in terminal summary for old footer"
    grep -q '^tokens: 1234 | rounds: 2 | elapsed: [0-9].*$' "$case_dir/run.stdout" \
      || fail "missing compact summary line in terminal summary for old footer"
  fi

  local chapter_closing_rule
  chapter_closing_rule="$(sed -n "$(( chapter_line_no + 8 ))p" "$case_dir/run.stdout")"
  assert_matches "$chapter_closing_rule" "^={${expected_section_width}}$" "missing chapter closing rule for $mode"

  assert_title_banner "$case_dir/run.stdout" "Batch Summary" "$expected_section_width" "$expected_divider_width"
}

run_case old 1234
run_case new 185456

root_rejection_stdout="$TMP_DIR/root_rejection.stdout"
root_rejection_stderr="$TMP_DIR/root_rejection.stderr"
if NOVEL_PROJECT_ROOT="$TEST_REPO_DIR" NOVEL_RUN_BASE_DIR="$TEST_REPO_DIR/scripts/.runs" \
  bash "$TEST_REPO_DIR/scripts/run_chapters_core.sh" 1 1 \
  > "$root_rejection_stdout" 2> "$root_rejection_stderr"; then
  fail "core should reject repository root as novel root"
fi
grep -q 'must point to a novel directory, not the NovelProject repository root' "$root_rejection_stderr" \
  || fail "missing repository root rejection message"
grep -q '^NOVEL_PROJECT_ROOT must point to a novel directory, not the NovelProject repository root: \.$' "$root_rejection_stderr" \
  || fail "repository root rejection should render as dot"

echo "run_chapters_test.sh: ok"
