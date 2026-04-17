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

echo "=== test_summary_apply.sh ==="
test_rolling_summary_near_detail
test_continuity_hot_upsert
test_stable_facts_upsert
test_chapters_info_append
test_finalized_chapter_copy
test_archive_snapshots_created
test_fail_missing_input
echo "=== ALL PASS ==="
