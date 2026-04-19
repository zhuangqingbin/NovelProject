#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
APPLY_SCRIPT="$SCRIPT_DIR/../summary_apply.sh"
TMP_DIR="$(mktemp -d)"

cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

fail() { echo "FAIL: $1" >&2; exit 1; }
pass() { echo "PASS: $1"; }

setup_novel_fixture() {
  local ROOT="$1"
  mkdir -p "$ROOT/.codex/skills/chapter-summary"
  mkdir -p "$ROOT/summaries"
  mkdir -p "$ROOT/manuscript/chapters/ch009/proses"
  mkdir -p "$ROOT/scripts"

  cp "$APPLY_SCRIPT" "$ROOT/.codex/skills/chapter-summary/summary_apply.sh"
  chmod +x "$ROOT/.codex/skills/chapter-summary/summary_apply.sh"

  cat > "$ROOT/summaries/rolling-summary.md" <<'EOF'
## 读取约定
lorem

## 前情压缩
（暂无归档章节）

## 近章详细
### ch008
- 主要事件：占位
- 延续：占位

## 归档详细
（空）
EOF

  cat > "$ROOT/summaries/continuity-dashboard.md" <<'EOF'
## 热区
- 四条贯穿线·被抹掉的人名链：旧状态

## 冷区
- 某旧条目：已归档
EOF

  cat > "$ROOT/summaries/stable-facts-dashboard.md" <<'EOF'
> 稳定事实档。

### 人物 / 身份稳定事实
（待补）

### 制度 / 卷宗 / 归属
（待补）

### 修行 / 能力 / 代价
（待补）
EOF

  printf 'chapter_id\ttitle\tword_count\tone_line_summary\tvolume\tfinal_version\tarticle_score\tdecision\tthreshold\thard_blockers\tmajor_risks\tminor_risks\tlongline_focus\tending_hook\tfinalized_at\n' \
    > "$ROOT/summaries/chapters_info.tsv"

  cat > "$ROOT/manuscript/chapters/ch009/proses/version1-anti.md" <<'EOF'
# 第九章 标题

正文内容行 1
正文内容行 2
EOF

  cat > "$ROOT/scripts/archive_chapter.sh" <<'EOF'
#!/usr/bin/env bash
set -e
mkdir -p "$1/summaries/rolling-summary-snapshots"
mkdir -p "$1/summaries/continuity-snapshots"
mkdir -p "$1/summaries/stable-facts-snapshots"
cp "$1/summaries/rolling-summary.md" "$1/summaries/rolling-summary-snapshots/snapshot-after-$2.md"
cp "$1/summaries/continuity-dashboard.md" "$1/summaries/continuity-snapshots/snapshot-after-$2.md"
cp "$1/summaries/stable-facts-dashboard.md" "$1/summaries/stable-facts-snapshots/snapshot-after-$2.md"
EOF
  chmod +x "$ROOT/scripts/archive_chapter.sh"
}

make_input_json() {
  local ROOT="$1"
  cat > "$ROOT/input.json" <<'EOF'
{
  "chapter_id": "ch009",
  "volume": "第一卷",
  "finalized_at": "2026-04-17 22:30:00",
  "rolling_summary": {
    "near_detail_entry": "### ch009\n- 主要事件：test event\n- 延续：test continuation",
    "prior_compression_override": null
  },
  "continuity_dashboard": {
    "hot_upserts": [
      {"key": "四条贯穿线·被抹掉的人名链", "body": "- 四条贯穿线·被抹掉的人名链：新状态"}
    ],
    "cold_downgrades": []
  },
  "stable_facts": {
    "upserts": [
      {"section": "制度 / 卷宗 / 归属", "label": "测试稳定事实", "until": "ch009", "sources": "ch009", "content": "事实内容", "constraint": "对后续约束", "status": "待人工接入 planning", "note": ""}
    ]
  },
  "chapters_info_row": "ch009\t第九章 标题\t100\t一句话概括\t第一卷\tv1\t88\tpass\t86\t0\t1\t3\t被抹掉的人名链\t批印异常点\t2026-04-17 22:30:00"
}
EOF
}

test_rolling_summary_near_detail() {
  local ROOT="$TMP_DIR/sa1"
  setup_novel_fixture "$ROOT"
  make_input_json "$ROOT"
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  grep -Fq "### ch009" "$ROOT/summaries/rolling-summary.md" \
    || fail "rolling-summary missing ch009 entry"
  grep -Fq "test event" "$ROOT/summaries/rolling-summary.md" \
    || fail "rolling-summary missing test event"
  pass "test_rolling_summary_near_detail"
}

test_continuity_hot_upsert() {
  local ROOT="$TMP_DIR/sa2"
  setup_novel_fixture "$ROOT"
  make_input_json "$ROOT"
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  grep -Fq "被抹掉的人名链：新状态" "$ROOT/summaries/continuity-dashboard.md" \
    || fail "continuity-dashboard hot upsert missing"
  pass "test_continuity_hot_upsert"
}

test_stable_facts_upsert() {
  local ROOT="$TMP_DIR/sa3"
  setup_novel_fixture "$ROOT"
  make_input_json "$ROOT"
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  grep -Fq "测试稳定事实" "$ROOT/summaries/stable-facts-dashboard.md" \
    || fail "stable-facts missing label"
  pass "test_stable_facts_upsert"
}

test_chapters_info_append() {
  local ROOT="$TMP_DIR/sa4"
  setup_novel_fixture "$ROOT"
  make_input_json "$ROOT"
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  tail -n 1 "$ROOT/summaries/chapters_info.tsv" | grep -Fq "ch009" \
    || fail "chapters_info.tsv missing ch009 row"
  pass "test_chapters_info_append"
}

test_finalized_chapter_copy() {
  local ROOT="$TMP_DIR/sa5"
  setup_novel_fixture "$ROOT"
  make_input_json "$ROOT"
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  [[ -s "$ROOT/manuscript/chapters/ch009.md" ]] \
    || fail "finalized ch009.md not created"
  grep -Fq "正文内容行 1" "$ROOT/manuscript/chapters/ch009.md" \
    || fail "ch009.md missing expected body"
  pass "test_finalized_chapter_copy"
}

test_finalized_strips_frontmatter() {
  local ROOT="$TMP_DIR/sa5b"
  setup_novel_fixture "$ROOT"
  make_input_json "$ROOT"
  cat > "$ROOT/manuscript/chapters/ch009/proses/version1-anti.md" <<'EOF'
---
chapter: ch009
stage: humanize
version: v1
source: version1-raw.md
---

# 第九章 标题

正文内容行 1
EOF
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null
  local first
  first=$(head -n 1 "$ROOT/manuscript/chapters/ch009.md")
  [[ "$first" == "# 第九章 标题" ]] \
    || fail "finalized chapter first line should be '# 第九章 标题', got '$first'"
  grep -Fq 'chapter: ch009' "$ROOT/manuscript/chapters/ch009.md" \
    && fail "finalized chapter must not contain frontmatter 'chapter:' key"
  grep -Fq '正文内容行 1' "$ROOT/manuscript/chapters/ch009.md" \
    || fail "finalized chapter missing body"
  pass "test_finalized_strips_frontmatter"
}

test_finalized_injects_fallback_title() {
  local ROOT="$TMP_DIR/sa5c"
  setup_novel_fixture "$ROOT"
  make_input_json "$ROOT"
  cat > "$ROOT/manuscript/chapters/ch009/proses/version1-anti.md" <<'EOF'
---
chapter: ch009
stage: humanize
version: v1
---

正文直接开始，没有 H1 标题。
EOF
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null
  local first
  first=$(head -n 1 "$ROOT/manuscript/chapters/ch009.md")
  [[ "$first" == "# ch009 第九章 标题" ]] \
    || fail "fallback title should be '# ch009 第九章 标题', got '$first'"
  grep -Fq '正文直接开始' "$ROOT/manuscript/chapters/ch009.md" \
    || fail "fallback case missing body"
  pass "test_finalized_injects_fallback_title"
}

test_archive_snapshots_created() {
  local ROOT="$TMP_DIR/sa6"
  setup_novel_fixture "$ROOT"
  make_input_json "$ROOT"
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  [[ -s "$ROOT/summaries/rolling-summary-snapshots/snapshot-after-ch009.md" ]] \
    || fail "rolling-summary snapshot not archived"
  [[ -s "$ROOT/summaries/continuity-snapshots/snapshot-after-ch009.md" ]] \
    || fail "continuity snapshot not archived"
  [[ -s "$ROOT/summaries/stable-facts-snapshots/snapshot-after-ch009.md" ]] \
    || fail "stable-facts snapshot not archived"
  pass "test_archive_snapshots_created"
}

test_fail_missing_input() {
  local ROOT="$TMP_DIR/sa7"
  setup_novel_fixture "$ROOT"
  local rc=0
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh nonexistent.json) >/dev/null 2>&1 || rc=$?
  [[ "$rc" -ne 0 ]] || fail "expected non-zero exit for missing input"
  pass "test_fail_missing_input"
}

# ---------------------------------------------------------------------------
# Helpers for sliding archive tests
# ---------------------------------------------------------------------------

# zone_of_chapter: returns "near", "archive", or "none"
zone_of_chapter() {
  local file="$1" chid="$2"
  local near_line archive_line ch_line
  near_line=$(grep -n '^## 近章详细' "$file" | head -1 | cut -d: -f1)
  archive_line=$(grep -n '^## 归档详细' "$file" | head -1 | cut -d: -f1)
  ch_line=$(grep -n "^### ${chid}" "$file" | head -1 | cut -d: -f1)
  [[ -z "$ch_line" ]] && { echo "none"; return; }
  [[ -z "$near_line" || -z "$archive_line" ]] && { echo "none"; return; }
  if (( ch_line > near_line && ch_line < archive_line )); then
    echo "near"
  elif (( ch_line > archive_line )); then
    echo "archive"
  else
    echo "none"
  fi
}

make_input_json_for() {
  local ROOT="$1" chid="$2" entry="$3" prior_override="$4"
  # Build JSON — use printf to avoid heredoc quoting pain
  local prior_json
  if [[ "$prior_override" == "null" ]]; then
    prior_json="null"
  else
    # Escape double-quotes in override text
    local escaped
    escaped=$(printf '%s' "$prior_override" | sed 's/"/\\"/g')
    prior_json="\"${escaped}\""
  fi
  cat > "$ROOT/input.json" <<EOF
{
  "chapter_id": "${chid}",
  "volume": "第一卷",
  "finalized_at": "2026-04-17 22:30:00",
  "rolling_summary": {
    "near_detail_entry": "${entry}",
    "prior_compression_override": ${prior_json}
  },
  "continuity_dashboard": {
    "hot_upserts": [],
    "cold_downgrades": []
  },
  "stable_facts": {
    "upserts": []
  },
  "chapters_info_row": "${chid}\t章节标题\t100\t一句话概括\t第一卷\tv1\t88\tpass\t86\t0\t1\t3\t被抹掉的人名链\t批印异常点\t2026-04-17 22:30:00"
}
EOF
}

setup_chapter_prose() {
  local ROOT="$1" chid="$2"
  mkdir -p "$ROOT/manuscript/chapters/${chid}/proses"
  cat > "$ROOT/manuscript/chapters/${chid}/proses/version1-anti.md" <<EOF
# ${chid} 标题
正文内容
EOF
}

# T1: rolling 中 0 章 → 添 ch001 → N=1 ≤5, all near, 归档占位
test_sliding_T1_empty_rolling() {
  local ROOT="$TMP_DIR/sT1"
  setup_novel_fixture "$ROOT"
  setup_chapter_prose "$ROOT" "ch001"
  cat > "$ROOT/summaries/rolling-summary.md" <<'EOF'
## 读取约定
lorem

## 前情压缩
（暂无归档章节）

## 近章详细

## 归档详细
（空）
EOF
  make_input_json_for "$ROOT" "ch001" "### ch001\n- 主要事件：T1 event" "null"
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  local f="$ROOT/summaries/rolling-summary.md"
  grep -Fq '## 近章详细' "$f" || fail "T1: missing 近章详细"
  grep -Fq '## 归档详细' "$f" || fail "T1: missing 归档详细"
  [[ "$(zone_of_chapter "$f" ch001)" == "near" ]] || fail "T1: ch001 should be in near zone"
  # No chapter should be in archive zone
  local archive_ch
  archive_ch=$(awk '/^## 归档详细/{found=1; next} found && /^### ch/{print; exit}' "$f")
  # archive section should have no ### ch entries (only placeholder text)
  [[ -z "$archive_ch" ]] || fail "T1: unexpected chapter in archive: $archive_ch"
  pass "test_sliding_T1_empty_rolling"
}

# T2: ch001-ch004 → 添 ch005 → N=5 ≤5, all near, no archive chapters
test_sliding_T2_at_boundary() {
  local ROOT="$TMP_DIR/sT2"
  setup_novel_fixture "$ROOT"
  setup_chapter_prose "$ROOT" "ch005"
  cat > "$ROOT/summaries/rolling-summary.md" <<'EOF'
## 读取约定
lorem

## 前情压缩
（暂无归档章节）

## 近章详细
### ch001
- 主要事件：占位 ch001
### ch002
- 主要事件：占位 ch002
### ch003
- 主要事件：占位 ch003
### ch004
- 主要事件：占位 ch004

## 归档详细
（空）
EOF
  make_input_json_for "$ROOT" "ch005" "### ch005\n- 主要事件：T2 event" "null"
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  local f="$ROOT/summaries/rolling-summary.md"
  for ch in ch001 ch002 ch003 ch004 ch005; do
    [[ "$(zone_of_chapter "$f" $ch)" == "near" ]] || fail "T2: $ch should be in near zone"
  done
  local archive_ch
  archive_ch=$(awk '/^## 归档详细/{found=1; next} found && /^### ch/{print; exit}' "$f")
  [[ -z "$archive_ch" ]] || fail "T2: unexpected chapter in archive: $archive_ch"
  pass "test_sliding_T2_at_boundary"
}

# T3: ch001-ch005 → 添 ch006 → 首次滑动: 归档=[ch001], 近章=[ch002-006]
test_sliding_T3_first_slide() {
  local ROOT="$TMP_DIR/sT3"
  setup_novel_fixture "$ROOT"
  setup_chapter_prose "$ROOT" "ch006"
  cat > "$ROOT/summaries/rolling-summary.md" <<'EOF'
## 读取约定
lorem

## 前情压缩（暂无归档章节）

当前已定稿章节数未超过 5 章，暂不启用前情压缩。

## 近章详细
### ch001
- 主要事件：占位 ch001
### ch002
- 主要事件：占位 ch002
### ch003
- 主要事件：占位 ch003
### ch004
- 主要事件：占位 ch004
### ch005
- 主要事件：占位 ch005

## 归档详细
当前已定稿章节数未超过 5 章，暂无归档详细。
EOF
  make_input_json_for "$ROOT" "ch006" "### ch006\n- 主要事件：T3 event" "null"
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  local f="$ROOT/summaries/rolling-summary.md"
  [[ "$(zone_of_chapter "$f" ch001)" == "archive" ]] || fail "T3: ch001 should be archived"
  for ch in ch002 ch003 ch004 ch005 ch006; do
    [[ "$(zone_of_chapter "$f" $ch)" == "near" ]] || fail "T3: $ch should be in near zone"
  done
  # 前情压缩 title should contain 归档章节：ch001-ch001
  grep -Fq '归档章节：ch001-ch001' "$f" || fail "T3: prior title missing 归档章节：ch001-ch001"
  pass "test_sliding_T3_first_slide"
}

# T4: existing archived ch001-ch003 + near ch004-ch008 → add ch009 → archive=[ch001-ch004], near=[ch005-ch009]
test_sliding_T4_continuous() {
  local ROOT="$TMP_DIR/sT4"
  setup_novel_fixture "$ROOT"
  # ch009 prose already set up by setup_novel_fixture
  cat > "$ROOT/summaries/rolling-summary.md" <<'EOF'
## 读取约定
lorem

## 前情压缩（归档章节：ch001-ch003）

旧的前情压缩正文。

## 近章详细
### ch004
- 主要事件：占位 ch004
### ch005
- 主要事件：占位 ch005
### ch006
- 主要事件：占位 ch006
### ch007
- 主要事件：占位 ch007
### ch008
- 主要事件：占位 ch008

## 归档详细
### ch001
- 主要事件：归档 ch001
### ch002
- 主要事件：归档 ch002
### ch003
- 主要事件：归档 ch003
EOF
  make_input_json "$ROOT"
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  local f="$ROOT/summaries/rolling-summary.md"
  for ch in ch001 ch002 ch003 ch004; do
    [[ "$(zone_of_chapter "$f" $ch)" == "archive" ]] || fail "T4: $ch should be archived"
  done
  for ch in ch005 ch006 ch007 ch008 ch009; do
    [[ "$(zone_of_chapter "$f" $ch)" == "near" ]] || fail "T4: $ch should be in near zone"
  done
  grep -Fq '归档章节：ch001-ch004' "$f" || fail "T4: prior title missing 归档章节：ch001-ch004"
  pass "test_sliding_T4_continuous"
}

# T5: 幂等 — T4 后再跑同 ch009 → 结果一致，不 double add
test_sliding_T5_idempotent() {
  local ROOT="$TMP_DIR/sT5"
  setup_novel_fixture "$ROOT"
  cat > "$ROOT/summaries/rolling-summary.md" <<'EOF'
## 读取约定
lorem

## 前情压缩（归档章节：ch001-ch003）

旧的前情压缩正文。

## 近章详细
### ch004
- 主要事件：占位 ch004
### ch005
- 主要事件：占位 ch005
### ch006
- 主要事件：占位 ch006
### ch007
- 主要事件：占位 ch007
### ch008
- 主要事件：占位 ch008

## 归档详细
### ch001
- 主要事件：归档 ch001
### ch002
- 主要事件：归档 ch002
### ch003
- 主要事件：归档 ch003
EOF
  make_input_json "$ROOT"
  # Run twice
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  local f="$ROOT/summaries/rolling-summary.md"
  # ch009 should appear exactly once
  local count
  count=$(grep -c '^### ch009' "$f" || true)
  [[ "$count" -eq 1 ]] || fail "T5: ch009 appears $count times (expected 1)"
  for ch in ch001 ch002 ch003 ch004; do
    [[ "$(zone_of_chapter "$f" $ch)" == "archive" ]] || fail "T5: $ch should be archived"
  done
  for ch in ch005 ch006 ch007 ch008 ch009; do
    [[ "$(zone_of_chapter "$f" $ch)" == "near" ]] || fail "T5: $ch should be in near zone"
  done
  pass "test_sliding_T5_idempotent"
}

# T6: prior_compression_override 非空 → 前情压缩段使用传入文本
test_sliding_T6_prior_override() {
  local ROOT="$TMP_DIR/sT6"
  setup_novel_fixture "$ROOT"
  cat > "$ROOT/summaries/rolling-summary.md" <<'EOF'
## 读取约定
lorem

## 前情压缩（归档章节：ch001-ch003）

旧的前情压缩正文。

## 近章详细
### ch004
- 主要事件：占位 ch004
### ch005
- 主要事件：占位 ch005
### ch006
- 主要事件：占位 ch006
### ch007
- 主要事件：占位 ch007
### ch008
- 主要事件：占位 ch008

## 归档详细
### ch001
- 主要事件：归档 ch001
### ch002
- 主要事件：归档 ch002
### ch003
- 主要事件：归档 ch003
EOF
  make_input_json_for "$ROOT" "ch009" "### ch009\n- 主要事件：T6 event" "定制前情压缩正文 T6"
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  local f="$ROOT/summaries/rolling-summary.md"
  grep -Fq '定制前情压缩正文 T6' "$f" || fail "T6: prior override text missing"
  # old prior body should be gone
  grep -Fq '旧的前情压缩正文' "$f" && fail "T6: old prior body should be replaced" || true
  pass "test_sliding_T6_prior_override"
}

# T7: prior_compression_override null + existing archive → prior section 沿用现有正文
test_sliding_T7_prior_preserve() {
  local ROOT="$TMP_DIR/sT7"
  setup_novel_fixture "$ROOT"
  cat > "$ROOT/summaries/rolling-summary.md" <<'EOF'
## 读取约定
lorem

## 前情压缩（归档章节：ch001-ch003）

保留的前情压缩正文。

## 近章详细
### ch004
- 主要事件：占位 ch004
### ch005
- 主要事件：占位 ch005
### ch006
- 主要事件：占位 ch006
### ch007
- 主要事件：占位 ch007
### ch008
- 主要事件：占位 ch008

## 归档详细
### ch001
- 主要事件：归档 ch001
### ch002
- 主要事件：归档 ch002
### ch003
- 主要事件：归档 ch003
EOF
  make_input_json_for "$ROOT" "ch009" "### ch009\n- 主要事件：T7 event" "null"
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  local f="$ROOT/summaries/rolling-summary.md"
  grep -Fq '保留的前情压缩正文' "$f" || fail "T7: existing prior body should be preserved"
  # title range should be updated to ch001-ch004
  grep -Fq '归档章节：ch001-ch004' "$f" || fail "T7: prior title range not updated"
  pass "test_sliding_T7_prior_preserve"
}

# T8: 非连续章号 ch003,ch005,ch008 → 添 ch010 → N=4 ≤5, all near
test_sliding_T8_nonconsecutive() {
  local ROOT="$TMP_DIR/sT8"
  setup_novel_fixture "$ROOT"
  setup_chapter_prose "$ROOT" "ch010"
  cat > "$ROOT/summaries/rolling-summary.md" <<'EOF'
## 读取约定
lorem

## 前情压缩（暂无归档章节）

当前已定稿章节数未超过 5 章，暂不启用前情压缩。

## 近章详细
### ch003
- 主要事件：占位 ch003
### ch005
- 主要事件：占位 ch005
### ch008
- 主要事件：占位 ch008

## 归档详细
当前已定稿章节数未超过 5 章，暂无归档详细。
EOF
  make_input_json_for "$ROOT" "ch010" "### ch010\n- 主要事件：T8 event" "null"
  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  local f="$ROOT/summaries/rolling-summary.md"
  # N=4 ≤ 5: all near
  for ch in ch003 ch005 ch008 ch010; do
    [[ "$(zone_of_chapter "$f" $ch)" == "near" ]] || fail "T8: $ch should be in near zone"
  done
  # Verify ascending order in near section: ch003 before ch005 before ch008 before ch010
  local l3 l5 l8 l10
  l3=$(grep -n '^### ch003' "$f" | head -1 | cut -d: -f1)
  l5=$(grep -n '^### ch005' "$f" | head -1 | cut -d: -f1)
  l8=$(grep -n '^### ch008' "$f" | head -1 | cut -d: -f1)
  l10=$(grep -n '^### ch010' "$f" | head -1 | cut -d: -f1)
  (( l3 < l5 && l5 < l8 && l8 < l10 )) || fail "T8: chapters not in ascending order"
  # No archive chapters
  local archive_ch
  archive_ch=$(awk '/^## 归档详细/{found=1; next} found && /^### ch/{print; exit}' "$f")
  [[ -z "$archive_ch" ]] || fail "T8: unexpected chapter in archive: $archive_ch"
  pass "test_sliding_T8_nonconsecutive"
}

test_rolling_convention_updates_window() {
  local ROOT="$TMP_DIR/sa_conv"
  setup_novel_fixture "$ROOT"
  setup_chapter_prose "$ROOT" "ch012"
  cat > "$ROOT/summaries/rolling-summary.md" <<'EOF'
## 读取约定

- 默认读取区：读取约定 + 前情压缩 + 近章详细
- 非默认读取区：归档详细
- 近章详细默认读取最近 5 章（当前默认锚点：ch007-ch011）
- 当前章节总范围：ch001-ch011

## 前情压缩（归档章节：ch001-ch006）

旧的前情压缩正文。

## 近章详细
### ch007
- 主要事件：占位 ch007
### ch008
- 主要事件：占位 ch008
### ch009
- 主要事件：占位 ch009
### ch010
- 主要事件：占位 ch010
### ch011
- 主要事件：占位 ch011

## 归档详细
### ch001
- 主要事件：归档 ch001
### ch002
- 主要事件：归档 ch002
### ch003
- 主要事件：归档 ch003
### ch004
- 主要事件：归档 ch004
### ch005
- 主要事件：归档 ch005
### ch006
- 主要事件：归档 ch006
EOF
  cat > "$ROOT/input.json" <<'EOF'
{
  "chapter_id": "ch012",
  "volume": "第一卷",
  "finalized_at": "2026-04-18 21:00:00",
  "rolling_summary": {
    "near_detail_entry": "### ch012\n- 主要事件：T9 event",
    "prior_compression_override": null
  },
  "continuity_dashboard": {
    "hot_upserts": [],
    "cold_downgrades": []
  },
  "stable_facts": {
    "upserts": []
  },
  "chapters_info_row": "ch012\t章节标题\t100\t一句话概括\t第一卷\tv1\t88\tpass\t86\t0\t0\t0\t总册预审痕迹\t旧祭灯位入口\t2026-04-18 21:00:00"
}
EOF

  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  local f="$ROOT/summaries/rolling-summary.md"
  grep -Fq '当前默认锚点：ch008-ch012' "$f" || fail "convention window not updated"
  grep -Fq '当前章节总范围：ch001-ch012' "$f" || fail "convention total range not updated"
  pass "test_rolling_convention_updates_window"
}

test_continuity_heading_block_upsert() {
  local ROOT="$TMP_DIR/sa_continuity"
  setup_novel_fixture "$ROOT"
  setup_chapter_prose "$ROOT" "ch012"
  cat > "$ROOT/summaries/continuity-dashboard.md" <<'EOF'
## 热区

### 四条贯穿线

#### 总册预审痕迹
- 当前揭示深度：旧层
- 当前状态：旧状态
- 本卷推进次数：11

## 冷区

### 四条贯穿线

暂无。
EOF
  cat > "$ROOT/input.json" <<'EOF'
{
  "chapter_id": "ch012",
  "volume": "第一卷",
  "finalized_at": "2026-04-18 21:00:00",
  "rolling_summary": {
    "near_detail_entry": "### ch012\n- 主要事件：T10 event",
    "prior_compression_override": null
  },
  "continuity_dashboard": {
    "hot_upserts": [
      {
        "key": "总册预审痕迹",
        "body": "#### 总册预审痕迹\n- 当前揭示深度：借名入口层\n- 当前状态：新状态\n- 本卷推进次数：12"
      }
    ],
    "cold_downgrades": []
  },
  "stable_facts": {
    "upserts": []
  },
  "chapters_info_row": "ch012\t章节标题\t100\t一句话概括\t第一卷\tv1\t88\tpass\t86\t0\t0\t0\t总册预审痕迹\t旧祭灯位入口\t2026-04-18 21:00:00"
}
EOF

  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  local f="$ROOT/summaries/continuity-dashboard.md"
  local count
  count=$(grep -c '^#### 总册预审痕迹' "$f" || true)
  [[ "$count" -eq 1 ]] || fail "continuity heading duplicated: $count"
  grep -Fq '当前揭示深度：借名入口层' "$f" || fail "continuity heading block not updated"
  grep -Fq '当前状态：旧状态' "$f" && fail "continuity old block content still present" || true
  pass "test_continuity_heading_block_upsert"
}

test_stable_facts_replace_existing_label() {
  local ROOT="$TMP_DIR/sa_stable_replace"
  setup_novel_fixture "$ROOT"
  setup_chapter_prose "$ROOT" "ch012"
  cat > "$ROOT/summaries/stable-facts-dashboard.md" <<'EOF'
> 稳定事实档。

### 人物 / 身份稳定事实
暂无。

### 制度 / 卷宗 / 归属

#### 丙一水路线已接到旧渡口暗泊价档
- 截至：ch011
- 来源章节：ch011
- 事实内容：旧内容
- 对后续约束：旧约束
- 当前状态：待人工接入 planning
- 备注：旧备注

### 修行 / 能力 / 代价
暂无。
EOF
  cat > "$ROOT/input.json" <<'EOF'
{
  "chapter_id": "ch012",
  "volume": "第一卷",
  "finalized_at": "2026-04-18 21:00:00",
  "rolling_summary": {
    "near_detail_entry": "### ch012\n- 主要事件：T11 event",
    "prior_compression_override": null
  },
  "continuity_dashboard": {
    "hot_upserts": [],
    "cold_downgrades": []
  },
  "stable_facts": {
    "upserts": [
      {
        "section": "制度 / 卷宗 / 归属",
        "label": "丙一水路线已接到旧渡口暗泊价档",
        "until": "ch012",
        "sources": "ch011, ch012",
        "content": "新内容",
        "constraint": "新约束",
        "status": "待人工接入 planning",
        "note": "新备注"
      }
    ]
  },
  "chapters_info_row": "ch012\t章节标题\t100\t一句话概括\t第一卷\tv1\t88\tpass\t86\t0\t0\t0\t总册预审痕迹\t旧祭灯位入口\t2026-04-18 21:00:00"
}
EOF

  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  local f="$ROOT/summaries/stable-facts-dashboard.md"
  local count
  count=$(grep -c '^#### 丙一水路线已接到旧渡口暗泊价档' "$f" || true)
  [[ "$count" -eq 1 ]] || fail "stable fact duplicated: $count"
  grep -Fq '截至：ch012' "$f" || fail "stable fact not updated to ch012"
  grep -Fq '事实内容：旧内容' "$f" && fail "stable fact old content still present" || true
  pass "test_stable_facts_replace_existing_label"
}

test_stable_facts_section_alias() {
  local ROOT="$TMP_DIR/sa_stable_alias"
  setup_novel_fixture "$ROOT"
  setup_chapter_prose "$ROOT" "ch012"
  cat > "$ROOT/summaries/stable-facts-dashboard.md" <<'EOF'
> 稳定事实档。

## 人物 / 身份稳定事实
暂无。

## 制度 / 卷宗 / 归属稳定事实
暂无。

## 修行 / 能力 / 代价稳定事实
暂无。
EOF
  cat > "$ROOT/input.json" <<'EOF'
{
  "chapter_id": "ch012",
  "volume": "第一卷",
  "finalized_at": "2026-04-18 21:00:00",
  "rolling_summary": {
    "near_detail_entry": "### ch012\n- 主要事件：T12 event",
    "prior_compression_override": null
  },
  "continuity_dashboard": {
    "hot_upserts": [],
    "cold_downgrades": []
  },
  "stable_facts": {
    "upserts": [
      {
        "section": "制度 / 卷宗 / 归属",
        "label": "节标题兼容测试",
        "until": "ch012",
        "sources": "ch012",
        "content": "新内容",
        "constraint": "新约束",
        "status": "待人工接入 planning",
        "note": "新备注"
      }
    ]
  },
  "chapters_info_row": "ch012\t章节标题\t100\t一句话概括\t第一卷\tv1\t88\tpass\t86\t0\t0\t0\t总册预审痕迹\t旧祭灯位入口\t2026-04-18 21:00:00"
}
EOF

  (cd "$ROOT" && bash .codex/skills/chapter-summary/summary_apply.sh input.json) >/dev/null

  grep -Fq '节标题兼容测试' "$ROOT/summaries/stable-facts-dashboard.md" \
    || fail "stable fact section alias not supported"
  pass "test_stable_facts_section_alias"
}

echo "=== test_summary_apply.sh ==="
test_rolling_summary_near_detail
test_continuity_hot_upsert
test_stable_facts_upsert
test_chapters_info_append
test_finalized_chapter_copy
test_finalized_strips_frontmatter
test_finalized_injects_fallback_title
test_archive_snapshots_created
test_fail_missing_input
test_sliding_T1_empty_rolling
test_sliding_T2_at_boundary
test_sliding_T3_first_slide
test_sliding_T4_continuous
test_sliding_T5_idempotent
test_sliding_T6_prior_override
test_sliding_T7_prior_preserve
test_sliding_T8_nonconsecutive
test_rolling_convention_updates_window
test_continuity_heading_block_upsert
test_stable_facts_replace_existing_label
test_stable_facts_section_alias
echo "=== ALL PASS ==="
