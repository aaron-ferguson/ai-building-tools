#!/bin/sh
#
# Behavioural guard for skills/queue/templates/next.
#
# `next` is a reader over a markdown table plus the item frontmatter behind it, so its only real
# contract is what it prints and what it exits for a given pair of those. Each case scaffolds a
# throwaway git repo holding one table and its items, runs `next`, and asserts on the exit code and
# the message. Fixtures are removed on the way out, including on failure.
#
# The defect this exists to catch (0024): `blocked_by` and the Status column are two answers to
# "is this blocked?", and nothing kept them in step — a ticket closed and four rows naming it sat
# at `blocked` for the rest of the session with nothing left blocking them. Exit codes are pinned
# separately from output on every drift case: a drift report that prints but exits zero is
# invisible to anything scripted around it, which is the same silent failure this ticket removes.
#
# Usage:  tests/next.test.sh
#
# Requires: git, sh, awk. No runner — this project has none.

set -eu
# Announce an abort instead of exiting silently (0169): a death under `set -eu` otherwise prints the
# passes reached and no tally. TALLIED=1 follows the tally; exiting without it says ABORTED and never
# exits 0. Byte-identical in every tests/*.test.sh, which tests/abort-announce.test.sh asserts.
TALLIED=""
announce_abort() {
  abort_status=$?
  if [ -z "$TALLIED" ]; then
    printf '\nABORTED before the tally: %s passed, %s failed so far (exit %s)\n' \
      "${PASS:-0}" "${FAIL:-0}" "$abort_status"
    [ "$abort_status" -ne 0 ] || abort_status=1
  fi
  if [ "$#" -gt 0 ]; then "$@" || true; fi
  exit "$abort_status"
}
trap announce_abort EXIT

# `sed -i` takes a different argument on BSD and GNU sed, so edit through a temporary file.
sed_i() { for _f; do :; done; sed "$@" > "$_f.tmp" && cat "$_f.tmp" > "$_f" && rm "$_f.tmp"; }

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
# The harness runs the TEMPLATE copy below, never .tickets/<script>: a mutation applied to
# the installed copy lands a real diff and reddens nothing.
NEXT_SRC="$ROOT/skills/queue/templates/next"
[ -f "$NEXT_SRC" ] || { echo "no next script at $NEXT_SRC" >&2; exit 2; }

PASS=0
FAIL=0
FIX=""

cleanup() { [ -n "$FIX" ] && rm -rf "$FIX"; return 0; }
trap 'announce_abort cleanup' EXIT
trap cleanup INT TERM

# --- fixture ----------------------------------------------------------------------------------
# $1, optional: the header cells for a table that is NOT the canonical five, e.g.
# 'Status | ID | Owner | Next | Title'. With no argument the canonical header is written byte for
# byte as before, so every pre-0038 case scaffolds exactly the table it always did.
scaffold() {
  cleanup
  FIX="$(mktemp -d)"
  mkdir -p "$FIX/.tickets/items"
  git -C "$FIX" init -q -b main
  git -C "$FIX" config user.email test@example.invalid
  git -C "$FIX" config user.name "next test"

  {
    printf '# Backlog\n\n'
    if [ $# -eq 0 ]; then
      printf '| ID | Title | Next | Status | Parent |\n'
      printf '|------|-------|------|--------|--------|\n'
    else
      printf '| %s |\n' "$1"
      printf '%s|\n' "$(printf '%s' "$1" | awk -F'|' '{ for (i = 1; i <= NF; i++) printf "|------" }')"
    fi
  } > "$FIX/.tickets/QUEUE.md"

  cp "$NEXT_SRC" "$FIX/.tickets/next"
  chmod +x "$FIX/.tickets/next"
}

# $1 id, $2 title, $3 next, $4 status, $5 parent
add_row() {
  printf '| %s | %s | %s | %s | %s |\n' "$1" "$2" "$3" "$4" "$5" >> "$FIX/.tickets/QUEUE.md"
}

# $1 id, $2 status, $3 blocked_by as an inline list, e.g. '["0002"]' or '[]'
add_item() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: develop
status: $2
qa_level: unit
size: s
blocked_by: $3
expects:
  - some/file.md  # new
claimed_by:
claimed_at:
touches:
---

## Problem
ITEM
}

# add_item_close_by <id> <status> <blocked_by> <close_by-line>
# The line is passed WHOLE so a case can hand in the empty string and get an item with no
# `close_by:` key at all — which is the default-reading half of 0086 AC8.
add_item_close_by() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: develop
status: $2
qa_level: unit
$4
size: s
blocked_by: $3
expects:
  - some/file.md  # new
claimed_by:
claimed_at:
touches:
---

## Problem
ITEM
}

# A held item whose frontmatter lists are written out verbatim, so a case can put a YAML comment,
# a quoted path or a comment-only entry where a real session would. `add_item`'s fixed blocks
# cannot express any of those, and the comment handling is the whole subject of 0031.
#
# $1 id, $2 status, $3 blocked_by value (inline, e.g. '[]'), $4 the touches block body — a
# leading newline then `  - ` entries, or empty for none.
add_item_lists() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: develop
status: $2
qa_level: unit
size: s
blocked_by: $3
expects:
  - some/file.md  # new
claimed_by: "aa11"
claimed_at: 2026-08-24T00:00:00Z
touches:$4
---

## Problem
ITEM
}

# The same, with `blocked_by` written as a block so an entry can carry an inline comment.
# $1 id, $2 status, $3 the blocked_by block body.
add_item_blocked_block() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: develop
status: $2
qa_level: unit
size: s
blocked_by:$3
expects:
  - some/file.md  # new
claimed_by:
claimed_at:
touches:
---

## Problem
ITEM
}

# An item whose scalar `claimed_by:` carries a trailing YAML comment. `add_item_lists` writes a
# bare token, and 0031 taught only the LIST reader to strip comments — so the scalar asymmetry
# 0044 removes was never fed to this suite (0044 FR2).
#
# $1 id, $2 status, $3 the claimed_by value written verbatim, e.g. '"aa11" # mine'
add_item_commented_scalar() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: develop
status: $2
qa_level: unit
size: s   # one sitting
blocked_by: []
expects:
  - some/file.md  # new
claimed_by: $3
claimed_at: 2026-08-24T00:00:00Z
touches:
  - held/file.md
---

## Problem
ITEM
}

# --- 0038 fixtures ----------------------------------------------------------------------------
# The helpers above hardwire `next: develop` in the frontmatter and one `expects:` entry, which the
# routing cases cannot use: `--drive` routes on the Next column and groups a gate by `parent:` and
# `expects:`, so every one of those has to vary per row.

# $1 id, $2 next, $3 status, $4 blocked_by inline (e.g. '[]'), $5 parent, $6 one expects path
add_ticket() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: $2
status: $3
qa_level: unit
size: s
parent: "$5"
blocked_by: $4
expects:
  - $6  # new
claimed_by:
claimed_at:
touches:
---

## Problem
ITEM
}

# The same, with `expects:` written as a block so a fixture can name more than one path. A gate is
# formed by comparing those lists, so a case about how the comparison chains needs a row that
# names two files — `add_ticket`'s single path cannot express the middle of a chain (0136).
#
# $1 id, $2 next, $3 status, $4 blocked_by inline, $5 parent, $6 the expects block body — a
# leading newline then `  - ` entries.
add_ticket_expects() {
  # Each entry the body names is marked `# new`: no fixture creates these paths, and --drift reports
  # an unmarked entry that exists nowhere (0242 FR64). An entry already carrying a comment is left.
  ate_body="$(printf '%s' "$6" | sed '/^ *- [^#]*$/s/$/  # new/')"
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: $2
status: $3
qa_level: unit
size: s
parent: "$5"
blocked_by: $4
expects:$ate_body
claimed_by:
claimed_at:
touches:
---

## Problem
ITEM
}

# The same, carrying a live claim. A row reading `in-progress` over an item with an EMPTY
# `claimed_by:` is drift (0115 class 5, 0140's definition of *held*), so a case whose subject is
# "another session holds this row" has to scaffold the token as well — otherwise it is a case about
# drift wearing the words of a case about ownership, and since 0142 `--drive` routes it as drift.
#
# $1 id, $2 next, $3 status, $4 blocked_by inline, $5 parent, $6 one expects path, $7 the
# claimed_by value written verbatim.
add_ticket_held() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: $2
status: $3
qa_level: unit
size: s
parent: "$5"
blocked_by: $4
expects:
  - $6  # new
claimed_by: $7
claimed_at: 2026-09-09T00:00:00Z
touches:
---

## Problem
ITEM
}

# $1 id, $2 the section body including its `## ` heading line
append_section() {
  printf '\n%s\n' "$2" >> "$FIX/.tickets/items/$1-fixture.md"
}

# A project: an item with no row, `next:` blank and `status: active` — the shape a ticket takes the
# moment it gains a child and its row leaves QUEUE.md.
add_project() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Project $1
next:
status: active
qa_level: unit
size: l
blocked_by: []
---

## Problem
ITEM
}

# $1 id — one DONE.md row, so a closed ticket can be told from a vanished one.
add_done() {
  if [ ! -f "$FIX/.tickets/DONE.md" ]; then
    printf '# Done\n\n| ID | Title | Type | QA | Closed | Item |\n|------|-------|------|----|--------|------|\n' \
      > "$FIX/.tickets/DONE.md"
  fi
  printf '| %s | Fixture %s | feature | unit | 2026-01-01 | items/%s-fixture.md |\n' "$1" "$1" "$1" \
    >> "$FIX/.tickets/DONE.md"
}

# $1 the whole findings body, appended under the preamble's `---` rule.
add_findings() {
  {
    printf '# Findings\n\nPreamble, which holds no entries.\n\n---\n\n'
    printf '%s\n' "$1"
  } > "$FIX/.tickets/FINDINGS.md"
}

# $1 the threshold value, written verbatim so a case can supply a non-number.
set_threshold() {
  printf 'project: Fixture\nfindings_threshold: %s\n' "$1" > "$FIX/.tickets/config.yml"
}

# $1 the develop gate's row cap (0178), written verbatim so a case can supply a non-number.
set_gate_max_rows() {
  printf 'project: Fixture\ngate_max_rows: %s\n' "$1" > "$FIX/.tickets/config.yml"
}

# One `| a | b | c |` row, cells verbatim, for a table whose columns are not the canonical five.
add_row_cells() { printf '| %s |\n' "$1" >> "$FIX/.tickets/QUEUE.md"; }

seal() {
  git -C "$FIX" add -A
  git -C "$FIX" commit -q -m "fixture"
}

run_next() { (cd "$FIX" && .tickets/next "$@" 2>&1); }

# --- assertions -------------------------------------------------------------------------------
# Every assertion reports the text it matched against: always on FAIL, and on a pass only when
# SHOW_MATCHED is set in the environment. A green run therefore stays one line per case plus the
# tally (`testing-conventions.md`, lean by default), and a mutation sweep sets SHOW_MATCHED=1 for
# one run to see what a case that stayed green matched instead — the question this harness could
# not answer before, so each sweep hand-built a fixture outside the suite to ask it.
#
# Many suites carry this pair, because a suite here is self-contained and sources nothing
# (`CLAUDE.md`); the markers declare both lines as copies.
# copy-begin: saw-prefix
# A declared copy: tests/declared-copies.test.sh reds unless every copy of this block is identical.
saw()         { printf '%s\n' "$1" | sed '1s/^/         saw: /; 1!s/^/              /'; }
# copy-end: saw-prefix
# copy-begin: saw-on-pass
# A declared copy: tests/declared-copies.test.sh reds unless every copy of this block is identical.
saw_on_pass() { [ -n "${SHOW_MATCHED:-}" ] && saw "$1"; return 0; }
# copy-end: saw-on-pass

ok()  { PASS=$((PASS + 1)); echo "  ok   — $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL — $1"; }

assert_contains() {
  case "$2" in
    *"$3"*) ok "$1"; saw_on_pass "$2" ;;
    *)      bad "$1"; echo "         expected to contain: $3"; saw "$2" ;;
  esac
}

assert_eq() {
  if [ "$2" = "$3" ]; then ok "$1"; saw_on_pass "$2"; else
    bad "$1"; echo "         expected exactly: $3"; saw "$2"; fi
}

assert_not_contains() {
  case "$2" in
    *"$3"*) bad "$1"; echo "         expected NOT to contain: $3"; saw "$2" ;;
    *)      ok "$1"; saw_on_pass "$2" ;;
  esac
}

# $1 label, $2 the exit code seen, $3 the code wanted, $4 optional: the output the run captured.
assert_rc() {
  seen="exit $2"
  if [ $# -ge 4 ]; then seen="$seen
$4"; fi
  if [ "$2" -eq "$3" ]; then ok "$1"; saw_on_pass "$seen"; else
    bad "$1"; saw "wanted exit $3
$seen"; fi
}

# $1 label, $2 the exit code seen, $3 optional: the output the run captured.
assert_rc_nonzero() {
  seen="exit $2"
  if [ $# -ge 3 ]; then seen="$seen
$3"; fi
  if [ "$2" -ne 0 ]; then ok "$1"; saw_on_pass "$seen"; else
    bad "$1"; saw "wanted any exit but 0
$seen"; fi
}

# --- AC1 — a cleared blocker does not hide the row ---------------------------------------------
echo "AC1 — a row whose only blocker is done is offered by ./next develop"
scaffold
add_row 0001 'A dependent row' develop ready 0000
add_item 0001 ready '["0002"]'
add_item 0002 done '[]'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_contains "offers the row" "$out" 'TAKE      0001'
assert_not_contains "does not skip it as blocked" "$out" 'SKIP'

# --- AC2 — written blocked, derived ready ------------------------------------------------------
echo "AC2 — the drift mode names a row written blocked whose blocker is done"
scaffold
add_row 0001 'A dependent row' develop blocked 0000
add_item 0001 blocked '["0002"]'
add_item 0002 done '[]'
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc"
assert_contains "names the row" "$out" '0001'
assert_contains "says the column is written blocked" "$out" 'written blocked'
assert_contains "says the graph derives it clear" "$out" 'derived ready'

# --- AC3 — written ready, derived blocked ------------------------------------------------------
echo "AC3 — the drift mode names a row written ready whose blocker is open"
scaffold
add_row 0001 'A dependent row' develop ready 0000
add_item 0001 ready '["0002"]'
add_item 0002 ready '[]'
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc"
assert_contains "names the row" "$out" '0001'
assert_contains "says the column is written ready" "$out" 'written ready'
assert_contains "says the graph derives it blocked" "$out" 'derived blocked'
assert_contains "names the open blocker" "$out" '0002'

# --- AC4 — no drift ----------------------------------------------------------------------------
# Two rows that agree, one in each direction, so a mode that simply never reports cannot pass this
# alongside AC2 and AC3.
echo "AC4 — the drift mode says so plainly and exits zero when nothing disagrees"
scaffold
add_row 0001 'An open row' develop ready 0000
add_row 0003 'A truly blocked row' develop blocked 0000
add_item 0001 ready '[]'
add_item 0003 blocked '["0002"]'
add_item 0002 ready '[]'
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_contains "says there is no drift" "$out" 'no drift'
assert_not_contains "names no row" "$out" 'DRIFT'

# --- FR1 — the column is not the authority -----------------------------------------------------
# Neither AC pins this: AC1's row already reads `ready`, so it passes against a reader that still
# treats the column as the authority. FR1 makes `blocked` derived, which means a stale `blocked`
# must not hide takeable work — the asymmetric half of the defect, the one nobody notices.
echo "FR1 — a stale blocked column does not hide a derived-ready row"
scaffold
add_row 0001 'A stale-blocked row' develop blocked 0000
add_item 0001 blocked '["0002"]'
add_item 0002 done '[]'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_contains "offers the row anyway" "$out" 'TAKE      0001'
assert_contains "flags the drift while doing so" "$out" 'DRIFT'

# --- FR2 — a genuinely open blocker is still not offered ---------------------------------------
echo "FR2 — a row with an open blocker is still skipped by ./next develop"
scaffold
add_row 0001 'A blocked row' develop ready 0000
add_item 0001 ready '["0002"]'
add_item 0002 ready '[]'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_contains "skips it" "$out" 'SKIP      0001'
assert_not_contains "offers nothing" "$out" 'TAKE'

# --- 0031 — fm_list and YAML comments ----------------------------------------------------------
# The overlap check that keeps two windows out of one file runs on these lists, so prose returned
# as a path is not cosmetic: `develop` Step 1 compares `expects:` against every in-progress
# `touches:`, and a comment or a trailing space makes a real collision compare unequal.

# One CLAIMED FILES line, whole, for the given id — asserted entire rather than by cell, so a
# stray comment or an extra space cannot hide behind a substring match.
claimed_line() { printf '%s\n' "$1" | grep "^  $2 \[" || true; }

echo "AC1 — an inline comment on a touches entry is not printed as a claimed file"
scaffold
add_row 0001 'A free row' develop ready 0000
add_row 0002 'A held row' develop in-progress 0000
add_item 0001 ready '[]'
add_item_lists 0002 in-progress '[]' "$(printf '\n  - skills/queue/templates/next # new file')"
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_contains     "names the claimed path"      "$(claimed_line "$out" 0002)" 'skills/queue/templates/next'
assert_not_contains "prints no comment marker"    "$(claimed_line "$out" 0002)" '#'
assert_not_contains "prints no comment text"      "$(claimed_line "$out" 0002)" 'new file'

echo "AC2 — a # inside a quoted path is part of the path, not a comment"
scaffold
add_row 0001 'A free row' develop ready 0000
add_row 0002 'A held row' develop in-progress 0000
add_item 0001 ready '[]'
add_item_lists 0002 in-progress '[]' "$(printf '\n  - "docs/a#b.md"')"
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_contains "keeps the whole path" "$(claimed_line "$out" 0002)" 'docs/a#b.md'

echo "AC3 — an entry that is only a comment yields no element"
scaffold
add_row 0001 'A free row' develop ready 0000
add_row 0002 'A held row' develop in-progress 0000
add_item 0001 ready '[]'
add_item_lists 0002 in-progress '[]' "$(printf '\n  - # just a note\n  - a/real/path.md')"
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
line="$(claimed_line "$out" 0002)"
assert_contains     "keeps the real path"    "$line" 'a/real/path.md'
assert_not_contains "drops the note"         "$line" 'just a note'
# The comment-only entry must vanish, not become an empty element: an empty element shows up as a
# doubled separator, which is invisible to a substring assertion on the path alone.
assert_not_contains "leaves no empty element" "$line" '  a/real/path.md'

echo "AC3b — a standalone comment line inside the block does not truncate the list"
scaffold
add_row 0001 'A free row' develop ready 0000
add_row 0002 'A held row' develop in-progress 0000
add_item 0001 ready '[]'
add_item_lists 0002 in-progress '[]' "$(printf '\n  - a/one.md\n  # a note about the next one\n  - a/two.md')"
seal
out="$(run_next develop)" && rc=0 || rc=$?
line="$(claimed_line "$out" 0002)"
assert_contains "keeps the entry before the note" "$line" 'a/one.md'
assert_contains "keeps the entry after the note"  "$line" 'a/two.md'

echo "AC4 — stripping a comment leaves no trailing whitespace to defeat a path comparison"
scaffold
add_row 0001 'A free row' develop ready 0000
add_row 0002 'A held row' develop in-progress 0000
add_item 0001 ready '[]'
add_item_lists 0002 in-progress '[]' "$(printf '\n  - a/one.md   # a note\n  - a/two.md')"
seal
out="$(run_next develop)" && rc=0 || rc=$?
line="$(claimed_line "$out" 0002)"
# Single space between the two paths. Untrimmed, the line reads `a/one.md   a/two.md`, which still
# contains each path — so only the join pins FR4.
assert_contains "the two paths join on one space" "$line" 'a/one.md a/two.md'

echo "AC5 — an inline comment on a blocked_by entry does not become a phantom open blocker"
scaffold
add_row 0001 'A dependent row' develop ready 0000
add_item_blocked_block 0001 ready "$(printf '\n  - "0002" # the one that has to land first')"
add_item 0002 done '[]'
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc       "drift exits 0" "$rc" 0
assert_contains "reports no drift" "$out" 'no drift'
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc           "develop exits 0"          "$rc" 0
assert_contains     "offers the row"           "$out" 'TAKE      0001'
assert_not_contains "invents no missing ticket" "$out" 'no item file'

# ==============================================================================================
# 0038 — the --drive and --findings modes
#
# FR8's table is the specification, and every one of its rows is a fixture below. Exit codes are
# asserted alongside the printed decision on every case, because FR9 makes them the contract a
# supervisor routes on: 0 (dispatch) and 3 (run complete) are the pair that used to share one code,
# and a test asserting only the message would pass against exactly that collision.
# ==============================================================================================

# --- AC6 — the findings count and the format guard ---------------------------------------------
# `FINDINGS.md` carries two entry shapes and every count taken off the obvious `^- 2026-` grep is
# low — MEASUREMENT.md published 26 and 28 against a format-tolerant 42. The fixture holds both
# shapes in a ratio where a shape-blind count and a shape-A-only count differ, so a reader that
# sees only the bare-date shape reports 2 rather than 5 and this case fails.
echo "0038 AC6 — --findings counts both entry shapes"
scaffold
set_threshold 3
add_findings "$(printf -- '- 2026-01-02 — a bare-date entry.\n- **2026-01-03 — a bold-date entry.**\n- 2026-01-04 — another bare-date entry.\n- **2026-01-05 — another bold-date entry.**\n- **2026-01-06 — a third bold-date entry.**')"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 0"                       "$rc" 0
assert_contains "counts all five entries"       "$out" '5'
assert_contains "names the threshold it read"   "$out" '3'
assert_not_contains "does not report the bare-date shape alone" "$out" ' 2 entries'

echo "0038 AC6 — a third entry shape fails the format guard rather than being counted silently"
scaffold
add_findings "$(printf -- '- 2026-01-02 — a bare-date entry.\n- a bullet with no date at all, which neither shape covers.')"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 1 — the count is not trustworthy" "$rc" 1
assert_contains "names the offending line"               "$out" 'a bullet with no date at all'
assert_contains "calls it malformed"                     "$out" 'MALFORMED'

echo "0038 AC6 — the threshold defaults to retro's stated cadence when config.yml has no key"
scaffold
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 0"                    "$rc" 0
assert_contains "defaults the threshold to 8" "$out" '8'

echo "0038 AC6 — a non-numeric threshold fails loudly rather than defaulting"
scaffold
set_threshold 'about eight'
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 1"                       "$rc" 1
assert_contains "names the key and the value"   "$out" 'findings_threshold'


# --- 0060 — what the gate counts, and over which buffers ---------------------------------------
# The count is EVERY entry, deliberately and unchanged (0060 FR1). What made that safe is an
# invariant recorded beside `count_findings` rather than a change to it: `retro` is the terminal
# sweeper, so every entry left in the file is work a retro can still do. A marker-aware count that
# skipped dispositioned entries was rejected in design — it goes quiet exactly when deferred
# entries accumulate, which is when the gate's whole job is to be loud.

# $1 the tools.path value, written verbatim so a case can supply one that does not resolve.
set_tools_path() {
  printf 'project: Fixture\nfindings_threshold: %s\ntools:\n  path: %s\n' "${2:-8}" "$1" \
    > "$FIX/.tickets/config.yml"
}

# A second checkout beside the fixture, with its own backlog buffer. $1 dir name, $2 the body.
add_tools_repo() {
  mkdir -p "$FIX/../$1/.tickets"
  {
    printf '# Findings\n\nPreamble, which holds no entries.\n\n---\n\n'
    printf '%s\n' "$2"
  } > "$FIX/../$1/.tickets/FINDINGS.md"
}

echo "0060 AC1 — a buffer a retro has fully dispositioned reports zero and reads as under"
scaffold
set_threshold 8
add_findings ''
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 0"                      "$rc" 0
assert_contains "reports no entries"           "$out" '0 entries'
assert_contains "and says it is under"         "$out" 'under the threshold'

# AC7 — the head token `[->NNNN]` sits between the date and the lead, so both line shapes still
# match and nothing reads as malformed. This is the regression pin for the marker's SHAPE: a
# marker written anywhere ahead of the date would break every reader of this file at once.
echo "0060 AC7 — a head-token entry counts as one and is not malformed, in both shapes"
scaffold
set_threshold 8
add_findings "$(printf -- '- 2026-09-05 [->0060] — **a bare-date entry handed over.** why it matters.\n- **2026-09-06 [->none] — a bold-date entry with no destination yet.**\n- 2026-09-07 — an unmarked entry.')"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc           "exits 0 — the token is not a third shape" "$rc" 0
assert_contains     "counts all three entries"                 "$out" '3 entries'
assert_not_contains "reports nothing malformed"                "$out" 'MALFORMED'

echo "0060 AC10 — a resolving tools.path is summed in, and each buffer is named"
scaffold
set_tools_path '../toolsrepo' 8
add_findings "$(printf -- '- 2026-09-05 — a local entry.\n- 2026-09-06 — a second local entry.')"
add_tools_repo toolsrepo "$(printf -- '- 2026-09-05 — a tools entry.\n- **2026-09-06 — a second tools entry.**\n- 2026-09-07 — a third tools entry.')"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 0"                              "$rc" 0
assert_contains "counts both buffers — 2 + 3"          "$out" '5 entries'
assert_contains "names the local buffer's own count"   "$out" 'local 2'
assert_contains "names the tools buffer's own count"   "$out" 'tools 3'
assert_contains "and where the tools buffer was read"  "$out" 'toolsrepo'

echo "0060 AC10 — with no tools.path the count is the local buffer alone, and the line says so"
scaffold
set_threshold 8
add_findings "$(printf -- '- 2026-09-05 — a local entry.\n- 2026-09-06 — a second local entry.')"
add_tools_repo toolsrepo "$(printf -- '- 2026-09-05 — a tools entry nobody asked for.')"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 0"                                  "$rc" 0
assert_contains "counts the local buffer alone"            "$out" '2 entries'
assert_contains "and says that is all it counted"          "$out" 'local buffer only'
assert_not_contains "does not reach a buffer no key named" "$out" 'tools 1'

# A configured path that does not resolve falls back to the local buffer and SAYS SO, rather than
# counting silently low. A gate reading low fires late and silently, which is 0038's whole reason
# for the shape guard — the same failure arriving from the resolution step instead.
echo "0060 AC10 — a tools.path that does not resolve counts local alone and names the miss"
scaffold
set_tools_path '../no-such-checkout' 8
add_findings "$(printf -- '- 2026-09-05 — a local entry.')"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 0 — an absent sibling is not an error"  "$rc" 0
assert_contains "counts the local buffer alone"                "$out" '1 entries'
assert_contains "names the path that did not resolve"          "$out" 'no-such-checkout'
assert_contains "and says it did not resolve"                  "$out" 'did not resolve'

# The gate a driver routes on reads the same total as the line a human reads. Two counts over one
# question is the divergence this ticket opened on, in miniature: the human is told 5 and the
# driver dispatches on 2.
echo "0060 AC10 — --drive gates on the summed count, not the local buffer alone"
scaffold
set_tools_path '../toolsrepo' 4
add_findings "$(printf -- '- 2026-09-05 — a local entry.\n- 2026-09-06 — a second local entry.')"
add_tools_repo toolsrepo "$(printf -- '- 2026-09-05 — a tools entry.\n- 2026-09-06 — a second tools entry.')"
add_row 0101 'A ready ticket' develop ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
seal
# 0168: a crossed gate DEFERS while anything in the run's confirmed scope is still dispatchable, so
# a case whose subject is the gate FIRING has to be run at the end of one. `--scope 9999`, naming an
# id with no row, is exactly a confirmed ticket that has since closed — it spends the scope without
# touching the fixture's own rows, so this case still measures what it was written to measure.
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc       "exits 5 — the findings gate, on 4 summed against 4" "$rc" 5
assert_contains "dispatches retro"                                   "$out" 'retro'

# A malformed entry in the TOOLS buffer is as untrustworthy as one at home, and the report has to
# say which file it was in — otherwise the fix is hunted for in the wrong repo.
echo "0060 AC10 — a malformed entry in the tools buffer fails the count and names its file"
scaffold
set_tools_path '../toolsrepo' 8
add_findings "$(printf -- '- 2026-09-05 — a local entry.')"
add_tools_repo toolsrepo "$(printf -- '- a bullet with no date at all, which neither shape covers.')"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 1 — the count is not trustworthy" "$rc" 1
assert_contains "calls it malformed"                     "$out" 'MALFORMED'
assert_contains "names the tools buffer it was found in" "$out" 'toolsrepo'

# --- AC9 — every row of FR8's table ------------------------------------------------------------

echo "0038 AC9 — develop wrote verify/ready: dispatch verify"
scaffold
add_row 0101 'A built ticket' verify ready 0091
add_ticket 0101 verify ready '[]' 0091 a/one.md
seal
out="$(run_next --drive --completed develop:0101)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"  "$rc" 0
assert_contains "dispatches verify"   "$out" 'DISPATCH  verify 0101'

echo "0038 AC9 — verify closed the row into DONE.md: dispatch the next gate"
scaffold
add_row 0102 'The next ticket' develop ready 0091
add_ticket 0102 develop ready '[]' 0091 b/two.md
add_ticket 0101 verify done '[]' 0091 a/one.md
add_done 0101
seal
out="$(run_next --drive --completed verify:0101)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"          "$rc" 0
assert_contains "says why 0101 has no row"    "$out" 'closed'
assert_contains "dispatches the next gate"    "$out" 'DISPATCH  develop 0102'

# AMENDED BY 0234 (AC1), on the user's call: a verify bounce is routed back to develop, not
# escalated. 0244 S2 (0249) removed the bound that still escalated it past `bounce_max`, so no
# count escalates it now; see the 0234/0249 section near the end of this file. Fixture unchanged.
echo "0038 AC9 / 0234 AC1 — verify bounced the ticket back to develop/ready: re-dispatch develop"
scaffold
add_row 0101 'A bounced ticket' develop ready 0091
add_ticket 0101 develop ready '[]' 0091 a/one.md
seal
out="$(run_next --drive --completed verify:0101)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"        "$rc" 0 "$out"
assert_contains     "re-dispatches develop"     "$out" 'DISPATCH  develop 0101'
assert_not_contains "escalates nothing"         "$out" 'ESCALATE'

echo "0038 AC9 — verify found a stale contract and sent it to queue/ready: escalate"
scaffold
add_row 0101 'A stale contract' queue ready 0091
add_ticket 0101 queue ready '[]' 0091 a/one.md
seal
out="$(run_next --drive --completed verify:0101)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"  "$rc" 4
assert_contains     "names next: queue"   "$out" 'queue'
# The substring `queue` matches the ladder's catch-all `else` too ("is at next: queue / ready
# after verify, which no routing rule covers"), so with this FR8 row deleted the three assertions
# above stay green while a fully routed state reports as one no rule covers. The wording is what
# pins the branch.
assert_contains     "names it as the stale contract" "$out" 'the contract is stale'
assert_not_contains "dispatches nothing"  "$out" 'DISPATCH'

# The loop hazard with no precedent in this suite: verify Step 7 leaves an advisory PASS at
# `next: verify, status: ready` deliberately, so a driver routing on `next:` alone re-verifies the
# same ticket forever. The assertion that matters is the absence of the dispatch, not the presence
# of the escalation — an escalation printed alongside `DISPATCH verify 0101` still loops.
echo "0038 AC9 — an advisory PASS left at verify/ready is escalated, not re-verified"
scaffold
add_row 0101 'An advisory PASS' verify ready 0091
add_ticket 0101 verify ready '[]' 0091 a/one.md
seal
out="$(run_next --drive --completed verify:0101)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"                "$rc" 4
assert_contains     "escalates"                         "$out" 'ESCALATE'
assert_not_contains "does not print verify 0101 again"  "$out" 'DISPATCH'

# REWRITTEN BY 0159, not deleted. This case pinned the old rule — a ready design row escalates —
# and the rule it pins now is its opposite: design is autonomous work, so the row is dispatched and
# only `status: waiting` reaches a person. The fixture is unchanged so the two readings sit over the
# same input.
echo "0038 AC9 / 0159 AC1 — a ready row at next: design is dispatched, not escalated"
scaffold
add_row 0101 'An undecided ticket' design ready 0091
add_ticket 0101 design ready '[]' 0091 a/one.md
append_section 0101 '## Open design question

Should the control live in the toolbar or the sidebar?'
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"          "$rc" 0 "$out"
assert_contains     "dispatches the design stage" "$out" 'DISPATCH  design 0101'
assert_contains     "carries the design question" "$out" 'toolbar or the sidebar'
assert_not_contains "and asks nobody"             "$out" 'ESCALATE'

# The rank walk's own `queue` arm, which is a different branch from the phase-A one above and
# carries a different reason: there, verify sent a built ticket back and the contract is stale;
# here, a top-ranked row was never specified in the first place. Both are pinned by wording for
# the same reason — the walk's `case` ends in a `*)` that escalates with rc 4 too, so renaming
# this arm away leaves rc, `ESCALATE` and the absent `DISPATCH` all green.
echo "0038 AC9 — a row at next: queue escalates"
scaffold
add_row 0101 'An unspecified ticket' queue ready 0091
add_ticket 0101 queue ready '[]' 0091 a/one.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate" "$rc" 4
assert_contains     "escalates"          "$out" 'ESCALATE'
assert_contains     "names the missing acceptance criteria" "$out" 'no acceptance criteria to build against'
assert_not_contains "dispatches nothing" "$out" 'DISPATCH'

# REWRITTEN BY 0159 (AC4). Same fixture, opposite rule: develop handing a ticket to design opens a
# design session rather than stopping the run.
echo "0038 AC9 / 0159 AC4 — develop handed the ticket to design: dispatch design, carrying the question"
scaffold
add_row 0101 'Handed back by develop' design ready 0091
add_ticket 0101 design ready '[]' 0091 a/one.md
append_section 0101 '## Open design question

Is the threshold per project or per gate?'
seal
out="$(run_next --drive --completed develop:0101)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"   "$rc" 0 "$out"
assert_contains     "dispatches design"    "$out" 'DISPATCH  design 0101'
assert_contains     "carries the question" "$out" 'per project or per gate'
assert_not_contains "and escalates nothing" "$out" 'ESCALATE'

echo "0038 AC9 — develop could not get the tree green and left it at develop/ready: escalate"
scaffold
add_row 0101 'A red tree' develop ready 0091
add_ticket 0101 develop ready '[]' 0091 a/one.md
seal
out="$(run_next --drive --completed develop:0101)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"  "$rc" 4
assert_contains     "escalates"           "$out" 'ESCALATE'
# Routed by the same-stage branch, and pinned by its wording for the same reason as the two above:
# with `elif [ "$lnext" = "$lstage" ]` deleted the ladder's final `else` escalates with rc 4 too,
# so this case reports ok three times against code that has lost the branch entirely.
assert_contains     "names it as the same stage twice" "$out" 'same ticket, same stage'
assert_not_contains "dispatches nothing"  "$out" 'DISPATCH'

echo "0038 AC9 — develop left the ticket waiting: escalate carrying the Waiting on question"
scaffold
add_row 0101 'Waiting on a person' develop waiting 0091
add_ticket 0101 develop waiting '[]' 0091 a/one.md
append_section 0101 '## Waiting on

Aaron — which of the two hosts holds the credential?'
seal
out="$(run_next --drive --completed develop:0101)" && rc=0 || rc=$?
assert_rc       "exits 4 — escalate"          "$rc" 4
assert_contains "carries the waiting question" "$out" 'which of the two hosts'

# The same routing decision reached down the other code path. `develop` writing `waiting` is
# routed by the completed-outcome ladder above; a `waiting` row that simply outranks everything
# below it is routed by the rank walk, and only that branch stops a driver from dispatching a
# stage onto a row whose whole state is that a person has been asked a question. Assert the
# absent DISPATCH, not just the present ESCALATE: with the branch deleted the walk falls through
# to the row beneath and `ESCALATE` is merely missing rather than wrong.
echo "0038 AC9 — a waiting top row outranks the rank walk: escalate, with no completed outcome"
scaffold
add_row 0101 'Waiting on a person' develop waiting 0091
add_row 0102 'Takeable underneath' develop ready 0092
add_ticket 0101 develop waiting '[]' 0091 a/one.md
add_ticket 0102 develop ready '[]' 0092 b/two.md
append_section 0101 '## Waiting on

Aaron — which of the two hosts holds the credential?'
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"           "$rc" 4
assert_contains     "escalates"                    "$out" 'ESCALATE'
assert_contains     "carries the waiting question" "$out" 'which of the two hosts'
assert_not_contains "dispatches nothing"           "$out" 'DISPATCH'

# The column reads `blocked` alongside the new entry, which is what makes this a case about
# RE-DERIVATION rather than about drift: since 0142 a row left at `ready` over an open blocker is
# reported as the stale cache it is and stops the driver, so scaffolding it that way here would
# test that instead, and this branch — the NOTE that reads a new blocker as re-derivable rather
# than as stuck — would never be reached again.
echo "0038 AC9 — develop gave the ticket a blocked_by: re-derive and take the next takeable row"
scaffold
add_row 0101 'Newly blocked' develop blocked 0091
add_row 0102 'Still takeable' develop ready 0092
add_ticket 0101 develop blocked '["0199"]' 0091 a/one.md
add_ticket 0102 develop ready '[]' 0092 b/two.md
add_ticket 0199 develop ready '[]' 0093 c/three.md
seal
out="$(run_next --drive --completed develop:0101)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"            "$rc" 0
assert_contains "says 0101 gained a blocker"    "$out" '0101'
assert_contains "dispatches the next row"       "$out" 'DISPATCH  develop 0102'

# 0024's property, and 0142 splits it by reader. The graph is still the authority and the column
# still only caches it — `./next develop` offers the row exactly as it always did. What changed is
# the DRIVER: a stale cache is drift, and since 0142 a driver stops on it rather than quietly
# re-deriving, because the driver is the reader that has a person to ask. Both halves are asserted
# here, because either alone reads as the whole rule.
echo "0038 AC9 / 0142 — a dependent whose close was never reconciled: offered to a session, drift to a driver"
scaffold
add_row 0102 'A stale blocked column' develop blocked 0092
add_ticket 0102 develop blocked '["0101"]' 0092 b/two.md
add_ticket 0101 develop done '[]' 0091 a/one.md
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc       "./next develop still exits 0"       "$rc" 0 "$out"
assert_contains "and still offers the re-derived row" "$out" 'TAKE      0102'
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "--drive escalates on the stale cache" "$rc" 4 "$out"
assert_contains     "naming the row"                       "$out" 'DRIFT     0102'
assert_not_contains "and dispatching nothing"              "$out" 'DISPATCH'

echo "0038 AC9 — a ticket that became a project left QUEUE.md: not an error and not a loop"
scaffold
add_row 0102 'A child slice' develop ready 0101
add_ticket 0102 develop ready '[]' 0101 b/two.md
add_project 0101
seal
out="$(run_next --drive --completed develop:0101)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"           "$rc" 0
assert_not_contains "does not escalate"            "$out" 'ESCALATE'
assert_contains     "dispatches the child slice"   "$out" 'DISPATCH  develop 0102'

echo "0038 AC9 — nothing takeable at develop is run complete, not an escalation"
scaffold
add_row 0102 'Genuinely blocked' develop blocked 0092
add_ticket 0102 develop blocked '["0199"]' 0092 b/two.md
add_ticket 0199 develop ready '[]' 0093 c/three.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 3 — run complete" "$rc" 3
assert_contains     "says the run is complete" "$out" 'COMPLETE'
assert_not_contains "does not escalate"        "$out" 'ESCALATE'
assert_not_contains "dispatches nothing"       "$out" 'DISPATCH'

# The general form of the advisory-PASS loop, and the half that stops a naive guard from breaking
# crash recovery: a supervisor killed after dispatch but before the stage claimed leaves the row
# `ready`, and re-deriving must dispatch it rather than escalate. So the guard needs the completed
# outcome, and the same backlog routes two different ways depending on whether one is supplied.
echo "0038 AC9 — the same stage twice needs a completed outcome in between"
scaffold
add_row 0101 'Reached verify twice' verify ready 0091
add_ticket 0101 verify ready '[]' 0091 a/one.md
seal
out="$(run_next --drive --completed verify:0101)" && rc=0 || rc=$?
assert_rc       "with an outcome supplied, exits 4" "$rc" 4
assert_contains "escalates"                          "$out" 'ESCALATE'
assert_contains "names the guard, not the fallback"  "$out" 'same ticket, same stage'
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "with no outcome supplied, exits 0"  "$rc" 0
assert_contains "dispatches rather than escalating"  "$out" 'DISPATCH  verify 0101'

# --- AC10 — anything unrecognised stops -------------------------------------------------------
echo "0038 AC10 — a state matching no routing rule escalates rather than falling through"
scaffold
add_row 0101 'An unknown stage' frobnicate ready 0091
add_ticket 0101 frobnicate ready '[]' 0091 a/one.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"      "$rc" 4
assert_contains     "names the unknown stage" "$out" 'frobnicate'
assert_not_contains "dispatches nothing"      "$out" 'DISPATCH'

echo "0038 AC10 — a completed ticket with neither a row nor an item file escalates"
scaffold
add_row 0102 'A takeable row' develop ready 0092
add_ticket 0102 develop ready '[]' 0092 b/two.md
seal
out="$(run_next --drive --completed develop:0101)" && rc=0 || rc=$?
assert_rc       "exits 4 — escalate" "$rc" 4
assert_contains "names the ticket"   "$out" '0101'

# --- AC11 — the exit codes are the named ones, and both modes are documented -------------------
echo "0038 AC11 — --help lists both new modes"
scaffold
seal
out="$(run_next --help)" && rc=0 || rc=$?
assert_rc       "exits 0"        "$rc" 0
# Anchored to each mode's own line in the listing, never to the bare flag: `--drive` also appears
# in the trailing paragraph explaining the exit codes, so `assert_contains '--drive'` is satisfied
# by prose while `usage()` documents no such mode — a user running --help cannot then discover it
# exists (`testing-conventions.md`, anchor an assertion to the claim, not to the document that
# contains it). The `--findings` twin was genuine when written and carries the same defect shape.
assert_contains "lists --drive as a mode"    "$out" './next --drive'
assert_contains "lists --findings as a mode" "$out" './next --findings'

echo "0038 AC11 — the findings gate has its own code, distinct from a dispatch"
scaffold
set_threshold 2
add_row 0101 'A takeable row' develop ready 0091
add_ticket 0101 develop ready '[]' 0091 a/one.md
add_findings "$(printf -- '- 2026-01-02 — one entry.\n- **2026-01-03 — two entries.**')"
seal
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc       "exits 5 — the findings gate" "$rc" 5
assert_contains "dispatches retro"            "$out" 'retro'
assert_contains "states the count"            "$out" '2'

# `findings_gate` carries its own shape check, on a different code path from `--findings` mode's:
# AC6's guard fixture exercises the reporting path and reaches none of this. Ungated, a driver
# proceeds on a count the script has already established is low, which is this ticket's Problem
# section arriving through the driver rather than the reporting path.
echo "0038 AC11 — --drive escalates rather than dispatching on a FINDINGS.md shape it cannot count"
scaffold
set_threshold 8
add_row 0101 'A takeable row' develop ready 0091
add_ticket 0101 develop ready '[]' 0091 a/one.md
add_findings "$(printf -- '- 2026-01-02 — a bare-date entry.\n- a bullet with no date at all, which neither shape covers.')"
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"                  "$rc" 4
assert_contains     "names the unrecognised shape"        "$out" 'an entry shape the count does not recognise'
assert_contains     "points at the offending line"        "$out" 'MALFORMED'
assert_not_contains "dispatches nothing on a bad count"   "$out" 'DISPATCH'

# `--completed <stage>` with no id is the form `usage` documents as `[:<id>]` optional — a stage
# that finished owing no ticket of its own. Ungated, a continuable run stops and asks a person,
# and the message it stops with carries a blank where the ticket id should be.
echo "0038 AC11 — a completed stage with no ticket of its own chooses the next gate"
scaffold
add_row 0101 'A takeable row' develop ready 0091
add_ticket 0101 develop ready '[]' 0091 a/one.md
seal
out="$(run_next --drive --completed develop)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"                "$rc" 0
assert_contains "says the stage owed no ticket"     "$out" 'finished with no ticket of its own'
assert_contains "and dispatches the next gate"      "$out" 'DISPATCH  develop 0101'

# Every pre-existing invocation keeps the code it always returned. `next <stage>` spending 0 on
# "nothing is takeable" is the collision --drive exists to avoid, and it must NOT be corrected
# here: three closed tickets and two scripts read that 0.
echo "0038 AC11 — the pre-existing exit codes are unchanged"
scaffold
add_row 0101 'A verify row' verify ready 0091
add_ticket 0101 verify ready '[]' 0091 a/one.md
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc       "next <stage> still spends 0 on nothing takeable" "$rc" 0
assert_contains "and still says so"  "$out" 'nothing is takeable at stage develop'
out="$(run_next --waiting)" && rc=0 || rc=$?
assert_rc "next --waiting still exits 0 when nothing waits" "$rc" 0
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc "next --drift still exits 0 when nothing drifted" "$rc" 0
out="$(run_next frobnicate)" && rc=0 || rc=$?
assert_rc "an unknown stage is still a usage error" "$rc" 2
out="$(run_next)" && rc=0 || rc=$?
assert_rc "the no-argument summary still exits 0" "$rc" 0
assert_contains "and still prints the summary" "$out" 'BY STAGE:'

echo "0038 AC11 — --drive rejects an argument it does not know as a usage error"
scaffold
add_row 0101 'A verify row' verify ready 0091
add_ticket 0101 verify ready '[]' 0091 a/one.md
seal
out="$(run_next --drive --frobnicate)" && rc=0 || rc=$?
assert_rc "exits 2 — usage" "$rc" 2
out="$(run_next --drive --completed)" && rc=0 || rc=$?
assert_rc "a --completed with no value is a usage error" "$rc" 2
# The guard needs an intervening outcome, not a history. Accepting a list while reading one element
# of it is a trap for the caller, so a second is refused rather than silently dropped.
out="$(run_next --drive --completed develop:0101 --completed verify:0101)" && rc=0 || rc=$?
assert_rc       "a second --completed is a usage error" "$rc" 2
assert_contains "and says which one it refused"         "$out" 'verify:0101'

# --- AC28 — the new modes survive a column move -----------------------------------------------
# 0006 exists because the pre-existing modes read fixed indices and report wrong values when a
# column moves. This table reorders every column AND adds one the script has never heard of, so an
# index-based reader cannot pass by luck.
echo "0038 AC28 — a reordered table with an extra column gives the same decision"
scaffold 'Status | Owner | ID | Next | Title'
add_row_cells 'ready | nobody | 0101 | verify | A built ticket'
add_ticket 0101 verify ready '[]' 0091 a/one.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — the same decision as the canonical shape" "$rc" 0
assert_contains "dispatches verify"  "$out" 'DISPATCH  verify 0101'

echo "0038 AC28 — a table with no Status column fails loudly"
scaffold 'ID | Title | Next | Parent'
add_row_cells '0101 | A built ticket | verify | 0091'
add_ticket 0101 verify ready '[]' 0091 a/one.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 1 — malformed"        "$rc" 1
assert_contains     "names the missing column"   "$out" 'Status'
assert_not_contains "reads no row as takeable"   "$out" 'DISPATCH'

# --- AC29 — one read answers depth as well as the decision ------------------------------------
# Two gates rather than two rows: 0101 and 0102 share neither a parent nor a path in `expects:`, so
# they cannot batch, and the design row below them is what the run would halt on.
echo "0038 AC29 — one invocation reports the decision and how deep the backlog is"
scaffold
add_row 0101 'First gate'  develop ready 0091
add_row 0102 'Second gate' develop ready 0092
add_row 0103 'Undecided'   design  ready 0093
add_ticket 0101 develop ready '[]' 0091 a/one.md
add_ticket 0102 develop ready '[]' 0092 b/two.md
add_ticket 0103 design  ready '[]' 0093 c/three.md
append_section 0103 '## Open design question

Where does the control live?'
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"                 "$rc" 0
assert_contains "dispatches the first gate"          "$out" 'DISPATCH  develop 0101'
assert_contains "reports the depth"                  "$out" 'DEPTH     2'
# 0159 FR3: a READY design row is no longer where a run runs dry, because the run dispatches it.
# The stopper walks past it to the end of the queue. The reason is asserted, not the id alone —
# with the arm deleted the row falls to the unknown-next arm, which prints a different reason
# (`testing-conventions.md`, pin a ladder arm by its wording).
assert_contains     "runs dry past the ready design row" "$out" 'runs dry at the end of the queue'
assert_not_contains "which is no longer a person's call" "$out" "0103 (next: design"

# --- AC29 — the stopper's other arms, each pinned by its wording rather than by the id ---------
echo "0038 AC29 — the depth line halts on a waiting row and says a person holds it"
scaffold
add_row 0101 'A takeable row' develop ready    0091
add_row 0102 'Held for an answer' develop waiting 0092
add_ticket 0101 develop ready   '[]' 0091 a/one.md
add_ticket 0102 develop waiting '[]' 0092 b/two.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"                    "$rc" 0
assert_contains "the waiting row is not a takeable gate" "$out" 'DEPTH     1'
assert_contains "and it is what the run runs dry at"     "$out" '0102 (waiting on a person)'

echo "0038 AC29 — the depth line halts on a next: value no rule covers, and says so"
scaffold
add_row 0101 'A takeable row' develop     ready 0091
add_row 0102 'An unknown stage' frobnicate ready 0092
add_ticket 0101 develop    ready '[]' 0091 a/one.md
add_ticket 0102 frobnicate ready '[]' 0092 b/two.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"               "$rc" 0
assert_contains "names the unroutable stage as the stopper" "$out" "0102 (next: 'frobnicate' — no routing rule covers it)"

echo "0038 AC29 — a queue nothing halts on runs dry at its end rather than at a row"
scaffold
add_row 0101 'A takeable row' develop ready 0091
add_row 0102 'A verify row'   verify  ready 0092
add_ticket 0101 develop ready '[]' 0091 a/one.md
add_ticket 0102 verify  ready '[]' 0092 b/two.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"          "$rc" 0
assert_contains "runs dry at the end, not at a row" "$out" 'runs dry at the end of the queue'

# `depth_stopper` steps over exactly what the rank walk steps over — in-progress and blocked.
# Without these two cases either skip can be deleted and the line then halts on a row no person
# is being asked anything about, naming it as the thing that stops the run.
# 0159: the STOPPER here is a `next: queue` row, not a ready design row. A ready design row is
# dispatched now, so it stops nothing — and this case's subject is the row above it being stepped
# over, which the swap leaves untouched.
echo "0038 AC29 — the depth line steps over an in-progress row rather than halting on it"
scaffold
add_row 0101 'A takeable row'    develop ready       0091
add_row 0102 'Held by a session' design  in-progress 0092
add_row 0103 'The real stopper'  queue   ready       0093
add_ticket 0101 develop ready       '[]' 0091 a/one.md
add_ticket_held 0102 design in-progress '[]' 0092 b/two.md '"tok9"'
add_ticket 0103 queue   ready       '[]' 0093 c/three.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"                     "$rc" 0
assert_contains     "halts on the row a person can act on"   "$out" 'runs dry at 0103'
assert_not_contains "not on the one another session holds"   "$out" 'runs dry at 0102'

echo "0038 AC29 — the depth line steps over a blocked row rather than halting on it"
scaffold
add_row 0101 'A takeable row'   develop ready   0091
add_row 0102 'Still blocked'    design  blocked 0092
add_row 0103 'The real stopper' queue   ready   0093
add_row 0090 'The open blocker' verify  ready   0090
add_ticket 0101 develop ready   '[]'       0091 a/one.md
add_ticket 0102 design  blocked '["0090"]' 0092 b/two.md
add_ticket 0103 queue   ready   '[]'       0093 c/three.md
add_ticket 0090 verify  ready   '[]'       0090 d/four.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"                   "$rc" 0
assert_contains     "halts on the row nothing blocks"      "$out" 'runs dry at 0103'
assert_not_contains "not on the one still blocked"         "$out" 'runs dry at 0102'

# The gate count is the other half of AC29, and the pool it counts is filtered three ways. A row
# another session holds, a row waiting on a person and a row still blocked are all rows this run
# cannot take, so counting any of them reports a depth the driver cannot actually spend.
echo "0038 AC29 — in-progress and waiting rows are not counted as takeable gates"
scaffold
add_row 0101 'A takeable row'    develop ready       0091
# The held row sits at `verify`: a held develop row now makes every develop dispatch wait (0234 FR29).
add_row 0102 'Held by a session' verify  in-progress 0092
add_row 0103 'Held for an answer' develop waiting    0093
add_ticket 0101 develop ready       '[]' 0091 a/one.md
add_ticket_held 0102 verify  in-progress '[]' 0092 b/two.md '"tok9"'
add_ticket 0103 develop waiting     '[]' 0093 c/three.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"               "$rc" 0
assert_contains "counts only the row this run can take" "$out" 'DEPTH     1'

echo "0038 AC29 — a blocked row is not counted as a takeable gate"
scaffold
add_row 0101 'A takeable row'   develop ready   0091
add_row 0102 'Still blocked'    develop blocked 0092
add_row 0090 'The open blocker' verify  ready   0090
add_ticket 0101 develop ready   '[]'       0091 a/one.md
add_ticket 0102 develop blocked '["0090"]' 0092 b/two.md
add_ticket 0090 verify  ready   '[]'       0090 d/four.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"                     "$rc" 0
assert_contains "counts only the row nothing blocks"     "$out" 'DEPTH     1'

echo "0038 FR8 — tickets sharing a parent are one gate, dispatched together"
scaffold
add_row 0101 'First slice'  develop ready 0091
add_row 0102 'Second slice' develop ready 0091
add_ticket 0101 develop ready '[]' 0091 a/one.md
add_ticket 0102 develop ready '[]' 0091 b/two.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"       "$rc" 0
assert_contains "dispatches both as one gate" "$out" 'DISPATCH  develop 0101 0102'
assert_contains "counts one gate deep"        "$out" 'DEPTH     1'

echo "0038 FR8 — tickets whose expects overlap are one gate even under different parents"
scaffold
add_row 0101 'One file'      develop ready 0091
add_row 0102 'The same file' develop ready 0092
add_ticket 0101 develop ready '[]' 0091 shared/file.md
add_ticket 0102 develop ready '[]' 0092 shared/file.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"          "$rc" 0
assert_contains "dispatches both as one gate" "$out" 'DISPATCH  develop 0101 0102'

# --- 0136 — a gate is disjoint from every other gate, not just from its own lead --------------
# The discriminating fixture: 0102 shares `shared/one.md` with the lead and `shared/two.md` with
# 0103, while 0103 shares nothing with the lead. Testing each candidate against the LEAD's
# `expects:` puts 0102 in and leaves 0103 to form a second gate that collides with the first;
# testing against the gate's ACCUMULATED scope pulls 0103 in too. A fixture where the third row
# overlaps the lead cannot tell the two rules apart.
echo "0136 AC1 — a row overlapping a non-lead member joins that member's gate"
scaffold
add_row 0101 'The lead'       develop ready 0091
add_row 0102 'Shares both'    develop ready 0092
add_row 0103 'Shares the second only' develop ready 0093
add_ticket         0101 develop ready '[]' 0091 shared/one.md
add_ticket_expects 0102 develop ready '[]' 0092 '
  - shared/one.md
  - shared/two.md'
add_ticket         0103 develop ready '[]' 0093 shared/two.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"                        "$rc" 0
assert_contains "dispatches all three as one gate"          "$out" 'DISPATCH  develop 0101 0102 0103'
assert_contains "and counts one takeable gate"              "$out" 'DEPTH     1'

# AC3's negative: accumulation with no termination condition merges everything reachable, and the
# rows below are not reachable from each other at all. Without this case the fix could be written
# as a transitive closure over the whole pool and stay green.
echo "0136 AC3 — rows sharing no file are still two gates"
scaffold
add_row 0101 'First gate'  develop ready 0091
add_row 0102 'Second gate' develop ready 0092
add_ticket 0101 develop ready '[]' 0091 a/one.md
add_ticket 0102 develop ready '[]' 0092 b/two.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"                "$rc" 0
assert_contains     "dispatches the first row"          "$out" 'DISPATCH  develop 0101'
assert_not_contains "and does not batch the second with it" "$out" '0101 0102'
assert_contains     "and counts two takeable gates"     "$out" 'DEPTH     2'

# The *other* in-progress branch. This one and the case below are two different code paths, the
# same way AC9's two waiting cases are: with a completed outcome supplied, `--drive` reads the row
# the stage just finished (phase A) and a row still in-progress there means the stage never
# released its claim; with none supplied, it walks the rank and steps such a row over as another
# session's. Not an FR8 row, so it owes no AC — but it was the last branch in the ladder with no
# fixture, and the wording is the only thing that pins it: with the branch deleted the final `else`
# escalates too, so rc 4 and ESCALATE alone stay green.
echo "0038 FR8 — a completed stage that never released its claim: escalate"
scaffold
add_row 0101 'Still held' verify in-progress 0091
add_ticket_held 0101 verify in-progress '[]' 0091 a/one.md '"tok9"'
seal
out="$(run_next --drive --completed develop:0101)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"              "$rc" 4
assert_contains     "escalates"                       "$out" 'ESCALATE'
assert_contains     "names the unreleased claim"      "$out" 'the claim was never released'
assert_not_contains "dispatches nothing"              "$out" 'DISPATCH'

echo "0038 FR8 — an in-progress row is stepped over, not taken"
scaffold
# The held row sits at `verify`: a held develop row now makes every develop dispatch wait (0234 FR29,
# guarded by the 0234 AC29 block), so stepping over a held row is shown at another stage.
add_row 0101 'Held by another session' verify  in-progress 0091
add_row 0102 'Free'                    develop ready       0092
add_ticket_held 0101 verify  in-progress '[]' 0091 a/one.md '"tok9"'
add_ticket 0102 develop ready '[]' 0092 b/two.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"        "$rc" 0
assert_contains "names the held row"        "$out" '0101'
assert_contains "dispatches the free row"   "$out" 'DISPATCH  develop 0102'

# --- 0044 AC2 — a scalar frontmatter value carrying a trailing comment --------------------------
# `fm()` took everything after `key:` and stripped only surrounding quotes, so an annotated token
# came back as `aa11" # mine`. `close` compares that string against the token it is given before it
# will close anything, and this is the reader both scripts share the shape of.
echo "0044 AC2 — a commented scalar reads as its bare value"
scaffold
add_row 0001 'A free row' develop ready 0000
add_row 0002 'Held with an annotated token' develop in-progress 0000
add_item 0001 ready '[]'
add_item_commented_scalar 0002 in-progress '"aa11" # minted this session'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_contains "prints the bare token" "$out" '0002 [aa11]'
assert_not_contains "not the comment with it" "$out" '#'

# The take line reads `size:` and `qa_level:` through the same scalar reader, so the defect is
# pinned on the row being offered too — not only on the held row's token.
echo "0044 AC2 — and the offered row's own scalars are read the same way"
scaffold
add_row 0003 'A free row with annotated frontmatter' develop ready 0000
add_item_commented_scalar 0003 ready ''
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_contains "offers the row" "$out" 'TAKE      0003'
assert_contains "the size is read without its comment" "$out" 'size s | qa unit'
assert_not_contains "no comment reaches the take line" "$out" '#'

# --- 0045 — the take loop crosses itself against the held file set ------------------------------
# `./next <stage>` printed TAKE on a row whose `expects:` was held by another session and printed
# the proof four lines below, in the same output. The loop filtered on stage, `blocked_by` and the
# Status column; `show_claimed` ran afterward and independently, and neither consulted the other.
#
# The collision cases need `expects:` and `touches:` to vary independently per row, which no
# earlier helper offers: `add_ticket` hardwires an empty `touches:`, and `add_item_lists` hardwires
# the same one-line `expects:` on every row it writes.
#
# $1 id, $2 next, $3 status, $4 one expects path, $5 the touches block body — a leading newline
# then `  - ` entries, or empty for none — $6 claimed_by written verbatim, e.g. '"aa11"' or empty.
add_item_scope() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: $2
status: $3
qa_level: unit
size: s
parent:
blocked_by: []
expects:
  - $4  # new
claimed_by: $6
claimed_at: 2026-08-24T00:00:00Z
touches:$5
---

## Problem
ITEM
}

# A held row that declares neither field, so the fallback has nothing to fall back to. Written as
# its own helper rather than as `add_item_scope` with an empty path, because `  - ` with nothing
# after it is a list entry, not an absent list, and the two read differently to `fm_list`.
#
# $1 id, $2 next, $3 status
add_item_blank_scope() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: $2
status: $3
qa_level: unit
size: s
parent:
blocked_by: []
expects:
claimed_by: "bb22"
claimed_at: 2026-08-24T00:00:00Z
touches:
---

## Problem
ITEM
}

# One COLLIDES line, whole, for the given id — asserted entire for the same reason `claimed_line`
# is: the row, the path and the holder have to appear on one line to be the report FR3 asks for,
# and three separate substring matches over the whole output would pass on three unrelated lines.
collides_line() { printf '%s\n' "$1" | grep "^COLLIDES  $2 " || true; }

# The fixture AC1, AC2 and AC3 all read: a colliding top row, a clear row below it, one holder.
scope_fixture() {
  scaffold
  add_row 0001 'Topmost, and colliding' develop ready 0000
  add_row 0002 'Lower, and clear' develop ready 0000
  add_row 0003 'Held by another session' develop in-progress 0000
  add_item_scope 0001 develop ready     shared/file.md '' ''
  add_item_scope 0002 develop ready     free/file.md   '' ''
  add_item_scope 0003 develop in-progress other/file.md "$(printf '\n  - shared/file.md')" '"aa11"'
  seal
}

echo "0045 AC1 — a row whose expects intersects a held touches is not offered"
scope_fixture
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_not_contains "no TAKE on the colliding top row" "$out" 'TAKE      0001'

echo "0045 AC2 — the walk continues to the first row that is clear"
scope_fixture
out="$(run_next develop)" && rc=0 || rc=$?
assert_contains "offers the lower clear row" "$out" 'TAKE      0002'
assert_contains "with its own expects"       "$out" 'EXPECTS   free/file.md'

echo "0045 AC3 — the row stepped over is reported with the path and the holder"
scope_fixture
out="$(run_next develop)" && rc=0 || rc=$?
line="$(collides_line "$out" 0001)"
assert_contains "names the row stepped over" "$line" 'COLLIDES  0001'
assert_contains "names the intersecting path" "$line" 'shared/file.md'
assert_contains "names the row that holds it" "$line" '0003'
# The path that does NOT intersect must not be reported as the reason — a report naming every path
# either row declares is not a report of the collision.
assert_not_contains "does not name the holder's other file" "$line" 'other/file.md'

echo "0045 AC4 — every row colliding reads differently from an empty stage"
scaffold
add_row 0001 'The only develop row, and colliding' develop ready 0000
add_row 0003 'Held by another session' develop in-progress 0000
add_item_scope 0001 develop ready     shared/file.md '' ''
add_item_scope 0003 develop in-progress other/file.md "$(printf '\n  - shared/file.md')" '"aa11"'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_contains     "says the stage is held, not empty" "$out" 'every takeable develop row collides'
assert_not_contains "not the empty-stage wording"       "$out" 'nothing is takeable at stage develop'

echo "0045 AC5 — a held row with no touches falls back to its expects, labelled predicted"
scaffold
add_row 0001 'A free row' develop ready 0000
add_row 0002 'Held, nothing declared' develop in-progress 0000
add_item_scope 0001 develop ready       free/file.md    '' ''
add_item_scope 0002 develop in-progress guessed/file.md '' '"aa11"'
seal
out="$(run_next develop)" && rc=0 || rc=$?
line="$(claimed_line "$out" 0002)"
assert_contains "falls back to the expects entry" "$line" 'guessed/file.md'
assert_contains "labels it as the weaker field"   "$line" 'predicted'
assert_contains "and still says to ask"           "$line" 'assume held, ask'
assert_contains "the free row is still offered"   "$out" 'TAKE      0001'

# The fallback is a display, not a claim, and the case above does not pin that: its free row shares
# no path with the held row under either field, so widening the held set to `touches: + expects:`
# leaves it green. This one separates them — the candidate collides with the held row's PREDICTED
# scope and with nothing it has actually claimed — because which field the filter reads is a real
# decision (0045 FR1) and a wider one would refuse rows on a guess nobody checked against the code.
echo "0045 FR1 — the filter reads touches, not the held row's predicted expects"
scaffold
add_row 0001 'Colliding with a prediction only' develop ready 0000
add_row 0002 'Held, nothing declared' develop in-progress 0000
add_item_scope 0001 develop ready       guessed/file.md '' ''
add_item_scope 0002 develop in-progress guessed/file.md '' '"aa11"'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_contains     "the row is offered"                 "$out" 'TAKE      0001'
assert_not_contains "and not refused on the prediction"  "$out" 'COLLIDES  0001'
assert_contains     "the prediction is still surfaced"   "$(claimed_line "$out" 0002)" 'predicted'

echo "0045 AC5 — a held row with neither field keeps the original wording"
scaffold
add_row 0001 'A free row' develop ready 0000
add_row 0002 'Held, and declaring nothing at all' develop in-progress 0000
add_item_scope 0001 develop ready free/file.md '' ''
add_item_blank_scope 0002 develop in-progress
seal
out="$(run_next develop)" && rc=0 || rc=$?
line="$(claimed_line "$out" 0002)"
assert_contains "still says nothing is declared" "$line" 'none declared — assume held, ask'

echo "0045 AC6 — the held set is not filtered by stage: a verify claim counts"
scaffold
add_row 0001 'A develop row' develop ready 0000
add_row 0002 'Held at verify' verify in-progress 0000
add_item_scope 0001 develop ready      shared/file.md '' ''
add_item_scope 0002 verify in-progress other/file.md "$(printf '\n  - shared/file.md')" '"aa11"'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_not_contains "no TAKE across a live verify claim" "$out" 'TAKE      0001'
assert_contains     "and the collision is reported"      "$out" 'COLLIDES  0001'


# --- 0067 AC5/AC6 — an exclusive claim collides with every row ---------------------------------
# `touches: "*"` is how a cross-cutting change declares that it holds the whole tree
# (references/CONCURRENCY.md, *A change that touches every file takes an exclusive claim*). Before
# this, `paths_shared` matched path words exactly, so a `"*"` entry collided with nothing at all and
# the change was invisible to the one mechanism that reports scope.
#
# AC5 and AC6 are a PAIR on purpose: the second is what proves the first is testing HELDNESS and not
# the literal string. Without it, a filter that collided on `"*"` wherever it appeared would pass
# AC5 while freezing the stage against a stale `touches:` on an unheld row.

echo "0067 AC5 — a held exclusive claim collides with a row sharing none of its paths"
scaffold
add_row 0001 'A row sharing nothing with the holder' develop ready 0000
add_row 0002 'The cross-cutting change, held' develop in-progress 0000
add_item_scope 0001 develop ready       free/file.md  '' ''
add_item_scope 0002 develop in-progress other/file.md "$(printf '\n  - "*"')" '"aa11"'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
line="$(collides_line "$out" 0001)"
assert_contains     "the row is reported as colliding" "$line" 'COLLIDES  0001'
assert_contains     "naming the holder"                "$line" '0002'
assert_contains     "and its token"                    "$line" 'aa11'
assert_not_contains "and no row is offered"            "$out"  'TAKE      0001'

echo "0067 AC5 — the inline list form declares the same hold"
scaffold
add_row 0001 'A row sharing nothing with the holder' develop ready 0000
add_row 0002 'The cross-cutting change, held' develop in-progress 0000
add_item_scope 0001 develop ready free/file.md '' ''
add_item_lists  0002 in-progress '[]' ' ["*"]'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_contains     "the inline form collides too" "$(collides_line "$out" 0001)" 'COLLIDES  0001'
assert_not_contains "and no row is offered"        "$out" 'TAKE      0001'

# A candidate declaring NO paths is the case a path-intersection filter structurally cannot catch:
# there is nothing to intersect, so `paths_shared` is empty however wide the holder's scope is.
echo "0067 AC5 — it collides with a candidate that declares no paths at all"
scaffold
add_row 0001 'A row declaring nothing' develop ready 0000
add_row 0002 'The cross-cutting change, held' develop in-progress 0000
# Written inline rather than via `add_item_blank_scope`, which hardcodes a `claimed_by` — a HELD
# candidate is skipped by the take loop before any collision is computed, so that helper would have
# made this case green for a reason that has nothing to do with the exclusive claim.
cat > "$FIX/.tickets/items/0001-fixture.md" <<'ITEM'
---
id: "0001"
title: Fixture 0001
next: develop
status: ready
qa_level: unit
size: s
parent:
blocked_by: []
expects:
claimed_by:
claimed_at:
touches:
---

## Problem
ITEM
add_item_scope 0002 develop in-progress other/file.md "$(printf '\n  - "*"')" '"aa11"'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_contains     "the empty-scope row still collides" "$(collides_line "$out" 0001)" 'COLLIDES  0001'
assert_not_contains "and no row is offered"              "$out" 'TAKE      0001'

echo "0067 AC5 — every row colliding on it reads as held, not as an empty stage"
scaffold
add_row 0001 'The only takeable row' develop ready 0000
add_row 0002 'The cross-cutting change, held' develop in-progress 0000
add_item_scope 0001 develop ready       free/file.md  '' ''
add_item_scope 0002 develop in-progress other/file.md "$(printf '\n  - "*"')" '"aa11"'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_contains     "says the stage is held" "$out" 'every takeable develop row collides'
assert_not_contains "not the empty-stage wording" "$out" 'nothing is takeable at stage develop'

echo "0067 AC6 — an unheld row's stale exclusive touches collides with nothing"
scaffold
add_row 0001 'A row sharing nothing' develop ready 0000
add_row 0002 'Not held, with a stale exclusive touches' develop ready 0000
add_item_scope 0001 develop ready free/file.md  '' ''
add_item_scope 0002 develop ready other/file.md "$(printf '\n  - "*"')" ''
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_contains     "the top row is offered"   "$out" 'TAKE      0001'
assert_not_contains "and nothing collides"     "$out" 'COLLIDES  0001'
# --- 0086 AC8 — the take line carries close_by ------------------------------------------------
# A develop session reads this one line to decide what it is taking on, and `close_by` decides
# whether that session closes the ticket itself or hands it to a QA pass. Printed unconditionally,
# so the pair of cases below is the point: the DEFAULT is asserted as well as the opted-in value,
# because a conditional print would leave the commonest branch with no case on it at all.
echo "0086 AC8 — the take line prints close_by alongside size and qa"
scaffold
add_row 0001 'A light ticket' develop ready 0000
add_item_close_by 0001 ready '[]' 'close_by: develop'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_contains "the whole take line, in order" "$out" 'TAKE      0001 | A light ticket | size s | qa unit | close develop'

echo "0086 AC8/AC9 — and an item with no close_by: line reads as verify, not as blank"
scaffold
add_row 0001 'An ordinary ticket' develop ready 0000
add_item_close_by 0001 ready '[]' ''
assert_not_contains "the fixture really has no close_by: line" "$(cat "$FIX/.tickets/items/0001-fixture.md")" 'close_by'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_contains "absent prints the default, never an empty field" "$out" 'TAKE      0001 | An ordinary ticket | size s | qa unit | close verify'

# ==============================================================================================
# 0115 — --drift sees a row and its item disagreeing
#
# The defect: `--drift` compared the Status column against `blocked_by` and nothing else, while
# three prose sites told sessions it also caught a row and its item disagreeing. Driven on exactly
# that shape it printed `no drift` and exited 0 — including over a `handoff` with its queue write
# mutated away, which is why tests/handoff.test.sh AC4 was a guard that could not fail.

# `assert_contains` cannot say "once", and AC4's whole claim is a line COUNT for one id: two lines
# for one row both contain it. This is the shape `testing-conventions.md` calls a guard that runs
# and cannot fail.
assert_eq() {
  if [ "$2" = "$3" ]; then ok "$1"; saw_on_pass "$2"; else
    bad "$1"; echo "         expected exactly:"; saw "$3"; echo "         got:"; saw "$2"; fi
}

# How many lines of $1 name $2.
lines_naming() { printf '%s\n' "$1" | grep -c "$2" || true; }

echo "0115 AC1 — a row whose Next cell disagrees with its item's next: is named, with both values"
scaffold
add_row 0001 'A handed-off row' develop ready 0000
add_ticket 0001 verify ready '[]' 0000 a/one.md
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc"
assert_contains "names the row"             "$out" '0001'
assert_contains "says what the row holds"   "$out" 'row Next develop'
assert_contains "says what the item holds"  "$out" 'item next: verify'

echo "0115 AC2 — a row whose Status cell disagrees with its item's status: is named, with both values"
# The item is HELD, so the tokenless check below cannot absorb this case: a fixture with an empty
# `claimed_by:` reds under the same mutation on the adjacent branch's wording instead of this one,
# which is the ladder absorption `testing-conventions.md` says to pin each branch against.
scaffold
add_row 0001 'A half-applied hand-off' develop in-progress 0000
add_item_lists 0001 ready '[]' ''
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc"
assert_contains "names the row"             "$out" '0001'
assert_contains "says what the row holds"   "$out" 'row Status in-progress'
assert_contains "says what the item holds"  "$out" 'item status: ready'

echo "0115 AC3 — a row at in-progress over an item nobody holds is named as tokenless"
# Distinct from AC2: 0029 settled *held* as a non-empty `claimed_by:` and nothing else, so a row
# and its item can agree on in-progress with the ticket held by nobody at all.
scaffold
add_row 0001 'A tokenless row' develop in-progress 0000
add_ticket 0001 develop in-progress '[]' 0000 a/one.md
assert_not_contains "the fixture really leaves claimed_by: empty" \
  "$(cat "$FIX/.tickets/items/0001-fixture.md")" 'claimed_by: '
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc"
assert_contains "names the row"                  "$out" '0001'
assert_contains "says the row reads in-progress" "$out" 'row Status in-progress'
assert_contains "says nobody holds it"           "$out" 'item claimed_by: empty'

echo "0115 AC4 — a stale blocked cache over a disagreeing status is one line, not two"
scaffold
add_row 0001 'A stale-blocked row' develop blocked 0000
add_ticket 0001 develop ready '["0002"]' 0000 a/one.md
add_ticket 0002 develop done '[]' 0000 a/two.md
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc"
assert_contains "the blocked check keeps precedence" "$out" 'written blocked'
assert_eq "the row is reported once" "$(lines_naming "$out" '0001')" 1

echo "0115 AC5 — a row with no item file is named as that, not as a disagreement with the empty string"
scaffold
add_row 0001 'A row whose item vanished' develop ready 0000
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc"
assert_contains     "names the row"                   "$out" '0001'
assert_contains     "says the item does not resolve"  "$out" 'no item file'
assert_not_contains "does not read empty as a stage"  "$out" 'item next:'
assert_not_contains "does not read empty as a status" "$out" 'item status:'

echo "0115 AC6 — a backlog whose rows and items agree, with a real holder, still reads no drift"
scaffold
add_row 0001 'A held row' develop in-progress 0000
add_item_lists 0001 in-progress '[]' ''
add_row 0003 'A ready row' verify ready 0000
add_ticket 0003 verify ready '[]' 0000 a/three.md
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0
assert_contains     "says there is no drift" "$out" 'no drift'
assert_not_contains "names no row"           "$out" 'DRIFT'

# ==============================================================================================
# 0140 — a held item under a ready row
#
# The defect: takeability was read off the Status column, and ownership lives in the item's
# `claimed_by:` (references/CONCURRENCY.md, *A stage writes only the ticket it holds*). So a row
# written `ready` over a held item was offered to a second session, `--drift` called it no drift,
# and `--drive` would dispatch an unattended session onto it. Driven on exactly that shape.

# An item carrying a live claim alongside its own status and blocked_by. No existing helper writes
# this pair: `add_item_scope` hardwires `blocked_by: []` and `add_item_lists` hardwires the token.
#
# $1 id, $2 status, $3 blocked_by inline, $4 claimed_by written verbatim, $5 one expects path
add_item_held() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: develop
status: $2
qa_level: unit
size: s
parent:
blocked_by: $3
expects:
  - $5  # new
claimed_by: $4
claimed_at: 2026-09-09T00:00:00Z
touches:
---

## Problem
ITEM
}

echo "0140 AC1/AC2 — a ready row over a held item is skipped, naming the id and the token"
scaffold
add_row 0001 'Ready by the column, held by the item' develop ready 0000
add_item_held 0001 ready '[]' '"tok9"' some/file.md
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc           "exits 0"                       "$rc" 0 "$out"
assert_not_contains "does not offer the held row"   "$out" 'TAKE      0001'
skip="$(printf '%s\n' "$out" | grep '^SKIP      0001 ' || true)"
assert_contains     "names the id on a skip line"   "$skip" '0001'
assert_contains     "and names the token holding it" "$skip" 'tok9'

echo "0140 AC3 — a held row ranked above a clear one does not stop the walk"
scaffold
add_row 0001 'Held, and topmost' develop ready 0000
add_row 0002 'Clear, and below it' develop ready 0000
add_item_held 0001 ready '[]' '"tok9"' held/file.md
add_item_scope 0002 develop ready free/file.md '' ''
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc       "exits 0"                      "$rc" 0 "$out"
assert_contains "skips the held row"           "$out" 'SKIP      0001'
assert_contains "and still offers the clear one" "$out" 'TAKE      0002'

echo "0140 AC4 — a row both held and blocked reports once, the open blocker"
scaffold
add_row 0001 'Held and blocked' develop ready 0000
add_item_held 0001 ready '["0002"]' '"tok9"' held/file.md
add_item 0002 ready '[]'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc       "exits 0"                        "$rc" 0 "$out"
assert_contains "reports the open blocker"       "$out" 'blocked_by still open'
assert_eq       "and reports the row exactly once" "$(lines_naming "$out" '^SKIP      0001 ')" 1

echo "0140 AC5/AC6 — --drift names a ready row over a held item, once, and exits 1"
scaffold
add_row 0001 'Ready by the column, held by the item' develop ready 0000
add_item_held 0001 ready '[]' '"tok9"' some/file.md
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc       "exits 1"                         "$rc" 1 "$out"
assert_contains "names the id"                    "$out" '0001'
assert_contains "and the token holding it"        "$out" 'tok9'
assert_eq       "one DRIFT line for the row"      "$(lines_naming "$out" '^DRIFT     0001 ')" 1

echo "0140 AC6 — a held row that also disagrees on status: still reports once"
scaffold
add_row 0001 'Ready by the column, in-progress by the item' develop ready 0000
add_item_held 0001 in-progress '[]' '"tok9"' some/file.md
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc "exits 1"                          "$rc" 1 "$out"
assert_eq "one DRIFT line for the row"       "$(lines_naming "$out" '^DRIFT     0001 ')" 1

# The exit moved from 3 to 4 under 0142 and the claim did not: a `ready` row over a held item is
# drift class 6, and a driver stops on it rather than reading the queue as finished. Which is the
# sharper reading of this very fixture — the row reads takeable while somebody is building it.
echo "0140 AC7 / 0142 — --drive neither dispatches nor counts a held row, and stops on it"
scaffold
add_row 0001 'Held, and the top develop row' develop ready 0000
add_item_held 0001 ready '[]' '"tok9"' some/file.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 4 — a person decides" "$rc" 4 "$out"
assert_not_contains "dispatches nothing"         "$out" 'DISPATCH  develop'
assert_contains     "counts no takeable gate"    "$out" 'DEPTH     0 develop gate(s)'
assert_contains     "and names the row as drift" "$out" 'DRIFT     0001'

echo "0140 AC8 — a held row appears in CLAIMED FILES whatever its Status column says"
scaffold
add_row 0001 'Held under a ready column' develop ready 0000
add_item_held 0001 ready '[]' '"tok9"' some/file.md
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_contains "lists the row with its token" "$(claimed_line "$out" 0001)" '[tok9]'

echo "0140 AC9 — a tokenless in-progress row is not read as a claim"
scaffold
add_row 0001 'A clear candidate' develop ready 0000
add_row 0002 'in-progress with nobody holding it' develop in-progress 0000
add_item_scope 0001 develop ready       shared/file.md '' ''
add_item_scope 0002 develop in-progress other/file.md "$(printf '\n  - shared/file.md')" ''
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_rc           "exits 0"                          "$rc" 0 "$out"
assert_contains     "the candidate is offered"         "$out" 'TAKE      0001'
assert_not_contains "no collision against a non-claim" "$out" 'COLLIDES  0001'
assert_eq           "and no CLAIMED FILES line for it" "$(claimed_line "$out" 0002)" ''

# `grep -q` reduced to a word rather than asserted on a count: a count assertion reads as exact and
# is satisfied by any number sharing a digit under `assert_contains`, and `assert_eq` against 1 goes
# false the day a second legitimate mention lands. Membership, not cardinality
# (`testing-conventions.md`).
cited() { grep -q "$2" "$1" && echo cited || echo missing; }

echo "0140 AC10 — the held definition lives in CONCURRENCY.md, and next cites it"
conc="$ROOT/references/CONCURRENCY.md"
assert_eq "CONCURRENCY.md owns the definition" \
  "$(cited "$conc" 'the one place \*held\* is defined')" cited
assert_eq "and says no reader offers a held row" \
  "$(cited "$conc" 'No reader offers a held row')" cited
for copy in "$ROOT/skills/queue/templates/next" "$ROOT/.tickets/next"; do
  assert_eq "$copy restates no definition"      "$(grep -c 'non-empty' "$copy" || true)" 0
  assert_eq "$copy cites the section instead" \
    "$(cited "$copy" 'A stage writes only the ticket it holds')" cited
done

# --- 0130 — --drive --propose, the gate made legible before a person approves it ----------------
#
# WHY THESE ARE NOT PROSE CASES. Every other requirement of 0130 is an instruction to a supervisor
# and can only be greped for (tests/sprint.test.sh carries those). AC2 is the exception: it
# says the proposal NAMES the file a gate is held together by and the COUNT of rows joining through
# it, and that is an arithmetic answer about a real backlog. So it is asserted here, against the
# real script.
#
# AGAINST A FIXTURE, NEVER THE LIVE QUEUE, and the ticket says why in as many words: a guard reading
# the real QUEUE.md changes meaning every time a ticket closes. The live gate that motivated 0130
# was thirteen rows on 2026-09-09 and is forty-one today, so a case pinned to either number would
# have been wrong within a day of being written.
#
# The fixture is the SHAPE of that defect rather than a copy of it (testing-conventions.md, the
# fixture rule): one hub file that most of the gate joins through, one pair joining through a
# different file, and one row joining by `parent:` and naming no shared file at all — because the
# gate has two join mechanisms and a proposal that explains only the file one mislabels the other.

# $1 id, $2 the Problem body line. The fixture helpers above end every item at a bare `## Problem`
# heading, and the WORK line is drawn from the first non-empty line UNDER it.
add_problem() {
  printf '\n%s\n' "$2" >> "$FIX/.tickets/items/$1-fixture.md"
}

# A gate of five: 0101 leads, 0102 and 0103 join through hub/shared.md, 0104 joins 0103 through
# edge/other.md (so it is in the gate without naming the hub), and 0105 joins by parent alone.
# 0109 is outside the gate entirely and must not be counted in any denominator.
propose_fixture() {
  scaffold
  add_row 0101 'Lead of the gate'      develop ready 0091
  add_row 0102 'Joins through the hub' develop ready ''
  add_row 0103 'Also the hub, plus an edge' develop ready ''
  add_row 0104 'Joins the edge only'   develop ready ''
  add_row 0105 'Joins by parent only'  develop ready 0091
  add_row 0109 'Nothing to do with any of it' develop ready ''
  add_ticket_expects 0101 develop ready '[]' 0091 '
  - hub/shared.md'
  add_ticket_expects 0102 develop ready '[]' ''     '
  - hub/shared.md'
  add_ticket_expects 0103 develop ready '[]' ''     '
  - hub/shared.md
  - edge/other.md'
  add_ticket_expects 0104 develop ready '[]' ''     '
  - edge/other.md'
  add_ticket_expects 0105 develop ready '[]' 0091   '
  - unrelated/own.md'
  add_ticket_expects 0109 develop ready '[]' ''     '
  - far/away.md'
  # Written across two source lines, because these sections are wrapped prose and `grep` is
  # line-based: a WORK line taken from the first SOURCE LINE cuts mid-sentence, which is what the
  # live backlog produced ("...is invisible to the only reader that is").
  add_problem 0101 '**The lead ticket problem statement**, whose first
paragraph is what WORK carries.'
  add_problem 0102 'A second ticket, with a plain first line.'
}

echo "0130 AC2 — the proposal names the file a gate is held together by, and how many rows join through it"
propose_fixture
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0 — still a dispatch decision"   "$rc" 0
assert_contains "still prints the decision line"        "$out" 'DISPATCH  develop 0101 0102 0103 0104 0105'
# The count is the CLAIM, so it is asserted as one string with the path. `3 of 5` alone would be
# satisfied by any line carrying those digits, and the path alone says nothing about how much of the
# gate it explains — which is the whole difference between a theme and a grouping artefact.
assert_contains "names the hub file and its share of the gate" "$out" 'JOIN      hub/shared.md | 3 of 5 rows'
assert_contains "names the lesser shared file too"             "$out" 'JOIN      edge/other.md | 2 of 5 rows'
assert_contains "names the parent join as a join"              "$out" 'JOIN      parent 0091 | 2 of 5 rows'
# The denominator is the GATE, not the queue. 0109 is takeable and develop and shares nothing, so a
# proposal counting it has counted the backlog instead of the gate.
assert_not_contains "does not count the row outside the gate" "$out" '0109'
# A file only the lead names explains no grouping, and listing it invites reading a one-row
# coincidence as a theme.
assert_not_contains "says nothing about a file only one row names" "$out" 'unrelated/own.md'

echo "0130 AC3 — the proposal carries the count, the ids, and a line of work per ticket"
propose_fixture
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_contains "states how many tickets the gate holds"  "$out" 'PROPOSE   develop | 5 ticket(s)'
assert_contains "names each ticket by id and title"       "$out" 'TICKET    0101 | size s | Lead of the gate'
assert_contains "and the last of them, not only the lead" "$out" 'TICKET    0105 | size s | Joins by parent only'
# FR4 — drawn from the ticket rather than invented. Asserted on the lead's own Problem line, with
# its markdown emphasis stripped, so the assertion cannot be satisfied by the title.
assert_contains "carries a line of work drawn from the item" "$out" 'WORK      The lead ticket problem statement, whose first paragraph is what WORK carries.'

echo "0130 AC2 — the JOIN lines are capped, and the tail is counted rather than dropped"
# The live backlog on 2026-09-10 produced 34 JOIN lines over a 41-row gate, of which the top one
# was the entire story and the other 33 were pairs. A block that long is the unreadable thing FR5
# exists to remove, arriving one level down: a person who has to read 34 lines to find the hub is
# back where the bare count left them. So the block is capped at the files that actually explain
# the gate — and the remainder is COUNTED, never silently dropped, because a proposal that quietly
# stops listing is a proposal whose numbers cannot be reconciled against the gate.
#
# The cap is raised to 8 because this case needs an 8-row gate to have 8 shared files to cap; at
# the default gate_max_rows of 5 (0178) the gate itself would stop at 5 rows first.
scaffold
set_gate_max_rows 8
i=1
while [ "$i" -le 8 ]; do
  add_row "010$i" "Row $i" develop ready ''
  # Each row names the hub plus a file it shares with exactly one neighbour. That is seven shared
  # pairs (pair/1 … pair/7; pair/0 and pair/8 are named once each and so explain nothing) plus the
  # hub — eight shared files, of which a cap of five must leave three unlisted.
  add_ticket_expects "010$i" develop ready '[]' '' "
  - hub/shared.md
  - pair/$i.md
  - pair/$((i - 1)).md"
  i=$((i + 1))
done
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0"                          "$rc" 0
assert_contains "the hub leads the block"          "$out" 'JOIN      hub/shared.md | 8 of 8 rows'
assert_contains "counts the shared files it did not list" "$out" 'JOIN      3 further file(s) shared by 2 or more rows, not listed'
# pair/0 and pair/8 are each named by exactly one row, so neither is listed NOR counted in the tail:
# the cap hides shared files, and a file nothing shares was never part of the block.
assert_not_contains "counts no file that only one row names" "$out" 'pair/0.md'
# Ranked by how much of the gate each explains, so the cap keeps the hub and drops a pair — the
# reverse of that ordering keeps five pairs and drops the one line worth reading.
assert_not_contains "drops a pair rather than the hub" "$out" 'pair/7.md'

echo "0130 AC2 — a single-ticket gate is proposed with no JOIN line to explain"
scaffold
add_row 0101 'The only takeable row' develop ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0"                               "$rc" 0
assert_contains "states the count"                      "$out" 'PROPOSE   develop | 1 ticket(s)'
# The negative half of AC2. A proposal that manufactures a grouping reason for a gate of one is
# reporting a theme where there is not even a grouping, and it is the shape that would make every
# JOIN line above unfalsifiable — print one always and the count is the only thing being read.
assert_not_contains "invents no grouping reason for a gate of one" "$out" 'JOIN'

echo "0130 — the proposal is opt-in, so a cycle after the confirmed one pays nothing for it"
propose_fixture
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0"                            "$rc" 0
assert_contains "still dispatches the same gate"     "$out" 'DISPATCH  develop 0101 0102 0103 0104 0105'
assert_not_contains "prints no proposal unasked"     "$out" 'PROPOSE'
assert_not_contains "and no per-ticket lines"        "$out" 'TICKET'

echo "0130 — --propose describes a verify dispatch too, so the first cycle of any run can be confirmed"
scaffold
add_row 0101 'A built ticket awaiting QA' verify ready ''
add_ticket 0101 verify ready '[]' '' a/one.md
add_problem 0101 'What this ticket was built to do.'
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0"                          "$rc" 0
assert_contains "states the stage and the count"   "$out" 'PROPOSE   verify | 1 ticket(s)'
assert_contains "names the ticket"                 "$out" 'TICKET    0101 | size s | A built ticket awaiting QA'

echo "0130 — a retro dispatch is proposed too, holding no ticket of its own"
# The findings gate dispatches `retro`, which holds no row. It is still a STAGE SESSION, so it is
# still something a person is being asked to approve — a stage that silently skipped the proposal
# would be the one hole in "no stage runs unconfirmed", and it is the hole nobody would look for.
scaffold
set_threshold 2
add_row 0101 'Work the gate will not reach' develop ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
add_findings "$(printf -- '- 2026-01-02 — one entry.\n- 2026-01-03 — and a second, which reaches the threshold.')"
seal
out="$(run_next --drive --scope 9999 --propose)" && rc=0 || rc=$?
assert_rc       "exits 5 — the findings gate"        "$rc" 5
assert_contains "dispatches retro"                   "$out" 'DISPATCH  retro'
assert_contains "proposes the retro as a stage with no ticket" "$out" 'PROPOSE   retro | no ticket of its own'
# The develop gate it displaced is NOT described. A proposal naming tickets beside a retro dispatch
# is a scope a person would approve believing those tickets are about to be built.
assert_not_contains "describes no ticket the retro will not touch" "$out" 'TICKET    0101'

# 0159: the non-dispatching decision here is a `next: queue` row. A design row was the old example
# and is now a dispatch, which would have measured the opposite of this case's subject.
echo "0130 — --propose adds nothing to a decision that dispatches no stage"
scaffold
add_row 0105 'An unspecified ticket' queue ready ''
add_ticket 0105 queue ready '[]' '' a/one.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 4 — escalate, unchanged"    "$rc" 4 "$out"
assert_contains "escalates on the unspecified row" "$out" 'ESCALATE  0105'
# There is nothing to confirm: no stage would run. A proposal printed here is a scope a person
# could approve that dispatches nothing, which is the one reading of a confirmation that misleads.
assert_not_contains "proposes nothing"             "$out" 'PROPOSE'

echo "0130 — --propose is rejected where it cannot mean anything"
scaffold
add_row 0101 'Anything' develop ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
seal
# Asserted on the MESSAGE, not on the status: a silent refusal exits non-zero too
# (testing-conventions.md).
out="$(run_next --propose)" && rc=0 || rc=$?
assert_rc       "exits 2 — a usage error"          "$rc" 2
assert_contains "names the flag it could not place" "$out" '--propose'
out="$(run_next --drive --propose extra)" && rc=0 || rc=$?
assert_rc       "exits 2 — --propose takes no value" "$rc" 2

echo "0130 — --help lists --propose as a mode of --drive"
scaffold
seal
out="$(run_next --help)" && rc=0 || rc=$?
# Anchored to the usage line rather than the bare flag, the way 0038's own --help case is: the
# explanatory paragraphs below it also name the flag.
assert_contains "the usage line carries it" "$out" '--drive [--propose]'

# --- 0131 — a started ticket is verified before a new develop gate is opened ------------------
# The rule is a STAGE PREFERENCE at the gate, not a re-ranking: rank still decides among verify
# rows and among gates. Each case here pins one half of that, because a rule written as "verify
# always wins" passes the positive case and breaks every run whose backlog carries a stale verify
# row somebody else left behind.

echo "0131 AC1 — a started verify row is dispatched ahead of a new develop gate below it in rank"
scaffold
add_row 0103 'A new develop row' develop ready ''
add_row 0102 'A built ticket'    verify  ready ''
add_ticket 0103 develop ready '[]' '' b/two.md
add_ticket 0102 verify  ready '[]' '' a/one.md
seal
out="$(run_next --drive --started 0102)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"                  "$rc" 0 "$out"
assert_contains     "dispatches the started verify row"   "$out" 'DISPATCH  verify 0102'
assert_not_contains "and not the develop gate above it"   "$out" 'DISPATCH  develop'

echo "0131 AC2 — with no --started, rank decides and the develop gate goes first"
scaffold
add_row 0103 'A new develop row' develop ready ''
add_row 0102 'A built ticket'    verify  ready ''
add_ticket 0103 develop ready '[]' '' b/two.md
add_ticket 0102 verify  ready '[]' '' a/one.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"                    "$rc" 0 "$out"
assert_contains     "dispatches the develop gate"           "$out" 'DISPATCH  develop 0103'
assert_not_contains "the stale verify row does not jump it" "$out" 'DISPATCH  verify'

echo "0131 AC3 — rank still decides among the started verify rows"
scaffold
add_row 0103 'A new develop row'   develop ready ''
add_row 0102 'The first built one' verify  ready ''
add_row 0104 'The second built one' verify ready ''
add_ticket 0103 develop ready '[]' '' b/two.md
add_ticket 0102 verify  ready '[]' '' a/one.md
add_ticket 0104 verify  ready '[]' '' c/three.md
seal
# Given in the order they would NOT be chosen in, so a reader of the ids rather than of the rank
# dispatches 0104.
out="$(run_next --drive --started 0104 --started 0102)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"                "$rc" 0 "$out"
assert_contains "dispatches the higher-ranked one"  "$out" 'DISPATCH  verify 0102'

echo "0131 AC5 — a started ticket that has left QUEUE.md does not stop the run"
scaffold
add_row 0103 'A new develop row' develop ready ''
add_ticket 0103 develop ready '[]' '' b/two.md
add_ticket 0102 verify done '[]' '' a/one.md
seal
out="$(run_next --drive --started 0102)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"        "$rc" 0 "$out"
assert_contains "dispatches the gate"       "$out" 'DISPATCH  develop 0103'

echo "0131 AC6 — a started id nothing recognises is reported, and the run continues"
scaffold
add_row 0103 'A new develop row' develop ready ''
add_ticket 0103 develop ready '[]' '' b/two.md
seal
out="$(run_next --drive --started 0102)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"          "$rc" 0 "$out"
assert_contains "names the id it could not place" "$out" '0102'
assert_contains "as a NOTE rather than a stop"    "$out" 'NOTE'
assert_contains "and still dispatches the gate"   "$out" 'DISPATCH  develop 0103'

echo "0131 AC7 — a --started value that is not a four-digit id is a usage error"
scaffold
add_row 0103 'A new develop row' develop ready ''
add_ticket 0103 develop ready '[]' '' b/two.md
seal
out="$(run_next --drive --started 12)" && rc=0 || rc=$?
assert_rc       "exits 2 — usage"                 "$rc" 2 "$out"
assert_contains "and says which value it refused" "$out" '12'
out="$(run_next --drive --started)" && rc=0 || rc=$?
assert_rc       "a --started with no value is a usage error too" "$rc" 2 "$out"

# 0159: the escalating row above the gate is now a `next: queue` row. A design row no longer
# escalates, and this case is about the finish-before-start preference NOT preempting something a
# person must answer — which a queue row states exactly as well.
echo "0131 AC8 — the preference applies at the gate, so an escalation above it still stops the run"
scaffold
add_row 0105 'An unspecified row' queue   ready ''
add_row 0103 'A new develop row'  develop ready ''
add_row 0102 'A built ticket'     verify  ready ''
add_ticket 0105 queue   ready '[]' '' d/four.md
add_ticket 0103 develop ready '[]' '' b/two.md
add_ticket 0102 verify  ready '[]' '' a/one.md
seal
out="$(run_next --drive --started 0102)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"                  "$rc" 4 "$out"
assert_contains     "escalates on the unspecified row"    "$out" 'ESCALATE  0105'
assert_not_contains "the started verify row does not jump it" "$out" 'DISPATCH'

echo "0131 AC9 — --completed stays singular"
scaffold
add_row 0101 'A verify row' verify ready ''
add_ticket 0101 verify ready '[]' '' a/one.md
seal
out="$(run_next --drive --completed develop:0101 --completed verify:0101)" && rc=0 || rc=$?
assert_rc "a second --completed is still a usage error" "$rc" 2 "$out"

echo "0131 — --help lists --started as a mode of --drive"
scaffold
seal
out="$(run_next --help)" && rc=0 || rc=$?
assert_contains "the usage line carries it"      "$out" '--started <id>'
assert_contains "and says it is cumulative"      "$out" 'cumulative'

# ==============================================================================================
# 0142 — the driver sees the drift classes that stop a human reader
#
# The defect: `--drift` exits non-zero on every class precisely so that a row disagreeing with its
# own item stops the work, and `--drive` — the one reader that is never a person — ran no drift
# check at all. Driven on the 0084 shape, `--drift` exited 1 while `--drive` printed
# `COMPLETE nothing takeable` and exited 3 over the same queue, so a drifted backlog read as a
# FINISHED one to a driver.
#
# The code is 4, the escalate code, reused rather than minted: the outcome is *a person decides*,
# which `sprint` already routes. 3 is forbidden by FR2 — 3 is what the bug is.

echo "0142 AC1 — --drive reports drift, names the row, and exits non-zero and not 3"
scaffold
add_row 0101 'Ready by the column, blocked by the graph' develop ready ''
add_row 0102 'A perfectly takeable row'                  develop ready ''
add_ticket 0101 develop ready '["0102"]' '' a/one.md
add_ticket 0102 develop ready '[]'       '' b/two.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc_nonzero   "exits non-zero"                  "$rc" "$out"
assert_rc           "exits 4 — a person decides"      "$rc" 4 "$out"
assert_contains     "reports the drift"               "$out" 'DRIFT     0101'
dline="$(printf '%s\n' "$out" | grep '^DRIFT     0101 ' || true)"
assert_contains     "and the drift line names the open blocker" "$dline" '0102'
# The dispatch is what a driver would have acted on. A drift report printed beside
# `DISPATCH develop 0102` leaves the run going, which is the same silent failure by a slower route.
assert_not_contains "and dispatches nothing"          "$out" 'DISPATCH'

echo "0142 AC2 — a drift-free backlog with a takeable row dispatches and exits 0 as today"
scaffold
add_row 0101 'A takeable row' develop ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"     "$rc" 0 "$out"
assert_contains "dispatches the gate"    "$out" 'DISPATCH  develop 0101'
# Running the check unconditionally fatal is the mutation this pins: it would red every clean run.
assert_not_contains "and reports no drift" "$out" 'DRIFT'

echo "0142 AC3 — with drift and nothing takeable, the drift exit wins over COMPLETE"
scaffold
add_row 0101 'Ready by the column, blocked by the graph' develop ready ''
add_row 0102 'Held by another session'                   develop in-progress ''
add_ticket    0101 develop ready '["0102"]' '' a/one.md
add_item_held 0102 in-progress '[]' '"tok9"' b/two.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 4, not 3"                    "$rc" 4 "$out"
assert_contains     "reports the drift"                 "$out" 'DRIFT     0101'
# The current shape's failure is ordering the check after the takeability walk, which reaches
# COMPLETE first and exits 3 with the drift never printed.
assert_not_contains "never says the run is complete"    "$out" 'COMPLETE'

echo "0142 FR3 — --drive and --drift name the same rows and classes, because they share the check"
scaffold
add_row 0101 'Ready by the column, blocked by the graph' develop ready ''
add_row 0102 'A row whose Next disagrees with its item'  verify  ready ''
add_row 0103 'A row whose item vanished'                 develop ready ''
add_ticket 0101 develop ready '["0102"]' '' a/one.md
add_ticket 0102 develop ready '[]'       '' b/two.md
seal
drift_out="$(run_next --drift)" || true
drive_out="$(run_next --drive)" || true
assert_eq "the DRIFT lines are identical, line for line"   "$(printf '%s\n' "$drive_out" | grep '^DRIFT ' || true)"   "$(printf '%s\n' "$drift_out" | grep '^DRIFT ' || true)"
# Not vacuous: the fixture really does carry three classes, so an empty-against-empty comparison
# cannot be what passed above.
assert_eq "three rows drifted"  "$(printf '%s\n' "$drift_out" | grep -c '^DRIFT ' || true)" 3

echo "0142 compatibility — a clean queue still spends 3, 4 and 5 exactly as today"
scaffold
add_row 0101 'Held by another session' develop in-progress ''
add_item_held 0101 in-progress '[]' '"tok9"' a/one.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "nothing takeable still exits 3" "$rc" 3 "$out"
assert_contains "and still says so"              "$out" 'COMPLETE'
scaffold
# 0159: exit 4's example is a `next: queue` row. A ready design row is dispatched now, so it is no
# longer an instance of this code — the CODE is what this case pins, and it is unchanged.
add_row 0101 'An unspecified ticket' queue ready ''
add_ticket 0101 queue ready '[]' '' a/one.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "a queue row still escalates with 4" "$rc" 4 "$out"
scaffold
set_threshold 2
add_row 0101 'A takeable row' develop ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
add_findings "$(printf -- '- 2026-01-02 - one entry.\n- 2026-01-03 - two entries.')"
seal
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc "the findings gate still exits 5" "$rc" 5 "$out"

echo "0142 AC4 — sprint's routing paragraph names every code --drive can emit"
orch="$ROOT/skills/sprint/SKILL.md"
route="$(awk '/Route on the exit code/, /^$/' "$orch")"
assert_contains "names 0 — dispatch"        "$route" '`0`'
assert_contains "names 3 — run complete"    "$route" '`3`'
assert_contains "names 4 — escalate"        "$route" '`4`'
assert_contains "names 5 — the findings gate" "$route" '`5`'
assert_contains "names 1 and 2 as the stops"  "$route" '`1` and `2`'
# The clause this row adds, and the wording is what pins it. A guard on the codes alone stays green
# over the OLD paragraph, which named every one of them while saying --drive checks no drift; and a
# bare `drift` is satisfied by that same sentence. So the assertion is the code the drift outcome
# spends, which the old text could not have carried.
assert_contains     "ties drift to the escalate code"       "$route" 'exits `4` on drift'
assert_not_contains "no longer says it cannot report drift" "$route" 'cannot report it'
assert_not_contains "and no longer says it does not check"  "$route" 'does not check for drift'

# --- 0133 — the findings gate's second limit: an unswept buffer aged past N completed sprints ----
#
# WHY A SECOND LIMIT AT ALL. The count alone strands a low-yield project: a repo parking two
# findings a sprint never reaches a threshold of eight, so its buffer is never swept and the
# lessons in it are never landed. The age half fires on TIME SERVED rather than on volume.
#
# WHY THE UNIT IS COMPLETED SPRINTS AND NOT CALENDAR DAYS (0133 FR3). The gate is only ever
# evaluated when a sprint ends, so a calendar window and a sprint count fire identically on the
# next sprint whenever it comes — and a dormant project's calendar clock runs while nothing is
# there to read it. What a sprint count measures is opportunities missed, which is the thing.
#
# WHERE THE COUNT COMES FROM. `.tickets/runs/<run-id>.jsonl`, one file per run, each
# carrying a `sprint_ended` event when its run finished. That directory is the ONLY durable record
# a supervisor may write: `sprint` Step 7 forbids it the backlog lock, so config.yml — where a
# counter would otherwise live beside `next_id` — is closed to it.

# $1 threshold, $2 max sprints. Both verbatim, so a case can supply a non-number.
set_findings_limits() {
  printf 'project: Fixture\nfindings_threshold: %s\nfindings_max_sprints: %s\n' "$1" "$2" \
    > "$FIX/.tickets/config.yml"
}

# A run that ENDED: $1 the run id, $2 the UTC date of its `sprint_ended` event.
add_ended_run() {
  mkdir -p "$FIX/.tickets/runs"
  printf '{"event":"sprint_ended","at":"%sT12:00:00Z","run":"%s"}\n' "$2" "$1" \
    > "$FIX/.tickets/runs/$1.jsonl"
}

# A run that started and never ended — provenance, and not a completed sprint.
add_open_run() {
  mkdir -p "$FIX/.tickets/runs"
  printf '{"event":"scope_confirmed","at":"%sT12:00:00Z","run":"%s"}\n' "$2" "$1" \
    > "$FIX/.tickets/runs/$1.jsonl"
}

# A backlog with one takeable develop row, so `--drive` has something to dispatch when the gate
# does NOT fire. Without it every case below exits 3 and the two outcomes are indistinguishable.
one_takeable_row() {
  add_row 0001 'Fixture' develop ready ''
  add_item 0001 ready '[]'
}

echo "0133 AC1 — a buffer under both limits runs no tail"
scaffold
set_findings_limits 8 2
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 0"                          "$rc" 0
assert_contains "reports the age against the limit" "$out" 'findings_max_sprints'
assert_contains "and says it is under it"           "$out" 'under the limit'
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "dispatches the ticket rather than the tail" "$rc" 0 "$out"
assert_not_contains "no retro is dispatched"                     "$out" 'DISPATCH  retro'

echo "0133 AC3 — an entry that has survived the configured number of sprints crosses the gate"
scaffold
set_findings_limits 8 2
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
add_ended_run r1 2026-01-03
add_ended_run r2 2026-01-04
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 0"                     "$rc" 0
assert_contains "counts the two sprints"      "$out" '2 completed sprint'
assert_contains "and says it is at the limit" "$out" 'at or over the limit'
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc       "spends the findings-gate code on age alone" "$rc" 5 "$out"
assert_contains "names the sprints served"                   "$out" 'completed sprint'

echo "0133 AC2/FR5 — the tail the gate dispatches is retro AND THEN queue"
# The count half and the age half both end in a tail, so both lines carry it. A gate naming only
# the retro leaves the buffer's work half unswept, which is 0060's asymmetry arriving as a dispatch.
scaffold
set_findings_limits 2 2
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — one.\n- 2026-01-03 — two.')"
seal
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc       "the count half still fires"       "$rc" 5 "$out"
assert_contains "and names both tail stages"       "$out" 'retro, then queue'

echo "0133 FR1 — an empty buffer runs no tail however many sprints have ended"
scaffold
set_findings_limits 8 2
one_takeable_row
add_findings ''
add_ended_run r1 2026-01-03
add_ended_run r2 2026-01-04
add_ended_run r3 2026-01-05
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "a sprint that parks nothing ends without a tail" "$rc" 0 "$out"

echo "0133 — a run that never ended is not a completed sprint"
# The falsifiable half of \"completed\": count the FILES and this case is green while a supervisor
# killed mid-run counts as an opportunity the buffer was offered and missed.
scaffold
set_findings_limits 8 2
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
add_ended_run r1 2026-01-03
add_open_run  r2 2026-01-04
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_contains "counts one, not two" "$out" '1 completed sprint'
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "and the gate stays shut" "$rc" 0 "$out"

echo "0133 — a sprint ending the day the entry was parked is not counted"
# An ACKNOWLEDGED OVER-STRICTNESS (testing-conventions.md). An entry carries a date and a run an
# instant, so on the shared day there is no fact saying which came first. Not counting it delays
# the gate by at most one sprint; counting it fires the tail on a finding parked minutes earlier.
scaffold
set_findings_limits 8 1
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
add_ended_run r1 2026-01-02
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_contains "counts nothing on the shared day" "$out" '0 completed sprint'

echo "0133 — the oldest entry decides, not the newest"
# A buffer that keeps receiving entries would otherwise reset its own clock every sprint, which is
# exactly the low-yield project the age half exists for.
scaffold
set_findings_limits 8 2
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — old.\n- 2026-01-09 — new.')"
add_ended_run r1 2026-01-03
add_ended_run r2 2026-01-04
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_contains "measures from 2026-01-02" "$out" '2026-01-02'
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc "and the gate is crossed" "$rc" 5 "$out"

echo "0133 — a non-numeric findings_max_sprints fails loudly rather than defaulting"
# The same rule read_threshold already holds to: a driver silently gating on a default where the
# project wrote something else is wrong with nothing to notice it by.
scaffold
set_findings_limits 8 'a couple'
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 1"                     "$rc" 1
assert_contains "names the key and the value" "$out" 'findings_max_sprints'


# ==============================================================================================
# 0132 — a verify batch is the develop gate that produced it, and nothing wider
#
# The condition is NOT develop's (0059): a verify batch spends the gate's INDEPENDENCE, which no
# startup saving amortises, so the only thing licensing several tickets in one verify session is
# that a develop gate already fixed the membership. Rows merely sitting at `next: verify` are not
# thereby a batch — that is the halo-and-misattribution risk 0132's Problem records, and AC2's red.
#
# The run's own `--started` set is what carries "this run developed these": it is an INPUT, never
# derived, for 0131 FR5's reason — a stale verify row somebody else left behind must not join a
# batch because it happens to name one of the same files. Within that set the membership is
# recovered by `gate_from`, the same grouping that formed the gate at dispatch, so the two ends of
# the cycle agree by construction rather than by a second rule that can drift from the first.
#
# Every DISPATCH assertion here is an EXACT LINE. `assert_contains "DISPATCH  verify 0102"` is
# satisfied by `DISPATCH  verify 0102 0103 0104`, so it cannot tell a batch from a single row —
# which is the only distinction this whole ticket makes.

dispatch_line() { printf '%s\n' "$1" | grep '^DISPATCH' | head -1; }

echo "0132 AC1 — three tickets developed in one gate are dispatched as one verify session"
scaffold
add_row 0102 'First built'  verify ready 0100
add_row 0103 'Second built' verify ready 0100
add_row 0104 'Third built'  verify ready 0100
add_ticket 0102 verify ready '[]' 0100 a/one.md
add_ticket 0103 verify ready '[]' 0100 b/two.md
add_ticket 0104 verify ready '[]' 0100 c/three.md
seal
out="$(run_next --drive --started 0102 --started 0103 --started 0104)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                      "$rc" 0 "$out"
assert_eq "names all three in one verify session"   "$(dispatch_line "$out")" 'DISPATCH  verify 0102 0103 0104'

echo "0132 AC1 — the same batch is chosen on the --completed hand-off out of develop"
# The path a driven run actually takes: develop reports, and the very next call routes the gate it
# just built. Batching only in the rank walk would leave this branch dispatching one id forever.
scaffold
add_row 0102 'First built'  verify ready 0100
add_row 0103 'Second built' verify ready 0100
add_ticket 0102 verify ready '[]' 0100 a/one.md
add_ticket 0103 verify ready '[]' 0100 b/two.md
seal
out="$(run_next --drive --completed develop:0102 --started 0103)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                    "$rc" 0 "$out"
assert_eq "batches the gate it just developed"    "$(dispatch_line "$out")" 'DISPATCH  verify 0102 0103'

echo "0132 AC2 — rows that merely sit at next: verify are NOT a batch"
# The whole of AC2. Same three rows, same shared parent, no --started: nothing says this run
# developed them, so they are three independent verdicts and get three sessions.
scaffold
add_row 0102 'First built'  verify ready 0100
add_row 0103 'Second built' verify ready 0100
add_row 0104 'Third built'  verify ready 0100
add_ticket 0102 verify ready '[]' 0100 a/one.md
add_ticket 0103 verify ready '[]' 0100 b/two.md
add_ticket 0104 verify ready '[]' 0100 c/three.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                       "$rc" 0 "$out"
assert_eq "dispatches the topmost row alone"         "$(dispatch_line "$out")" 'DISPATCH  verify 0102'

echo "0132 AC2 — a stale verify row does not join the batch by sharing the gate's files"
# The 0131 FR5 hazard arriving through the new code path. 0104 names the same file as 0103 and
# shares the parent, so `gate_from` over the WHOLE stage would swallow it; it was not started, so
# it is not this run's to verify and must be left where it is.
scaffold
add_row 0102 'First built'   verify ready 0100
add_row 0103 'Second built'  verify ready 0100
add_row 0104 'Somebody else' verify ready 0100
add_ticket 0102 verify ready '[]' 0100 a/one.md
add_ticket 0103 verify ready '[]' 0100 b/two.md
add_ticket 0104 verify ready '[]' 0100 b/two.md
seal
out="$(run_next --drive --started 0102 --started 0103)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                      "$rc" 0 "$out"
assert_eq "batches the started pair and no more"    "$(dispatch_line "$out")" 'DISPATCH  verify 0102 0103'

echo "0132 AC2 — started rows that share neither a parent nor a file are separate gates"
# Two rows this run really did develop, in two different gates. `--started` alone would batch
# them; recovering the membership with `gate_from` is what keeps them apart.
scaffold
add_row 0102 'From gate one' verify ready ''
add_row 0103 'From gate two' verify ready ''
add_ticket 0102 verify ready '[]' '' a/one.md
add_ticket 0103 verify ready '[]' '' c/three.md
seal
out="$(run_next --drive --started 0102 --started 0103)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                       "$rc" 0 "$out"
assert_eq "dispatches the higher-ranked one alone"   "$(dispatch_line "$out")" 'DISPATCH  verify 0102'

echo "0132 FR6 — --propose states the verify batch it selected"
# FR6 is "selects the batch AND states it". A batch a person cannot see is a batch they cannot
# refuse, and the gate block is where 0130 put that.
scaffold
add_row 0102 'First built'  verify ready 0100
add_row 0103 'Second built' verify ready 0100
add_ticket 0102 verify ready '[]' 0100 a/one.md
add_ticket 0103 verify ready '[]' 0100 b/two.md
seal
out="$(run_next --drive --propose --started 0102 --started 0103)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"             "$rc" 0 "$out"
assert_contains "names the stage and the count"  "$out" 'PROPOSE   verify | 2 ticket(s)'
assert_contains "and lists the second ticket"    "$out" 'TICKET    0103'

echo "0132 — the finish-before-start preference dispatches the whole batch, not its lead"
# 0131 put a started verify row ahead of a new develop gate. It picked ONE. Left alone, the
# preference would hand back a single id and the rest of the gate would be re-dispatched one at a
# time on later calls — the session floors this ticket exists to stop being paid anyway.
scaffold
add_row 0105 'A new develop row' develop ready ''
add_row 0102 'First built'       verify  ready 0100
add_row 0103 'Second built'      verify  ready 0100
add_ticket 0105 develop ready '[]' '' z/nine.md
add_ticket 0102 verify  ready '[]' 0100 a/one.md
add_ticket 0103 verify  ready '[]' 0100 b/two.md
seal
out="$(run_next --drive --started 0102 --started 0103)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "the preference carries the whole batch"    "$(dispatch_line "$out")" 'DISPATCH  verify 0102 0103'

# --- 0154 AC2 — --propose with unheld design row also prints the develop gate beneath it -------
echo "0154 AC2 — --drive --propose with a design row above a develop gate names the gate ids"
scaffold
add_row 0001 'A design decision' design ready ''
add_row 0002 'A develop ticket' develop ready ''
add_ticket_expects 0001 design ready '[]' '' '
  - design/spec.md'
add_ticket_expects 0002 develop ready '[]' '' '
  - src/feature.ts'
seal
out="$(run_next --drive --propose)" && d154_rc=0 || d154_rc=$?
# SUPERSEDED BY 0159, then by 0188, and rewritten rather than deleted each time. 0154 made
# `--propose` name the develop gate BELOW a design row because the run was going to stop there; 0159
# made the design row itself the proposal. 0188 (the user's rule, 2026-09-24): a sprint is planned
# from the first develop-ready row, so the proposal names that gate again, and the design row is
# named as a DESIGN line. The decision line is unchanged: design still goes first.
assert_rc "exits 0 — the design row is dispatched" "$d154_rc" 0 "$out"
assert_contains "dispatches the design row" "$out" 'DISPATCH  design 0001'
# The NFR requires equality on the PROPOSE line, not containment.
propose_line="$(printf '%s' "$out" | grep '^PROPOSE' || true)"
assert_eq "PROPOSE line names the develop gate the sprint is planned from" \
  "$propose_line" 'PROPOSE   develop | 1 ticket(s)'
# The count alone is satisfied by the wrong ticket: re-verification 2026-09-13 found the ids asserted
# by nothing. The proposal's TICKET lines, whole, by equality.
ticket_lines="$(printf '%s\n' "$out" | grep '^TICKET' || true)"
assert_eq "the proposed ticket is 0002 and only 0002" \
  "$ticket_lines" 'TICKET    0002 | size s | A develop ticket'

# --- 0178 — a join reaches below rank adjacency; the gate is bounded by a row cap --------------
# `0158` bounded a new gate by rank contiguity: the gate ended at the first pool row that did not
# join. The user's correction (2026-09-21): rank PRIORITISES rows into a gate, it does not LIMIT
# which rows may join one. So rank still picks the lead (FR1), a joiner is admissible however many
# non-joining rows separate it from the lead (FR2), and what bounds the gate is `gate_max_rows`,
# admitted nearest-in-rank first (FR5, FR6). These cases amend 0158's in place; 0158 AC2, AC3 and
# AC6 carry through unchanged as 0178 AC5 and AC6.

echo "0178 AC1 — the topmost takeable row leads and nothing unrelated joins it"
scaffold
add_row 0101 'The lead'   develop ready ''
add_row 0102 'Unrelated'  develop ready ''
add_row 0103 'Unrelated'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket 0102 develop ready '[]' '' b/y.md
add_ticket 0103 develop ready '[]' '' c/z.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "the gate is the lead alone"                "$(dispatch_line "$out")" 'DISPATCH  develop 0101'

echo "0178 AC2 — a joining row below a non-joining one joins (0158 AC1 inverted)"
scaffold
add_row 0101 'The lead'          develop ready ''
add_row 0102 'Does not join'     develop ready ''
add_row 0103 'Joins from below'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket 0102 develop ready '[]' '' b/y.md
add_ticket 0103 develop ready '[]' '' a/x.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "the joiner below the gap is admitted"      "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0103'

echo "0178 AC5 — an adjacent joining row still batches (0158 AC2, unchanged)"
scaffold
add_row 0101 'The lead'   develop ready ''
add_row 0102 'Adjacent'   develop ready ''
add_row 0103 'Unrelated'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket 0102 develop ready '[]' '' a/x.md
add_ticket 0103 develop ready '[]' '' b/y.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "batches the adjacent pair"                 "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0102'

echo "0178 AC5 — a row the rank walk steps over does not end the gate (0158 AC3, unchanged)"
scaffold
add_row 0101 'The lead'     develop ready ''
add_row 0102 'Blocked'      develop blocked ''
add_row 0103 'Joins'        develop ready ''
add_row 0104 'The blocker'  develop ready ''
add_ticket 0101 develop ready '[]'       '' a/x.md
add_ticket 0102 develop blocked '["0104"]' '' b/y.md
add_ticket 0103 develop ready '[]'       '' a/x.md
add_ticket 0104 develop ready '[]'       '' d/w.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "steps over the blocked row and keeps going" "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0103'

echo "0178 AC3 — a row at another stage does not end the gate (0158 AC4 inverted)"
scaffold
add_row 0101 'The lead'          develop ready ''
add_row 0102 'Somebody else'     verify  ready ''
add_row 0103 'Joins from below'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket 0102 verify  ready '[]' '' c/z.md
add_ticket 0103 develop ready '[]' '' a/x.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "the verify row between does not stop it"   "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0103'

echo "0178 AC4 — the depth line counts the same gates the dispatch forms (0158 AC5 amended)"
# `depth_line` re-runs the same grouping, so a count left on the old rule contradicts the dispatch
# line printed directly above it: 0101+0103 are one gate, 0102 another.
scaffold
add_row 0101 'The lead'          develop ready ''
add_row 0102 'Does not join'     develop ready ''
add_row 0103 'Joins from below'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket 0102 develop ready '[]' '' b/y.md
add_ticket 0103 develop ready '[]' '' a/x.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_contains "counts two gates" "$out" 'DEPTH     2 develop gate(s)'

echo "0178 AC6 — verify_batch is unbounded in rank (0158 AC6, unchanged)"
# FR3. A gate really developed as 0101 0103 verifies as one batch even though 0102 ranks between
# them and was never part of it: `verify_batch` RECOVERS a membership already fixed, where the
# develop arm FORMS one.
scaffold
add_row 0101 'Built here'      verify  ready ''
add_row 0102 'Never started'   develop ready ''
add_row 0103 'Built here too'  verify  ready ''
add_ticket 0101 verify  ready '[]' '' a/x.md
add_ticket 0102 develop ready '[]' '' b/y.md
add_ticket 0103 verify  ready '[]' '' a/x.md
seal
out="$(run_next --drive --started 0101 --started 0103)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "verifies the developed gate as one batch"  "$(dispatch_line "$out")" 'DISPATCH  verify 0101 0103'

echo "0178 AC7 — with no gate_max_rows key the cap defaults to 5, and it counts the lead"
scaffold
for n in 1 2 3 4 5 6 7; do add_row "010$n" "Row $n" develop ready ''; done
for n in 1 2 3 4 5 6 7; do add_ticket "010$n" develop ready '[]' '' a/x.md; done
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "the first five in rank make the gate"      "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0102 0103 0104 0105'
assert_contains "the two left over are a second gate" "$out" 'DEPTH     2 develop gate(s)'

echo "0178 AC8 — past the cap, the joiner nearest the lead in rank is the one admitted"
scaffold
set_gate_max_rows 2
add_row 0101 'The lead'        develop ready ''
add_row 0102 'Does not join'   develop ready ''
add_row 0103 'Nearer joiner'   develop ready ''
add_row 0104 'Farther joiner'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket 0102 develop ready '[]' '' b/y.md
add_ticket 0103 develop ready '[]' '' a/x.md
add_ticket 0104 develop ready '[]' '' a/x.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "0103 gets in and 0104 waits"               "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0103'

echo "0178 AC9 — the pass stops at the cap, so a capped-out scope admits nothing further"
# 0103 joins only through b/y.md, which 0102 brought in. Were the pass to keep testing after the
# cap it would still widen the scope; stopping is what keeps a full gate from reaching further.
scaffold
set_gate_max_rows 2
add_row 0101 'The lead'          develop ready ''
add_row 0102 'Brings b/y.md'     develop ready ''
add_row 0103 'Joins through it'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket_expects 0102 develop ready '[]' '' "
  - a/x.md
  - b/y.md"
add_ticket 0103 develop ready '[]' '' b/y.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "the gate is full at two"                   "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0102'

for bad_cap in x 0; do
  echo "0178 AC10 — gate_max_rows: $bad_cap fails loudly rather than defaulting"
  scaffold
  set_gate_max_rows "$bad_cap"
  add_row 0101 'The lead' develop ready ''
  add_ticket 0101 develop ready '[]' '' a/x.md
  seal
  out="$(run_next --drive)" && rc=0 || rc=$?
  if [ "$rc" -ne 0 ]; then ok "exits non-zero ($rc)"; else bad "exits 0 on gate_max_rows: $bad_cap"; fi
  assert_contains "names the key"                     "$out" 'gate_max_rows'
  assert_contains "names the offending value"         "$out" ": $bad_cap"
  assert_not_contains "dispatches nothing"            "$out" 'DISPATCH'
done

echo "0178 AC11 — both config.yml copies carry the cap at its default"
for cfg in "$ROOT/skills/queue/templates/config.yml" "$ROOT/.tickets/config.yml"; do
  if grep -q '^gate_max_rows: 5' "$cfg"; then ok "${cfg#"$ROOT"/} has gate_max_rows: 5"
  else bad "${cfg#"$ROOT"/} has no '^gate_max_rows: 5' line"; fi
done

echo "0178 AC12 — the comment above the gate builder states the new rule, not the old"
# The template's comment is FR4's fourth site; the two skills are guarded in tests/sprint.test.sh.
# Every phrase within one line, because grep is line-based.
NEXT_TEMPLATE="$ROOT/skills/queue/templates/next"
if grep '^ *#' "$NEXT_TEMPLATE" | grep -F 'gate_max_rows' | grep -qF '0178'; then
  ok "a comment line in next names gate_max_rows and 0178 together"
else
  bad "no comment line in next names gate_max_rows and 0178 together"
fi
for old in 'rank-adjacent' 'adjacent in rank' 'RANK CONTIGUITY'; do
  if grep -qF -- "$old" "$NEXT_TEMPLATE"; then bad "next still says '$old'"
  else ok "next no longer says '$old'"; fi
done

# --- 0168 — the tail runs at the END of confirmed scope, not in the middle of it ----------------
# The gate fired wherever a develop gate formed, so a run with two tickets left to build spent
# exit 5 and the supervisor started nothing further. The user's rule is that retro and queue run at
# the very end of the working session whatever the count says. `--drive` could not honour it because
# it could not SEE the confirmed scope: `--started` names what is already open, and a scope ticket
# not yet started is invisible to it. Hence `--scope`, a separate input with a different lifetime.
#
# Fixture ids are 9901--9903 so no evidence below reads as a real backlog row.

# Eight entries against a threshold of eight — crossed on the count, exactly at the limit.
eight_findings() {
  add_findings "$(printf -- '- 2026-01-0%s — entry %s.\n' 1 1; printf -- '- 2026-01-0%s — entry %s.\n' 2 2 3 3 4 4 5 5 6 6 7 7 8 8)"
}

echo "0168 AC1 — a crossed gate defers while confirmed scope is still dispatchable"
scaffold
set_threshold 8
add_row 9901 'In scope'      develop ready ''
add_row 9902 'Also in scope' develop ready ''
add_ticket 9901 develop ready '[]' '' a/x.md
add_ticket 9902 develop ready '[]' '' a/x.md
eight_findings
seal
out="$(run_next --drive --scope 9901 --scope 9902)" && rc=0 || rc=$?
assert_rc       "exits 0 — the dispatch goes ahead"  "$rc" 0 "$out"
assert_contains "dispatches the in-scope work"       "$out" 'DISPATCH  develop 9901'
assert_contains "and says the gate is deferred"      "$out" 'deferred'
assert_not_contains "no tail is dispatched yet"      "$out" 'DISPATCH  retro'

echo "0168 AC2 — the deferral is re-asserted on a later call in the same run"
scaffold
set_threshold 8
add_row 9901 'In scope, now built' verify  ready ''
add_row 9902 'Still to build'      develop ready ''
add_ticket 9901 verify  ready '[]' '' a/x.md
add_ticket 9902 develop ready '[]' '' a/x.md
eight_findings
seal
out="$(run_next --drive --scope 9901 --scope 9902 --started 9901 --completed develop:9901)" && rc=0 || rc=$?
assert_rc       "exits 0 — still dispatching"        "$rc" 0 "$out"
assert_contains "dispatches the verify it just built" "$out" 'DISPATCH  verify 9901'

echo "0168 AC3 — the deferral does not outlive the scope"
# The other half of the rule, and the one that makes it a deferral rather than a repeal: with every
# scope id closed, the gate decides ahead of the out-of-scope row below it.
scaffold
set_threshold 8
add_row 9903 'Not in scope' develop ready ''
add_ticket 9903 develop ready '[]' '' b/y.md
eight_findings
seal
out="$(run_next --drive --scope 9901 --scope 9902)" && rc=0 || rc=$?
assert_rc       "exits 5 — the findings gate"        "$rc" 5 "$out"
assert_contains "dispatches the whole tail"          "$out" 'retro, then queue'
assert_not_contains "and not the out-of-scope row"   "$out" 'DISPATCH  develop 9903'

echo "0274 AC1 — a crossed gate defers to the in-scope queue re-entry it was about to dispatch"
# `scope_live` reads a row at next: queue as finished scope, so the gate fired on the repair itself.
for reentry_stage in develop verify design; do
  scaffold
  set_threshold 8
  add_row 9901 'Handed to queue' queue ready ''
  add_ticket 9901 queue ready '[]' '' a/x.md
  eight_findings
  seal
  out="$(run_next --drive --scope 9901 --completed "$reentry_stage:9901")" && rc=0 || rc=$?
  assert_rc       "after $reentry_stage: exits 0"         "$rc" 0 "$out"
  assert_contains "dispatches the queue re-entry"         "$out" 'DISPATCH  queue 9901'
  assert_contains "and says the gate is deferred"         "$out" 'deferred until confirmed scope is finished'
  assert_not_contains "no tail is dispatched yet"         "$out" 'DISPATCH  retro'
done

echo "0274 AC2 — a scope whose only row is closed still fires the gate"
scaffold
set_threshold 8
add_item 9901 done '[]'
printf '# Done\n\n| ID | Title |\n|------|-------|\n| 9901 | Closed |\n' > "$FIX/.tickets/DONE.md"
eight_findings
seal
out="$(run_next --drive --scope 9901 --completed verify:9901)" && rc=0 || rc=$?
assert_rc       "exits 5 — the findings gate"        "$rc" 5 "$out"
assert_contains "dispatches the whole tail"          "$out" 'DISPATCH  retro, then queue'

echo "0168 AC4 — the age limit defers on the same rule, and no longer"
scaffold
set_findings_limits 8 2
add_row 9901 'In scope' develop ready ''
add_ticket 9901 develop ready '[]' '' a/x.md
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
add_ended_run r1 2026-01-03
add_ended_run r2 2026-01-04
seal
out="$(run_next --drive --scope 9901)" && rc=0 || rc=$?
assert_rc       "exits 0 while the scope row is dispatchable" "$rc" 0 "$out"
assert_contains "and says so"                                 "$out" 'deferred'
# The same fixture with the scope row gone: the age gate has to fire, or it is deferred forever.
scaffold
set_findings_limits 8 2
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
add_ended_run r1 2026-01-03
add_ended_run r2 2026-01-04
seal
out="$(run_next --drive --scope 9901)" && rc=0 || rc=$?
assert_rc       "exits 5 once the scope is spent"    "$rc" 5 "$out"
assert_contains "on the age limit"                   "$out" 'completed sprint'

echo "0168 AC5 — with no --scope the gate waits for the end of the run"
# FR4. A hand-driven run confirms no scope, and the rule is the user's either way: finish the work
# that is takeable, then run the tail.
scaffold
set_threshold 8
add_row 9901 'Takeable' develop ready ''
add_ticket 9901 develop ready '[]' '' a/x.md
eight_findings
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — the takeable row goes first" "$rc" 0 "$out"
assert_contains "dispatching it"                        "$out" 'DISPATCH  develop 9901'
# Nothing takeable: the gate decides here, ahead of COMPLETE, or the tail is never dispatched at all.
scaffold
set_threshold 8
eight_findings
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 5 rather than 3"          "$rc" 5 "$out"
assert_contains     "dispatching the tail"           "$out" 'retro, then queue'
assert_not_contains "and not a run-complete line"    "$out" 'COMPLETE'

echo "0168 AC6 — --scope takes a four-digit id"
scaffold
set_threshold 8
seal
out="$(run_next --drive --scope 12)" && rc=0 || rc=$?
assert_rc       "exits 2 — usage"                    "$rc" 2 "$out"
assert_contains "names the argument"                 "$out" '--scope'

# --- 0159 — a ready design row is dispatched, not escalated ------------------------------------
# `--drive` treated `next: design, status: ready` as a person's decision, so every driven sprint
# halted at the first design row. Design is autonomous work — `/design` settles the question and
# writes the answer — and `status: waiting` is the only person-held state left.
# AC1 and AC4 are the two 0038 AC9 cases above, rewritten in place over their original fixtures.

echo "0159 AC2 — a WAITING design row still escalates"
# The line the whole ticket turns on. Without this case the change reads as "design never stops a
# run", which is the over-correction: a designer waiting on an answer is a person's call.
scaffold
add_row 0101 'Waiting on an answer' design waiting ''
add_ticket 0101 design waiting '[]' '' a/one.md
append_section 0101 '## Waiting on

Does legal accept the shorter retention window?'
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"          "$rc" 4 "$out"
assert_contains     "carries the waiting question" "$out" 'shorter retention window'
assert_not_contains "and dispatches no design"    "$out" 'DISPATCH  design'

echo "0159 AC3 — a design row another session holds is stepped over, not dispatched"
scaffold
add_row 0101 'Held by a design session' design  in-progress ''
add_row 0102 'A develop row below it'   develop ready       ''
add_ticket_held 0101 design in-progress '[]' '' a/one.md '"tok9"'
add_ticket      0102 develop ready      '[]' '' b/two.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"                "$rc" 0 "$out"
assert_contains     "dispatches the row below it"       "$out" 'DISPATCH  develop 0102'
assert_not_contains "and not the one already held"      "$out" 'DISPATCH  design'

echo "0159 AC5 — a finished design that moved the row on carries on to the rank walk"
# The `--completed design:<id>` path, which fell to *no routing rule covers it* and stopped a run
# on the one stage that had just succeeded.
scaffold
add_row 0101 'Designed, now buildable' develop ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
seal
out="$(run_next --drive --completed design:0101)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"        "$rc" 0 "$out"
assert_contains     "dispatches the develop it unblocked" "$out" 'DISPATCH  develop 0101'
assert_not_contains "and escalates nothing"     "$out" 'ESCALATE'

echo "0159 FR2 — a row STILL at design after a completed design is a loop, and still escalates"
# The other half of AC5, and the one that keeps the fail-loudly floor: design ran and moved
# nothing, which is a run going round in circles rather than a stage to re-dispatch.
scaffold
add_row 0101 'Design ran and changed nothing' design ready ''
add_ticket 0101 design ready '[]' '' a/one.md
append_section 0101 '## Open design question

Which of the two shapes does this take?'
seal
out="$(run_next --drive --completed design:0101)" && rc=0 || rc=$?
assert_rc       "exits 4 — escalate"              "$rc" 4 "$out"
assert_contains "names the same stage twice over" "$out" 'same ticket, same stage'

echo "0159 AC6 — the depth line runs dry at a queue row, stepping past a ready design row"
scaffold
add_row 0101 'A takeable row'  develop ready ''
add_row 0102 'A design row'    design  ready ''
add_row 0103 'An unspecified row' queue ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
add_ticket 0102 design  ready '[]' '' b/two.md
add_ticket 0103 queue   ready '[]' '' c/three.md
append_section 0102 '## Open design question

Where does the control live?'
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_contains     "runs dry at the queue row"      "$out" 'runs dry at 0103 (next: queue'
assert_not_contains "and not at the design row"      "$out" '0102 (next: design'

echo "0159 AC8 — a design dispatch is gated by the findings buffer exactly as a develop gate is"
# The gate is evaluated at the design arm too. Since 0168 a crossed gate DEFERS while confirmed
# scope is still dispatchable, so the firing case runs at the end of a spent scope — `--scope 9999`
# names an id with no row. The claim asserted is 0159's: the design arm does not skip the gate.
scaffold
set_threshold 2
add_row 0101 'A design question' design ready ''
add_ticket 0101 design ready '[]' '' a/one.md
append_section 0101 '## Open design question

Which of the two shapes does this take?'
add_findings "$(printf -- '- 2026-01-02 — one entry.\n- 2026-01-03 — and a second, which reaches the threshold.')"
seal
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc           "exits 5 — the findings gate"  "$rc" 5 "$out"
assert_contains     "dispatches the tail"          "$out" 'retro, then queue'
assert_not_contains "and no design session"        "$out" 'DISPATCH  design'
# The deferral half, for the same fixture inside a live scope: the design row goes ahead.
out="$(run_next --drive --scope 0101)" && rc=0 || rc=$?
assert_rc       "exits 0 while the design row is in scope" "$rc" 0 "$out"
assert_contains "dispatching it"                           "$out" 'DISPATCH  design 0101'
assert_contains "and saying the gate is deferred"          "$out" 'deferred'

# --- sprint size — --propose extends a short gate down the rank to a sprint of three to five ------
#
# 2026-09-25, a person's correction: --propose named a one-ticket gate, the supervisor proposed that
# one ticket, and a one-ticket sprint is slower and dearer than /develop by hand. A gate is the
# BATCHING unit and the first dispatch; it is not the scope. So the proposal keeps the gate as the
# first dispatch and extends the SPRINT down the rank, naming the design rows in the way so the run
# does not stop on them. Asserted here against the real script, because the prose rule in
# skills/sprint/SKILL.md was already there and the script still proposed one ticket.

# 0101 leads a gate of one; 0103 is a design row ranked inside the sprint; 0107 is the sixth
# develop row, past the target, and must be named nowhere.
sprint_fixture() {
  scaffold
  add_row 0101 'The head, a gate of one'     develop ready ''
  add_row 0102 'Second develop row'           develop ready ''
  add_row 0103 'A design row inside the run'  design  ready ''
  add_row 0104 'Third develop row'            develop ready ''
  add_row 0105 'Fourth develop row'           develop ready ''
  add_row 0106 'Fifth develop row'            develop ready ''
  add_row 0107 'Sixth develop row, past five' develop ready ''
  add_ticket 0101 develop ready '[]' '' own/one.md
  add_ticket 0102 develop ready '[]' '' own/two.md
  add_ticket 0103 design  ready '[]' '' own/three.md
  add_ticket 0104 develop ready '[]' '' own/four.md
  add_ticket 0105 develop ready '[]' '' own/five.md
  add_ticket 0106 develop ready '[]' '' own/six.md
  add_ticket 0107 develop ready '[]' '' own/seven.md
}

echo "sprint size — a one-ticket gate is proposed as the first dispatch of a five-ticket sprint"
sprint_fixture
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0 — still a dispatch decision"          "$rc" 0
assert_contains "the decision is still the gate alone"          "$out" 'DISPATCH  develop 0101'
assert_contains "the gate is still stated as the gate"          "$out" 'PROPOSE   develop | 1 ticket(s)'
assert_contains "the sprint is stated at the target size"       "$out" 'SPRINT    5 develop ticket(s)'
assert_contains "names the next develop row"                    "$out" 'SPRINT    0102 | develop | size s | Second develop row'
assert_contains "names the fifth develop ticket"                "$out" 'SPRINT    0106 | develop | size s | Fifth develop row'
assert_contains "takes the design row in the way into scope"    "$out" 'SPRINT    0103 | design | size s | A design row inside the run'
assert_not_contains "stops at the target"                       "$out" '0107'

echo "sprint size — a queue holding fewer than three says why the sprint is short"
scaffold
add_row 0101 'The head'        develop ready ''
add_row 0102 'The only other'  develop ready ''
add_ticket 0101 develop ready '[]' '' own/one.md
add_ticket 0102 develop ready '[]' '' own/two.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0"                                        "$rc" 0
assert_contains "states the short sprint and the reason"         "$out" 'SHORT     2 develop ticket(s), under the minimum of 3 — the queue holds no further takeable develop row'
assert_contains "and still names what it has"                    "$out" 'SPRINT    0102 | develop'

echo "sprint size — a gate already at the target is not extended"
propose_fixture
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_contains     "the gate of five is the sprint"             "$out" 'PROPOSE   develop | 5 ticket(s)'
assert_not_contains "no row past the gate is added"              "$out" 'SPRINT    0109'
assert_not_contains "and nothing is reported short"              "$out" 'SHORT'

echo "sprint size — the extension is part of the opt-in proposal, never of a routine cycle"
sprint_fixture
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_not_contains "no SPRINT line without --propose"           "$out" 'SPRINT'

# --- 0188 — plan a sprint from a develop-ready head; design first, and never over a develop's files --
#
# The user's rule (2026-09-24, run-20260924T050130Z): a sprint is planned from the first develop-ready
# row; the related design rows and the NEXT sprint's head are designed in parallel; design may run
# beside develop, verify or design where the files do not conflict. These run the real script.
first_line() { printf '%s\n' "$1" | grep "^$2" || true; }

echo "0188 AC1 — a design row heading the queue does not become the sprint; it heads the next one"
scaffold
add_row 0001 'A design row on top' design  ready ''
add_row 0002 'The develop head'    develop ready ''
add_ticket 0001 design  ready '[]' '' own/one.md
add_ticket 0002 develop ready '[]' '' own/two.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0"                                       "$rc" 0 "$out"
assert_eq       "the block proposes the develop gate"           "$(first_line "$out" PROPOSE)" 'PROPOSE   develop | 1 ticket(s)'
assert_contains "its ticket is the develop head"                "$out" 'TICKET    0002'
assert_contains "the design row heads the next sprint"          "$out" 'DESIGN    0001 | heads the next sprint'
assert_contains "the decision is still design first"            "$out" 'DISPATCH  design 0001'
assert_contains "and the one-ticket sprint says it is short"    "$out" 'SHORT     1 develop ticket(s), under the minimum of 3'

echo "0188 AC2 — with no takeable develop row the proposal is today's design proposal"
scaffold
add_row 0001 'A design row on top' design ready ''
add_row 0002 'A verify row'        verify ready ''
add_ticket 0001 design ready '[]' '' own/one.md
add_ticket 0002 verify ready '[]' '' own/two.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_eq       "PROPOSE design, as before"                     "$(first_line "$out" PROPOSE)" 'PROPOSE   design | 1 ticket(s)'
assert_not_contains "and no DESIGN line"                        "$out" 'DESIGN    '

echo "0188 AC3 — a waiting or next: queue row above the develop head still stops the run"
for blocker in waiting queue; do
  scaffold
  if [ "$blocker" = waiting ]; then
    add_row 0001 'Waits on a person' develop waiting ''
    add_ticket 0001 develop waiting '[]' '' own/one.md
  else
    add_row 0001 'Needs specifying' queue ready ''
    add_ticket 0001 queue ready '[]' '' own/one.md
  fi
  add_row 0002 'The develop head' develop ready ''
  add_ticket 0002 develop ready '[]' '' own/two.md
  seal
  out="$(run_next --drive --propose)" && rc=0 || rc=$?
  assert_rc       "a $blocker row exits 4"          "$rc" 4 "$out"
  assert_contains "on that row"                     "$out" 'ESCALATE  0001'
done
# Only design-ready rows are passed: a design row above a waiting row plans from nothing below it.
scaffold
add_row 0001 'A design row on top' design  ready   ''
add_row 0002 'Waits on a person'   develop waiting ''
add_row 0003 'A develop row below' develop ready   ''
add_ticket 0001 design  ready   '[]' '' own/one.md
add_ticket 0002 develop waiting '[]' '' own/two.md
add_ticket 0003 develop ready   '[]' '' own/three.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_eq       "the plan walk stops at the waiting row"        "$(first_line "$out" PROPOSE)" 'PROPOSE   design | 1 ticket(s)'
assert_not_contains "and never reaches the develop row past it" "$out" 'TICKET    0003'
# The same for a next: queue row: any row that is not design-ready ends the plan walk, not only
# waiting (the 0188 mutation sweep found the waiting case alone left this half unguarded).
scaffold
add_row 0001 'A design row on top' design  ready ''
add_row 0002 'Needs specifying'    queue   ready ''
add_row 0003 'A develop row below' develop ready ''
add_ticket 0001 design  ready '[]' '' own/one.md
add_ticket 0002 queue   ready '[]' '' own/two.md
add_ticket 0003 develop ready '[]' '' own/three.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_eq       "the plan walk stops at the queue row"          "$(first_line "$out" PROPOSE)" 'PROPOSE   design | 1 ticket(s)'
assert_not_contains "and never reaches the develop row past it" "$out" 'TICKET    0003'

echo "0188 AC4 — a design row joining the gate is named as related and does not end the gate"
scaffold
add_row 0002 'The develop head'       develop ready ''
add_row 0003 'A design row, same file' design ready ''
add_row 0004 'A develop row, same file' develop ready ''
add_ticket 0002 develop ready '[]' '' a.md
add_ticket 0003 design  ready '[]' '' a.md
add_ticket 0004 develop ready '[]' '' a.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_contains "the gate is 0002 0004"                         "$out" 'DISPATCH  develop 0002 0004'
assert_contains "the design row is related to this gate"        "$out" 'DESIGN    0003 | related to this gate'
assert_not_contains "and is not also listed as a sprint row"    "$out" 'SPRINT    0003'

echo "0188 AC5 — a design row above the head sharing its parent is related, not the next head"
scaffold
add_row 0001 'A design row, same parent' design  ready 0090
add_row 0002 'The develop head'          develop ready 0090
add_ticket 0001 design  ready '[]' 0090 own/one.md
add_ticket 0002 develop ready '[]' 0090 own/two.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_contains     "named as related"                          "$out" 'DESIGN    0001 | related to this gate'
assert_not_contains "never as the next head"                    "$out" 'heads the next sprint'

echo "0188 AC6 — only the higher of two unrelated design rows heads the next sprint"
scaffold
add_row 0001 'Higher design row' design  ready ''
add_row 0002 'Lower design row'  design  ready ''
add_row 0003 'The develop head'  develop ready ''
add_ticket 0001 design  ready '[]' '' own/one.md
add_ticket 0002 design  ready '[]' '' own/two.md
add_ticket 0003 develop ready '[]' '' own/three.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_contains     "the higher one heads the next sprint"      "$out" 'DESIGN    0001 | heads the next sprint'
assert_not_contains "the lower one is named nowhere"            "$out" '0002'
# The first row left after the scope is a develop row: no next-sprint head is named.
scaffold
add_row 0001 'A design row, same parent' design ready 0090
add_ticket 0001 design ready '[]' 0090 own/one.md
for n in 2 3 4 5 6 7; do
  add_row 000$n "Develop row $n" develop ready ''
  add_ticket 000$n develop ready '[]' '' own/$n.md
done
add_ticket 0002 develop ready '[]' 0090 own/2.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_contains     "the parent-sharing design row is related"  "$out" 'DESIGN    0001 | related to this gate'
assert_not_contains "and 0007, a develop row, heads nothing"    "$out" 'heads the next sprint'

echo "0188 AC7 — --scope steps over an out-of-scope design row above the gate"
scaffold
add_row 0001 'Outside the scope' design  ready ''
add_row 0002 'The develop head'  develop ready ''
add_ticket 0001 design  ready '[]' '' own/one.md
add_ticket 0002 develop ready '[]' '' own/two.md
seal
out="$(run_next --drive --scope 0002)" && rc=0 || rc=$?
assert_rc       "exits 0"                                       "$rc" 0 "$out"
assert_contains "a NOTE steps over 0001 as outside the scope"   "$(first_line "$out" 'NOTE      0001')" 'outside the confirmed scope'
assert_contains "and dispatches the develop row"                "$out" 'DISPATCH  develop 0002'
out="$(run_next --drive)" && rc=0 || rc=$?
assert_contains "without --scope the design row is dispatched as before" "$out" 'DISPATCH  design 0001'
assert_not_contains "with no NOTE about scope"                  "$out" 'outside the confirmed scope'

echo "0188 AC8 — an in-scope design row ranked below the gate is dispatched first"
scaffold
add_row 0002 'The develop head'    develop ready ''
add_row 0003 'An in-scope design'  design  ready ''
add_ticket 0002 develop ready '[]' '' own/two.md
add_ticket 0003 design  ready '[]' '' own/three.md
seal
out="$(run_next --drive --scope 0002 --scope 0003)" && rc=0 || rc=$?
assert_rc       "exits 0"                                       "$rc" 0 "$out"
assert_contains "dispatches design 0003 before the develop gate" "$out" 'DISPATCH  design 0003'
assert_not_contains "and no develop gate"                       "$out" 'DISPATCH  develop'

echo "0188 AC9 — an in-scope design row over a running develop's files is stepped over"
for files in a.md b.md; do
  scaffold
  add_row 0002 'A develop in progress' develop in-progress ''
  add_row 0003 'An in-scope design'    design  ready       ''
  add_ticket_held 0002 develop in-progress '[]' '' "$files" 'fx01'
  awk -v f="$files" '/^touches:$/ { print "touches:"; print "  - " f; next } { print }' \
    "$FIX/.tickets/items/0002-fixture.md" > "$FIX/i.tmp" && mv "$FIX/i.tmp" "$FIX/.tickets/items/0002-fixture.md"
  add_ticket 0003 design ready '[]' '' a.md
  seal
  out="$(run_next --drive --scope 0003)" && rc=0 || rc=$?
  if [ "$files" = a.md ]; then
    assert_contains     "stepped over, naming the develop row" "$(first_line "$out" 'NOTE      0003')" '0002'
    assert_contains     "and the file"                          "$(first_line "$out" 'NOTE      0003')" 'a.md'
    assert_not_contains "and not dispatched"                    "$out" 'DISPATCH  design 0003'
  else
    assert_contains     "with disjoint files it is dispatched"  "$out" 'DISPATCH  design 0003'
  fi
done

echo "0188 AC10 — a develop gate over a running design's files waits, exit 6"
for files in a.md b.md; do
  scaffold
  add_row 0002 'The develop head'    develop ready       ''
  add_row 0003 'A design in progress' design in-progress ''
  add_ticket 0002 develop ready '[]' '' a.md
  add_ticket_held 0003 design in-progress '[]' '' "$files" 'fx02'
  seal
  out="$(run_next --drive)" && rc=0 || rc=$?
  if [ "$files" = a.md ]; then
    assert_rc       "exits 6 — wait"                            "$rc" 6 "$out"
    wline="$(first_line "$out" 'WAIT      ')"
    assert_contains "the WAIT line names the gate"              "$wline" '0002'
    assert_contains "the design row"                            "$wline" '0003'
    assert_contains "and the file"                              "$wline" 'a.md'
  else
    assert_rc       "with disjoint files it exits 0"            "$rc" 0 "$out"
    assert_contains "and dispatches the gate"                   "$out" 'DISPATCH  develop 0002'
  fi
done

echo "0188 AC11 — design beside a running design or verify is never a conflict"
for stage in design verify; do
  scaffold
  add_row 0002 "A $stage in progress" $stage in-progress ''
  add_row 0003 'An in-scope design'   design ready       ''
  add_ticket_held 0002 $stage in-progress '[]' '' a.md 'fx03'
  add_ticket 0003 design ready '[]' '' a.md
  seal
  out="$(run_next --drive --scope 0003)" && rc=0 || rc=$?
  assert_contains "beside $stage the design row is dispatched"  "$out" 'DISPATCH  design 0003'
done

echo "0188 AC12 — --help lists exit 6 as wait"
scaffold
seal
out="$(run_next --help)" && rc=0 || rc=$?
assert_contains "6 is wait"                                     "$out" '6 wait'

# --- 0174 — the deferral NOTE names the condition the run is in ---------------------------------
# With no --scope there is no confirmed scope, so a NOTE saying the gate waits for one sends a
# supervisor looking for --scope ids it never passed (found verifying 0168, claim 8b1d).
echo "0174 AC1 — with no --scope the NOTE says the gate waits for the run to be out of work"
scaffold
set_threshold 8
add_row 9901 'Takeable' develop ready ''
add_ticket 9901 develop ready '[]' '' a/x.md
eight_findings
seal
out="$(run_next --drive)" && rc=0 || rc=$?
note174="$(first_line "$out" 'NOTE      the findings gate crossed')"
assert_contains     "the NOTE says the gate is deferred until the run is out of work" "$note174" 'deferred until the run is out of work'
assert_not_contains "and never mentions a confirmed scope"                            "$note174" 'confirmed scope'

echo "0174 AC2 — with a --scope naming an unfinished id the wording is unchanged"
scaffold
set_threshold 8
add_row 9901 'In scope' develop ready ''
add_ticket 9901 develop ready '[]' '' a/x.md
eight_findings
seal
out="$(run_next --drive --scope 9901)" && rc=0 || rc=$?
assert_contains "the confirmed-scope NOTE, word for word" "$(first_line "$out" 'NOTE      the findings gate crossed')" \
  'NOTE      the findings gate crossed and is deferred until confirmed scope is finished — FINDINGS.md holds 8 entries'

# --- 0175 AC6 — one run log ending twice is still one completed sprint ------------------------
# A run interrupted and resumed is one sprint (0175), and a superseded run can gain its ending from
# the run that took over its marker. Either way the count is per LOG: two sprint_ended events in one
# file must count once, or a resumed run inflates the age half of the findings gate.
echo "0175 AC6 — a log carrying two sprint_ended events after D counts as one sprint since D"
scaffold
set_findings_limits 8 2
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
mkdir -p "$FIX/.tickets/runs"
printf '{"event":"sprint_ended","at":"2026-01-03T12:00:00Z","run":"r1","reason":"stopped"}\n{"event":"sprint_ended","at":"2026-01-04T12:00:00Z","run":"r1","reason":"completed"}\n' \
  > "$FIX/.tickets/runs/r1.jsonl"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 0"                                  "$rc" 0
assert_contains "counts the one log once"                  "$out" 'has survived 1 completed sprint(s)'
assert_contains "and so stays under a limit of two"        "$out" 'under the limit'

# --- 0231 S3 — `--drive` routes the legs of a sliced ticket ------------------------------------
# A sliced ticket carries `## Progress` (one line per slice) and `slice:`, the last slice of the most
# recent leg, which `handoff --slice` writes. Whether that slice is TICKED is what tells a leg that
# ended cleanly (develop -> develop, or a verify pass) from a verify bounce: the fixtures below are
# the states `handoff` leaves behind, written by hand so this file does not depend on that script.
#
# add_sliced <id> <next> <status> <slice: value> <one expects path> <the ## Progress lines>
add_sliced() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: $2
status: $3
qa_level: unit
size: l
parent: ""
blocked_by: []
expects:
  - $5  # new
claimed_by:
claimed_at:
touches:
slice: $4
---

## Problem

## Progress

$6
ITEM
}

# fixture_handed_off_from <id> <stage> — commit the item as it stood at <stage>, then as the fixture
# wrote it, so the item's last commit reads as a hand-off out of <stage> (the earlier version is
# the claimed one, in-progress). `--drive` dispatches a leg
# only after one (a session that died before claiming leaves the same state with no hand-off).
fixture_handed_off_from() {
  fh_f="$FIX/.tickets/items/$1-fixture.md"
  fh_keep="$(mktemp)"
  cp "$fh_f" "$fh_keep"
  sed "s/^next: .*/next: $2/; s/^status: .*/status: in-progress/" "$fh_keep" > "$fh_f"
  seal
  cp "$fh_keep" "$fh_f"
  rm -f "$fh_keep"
  git -C "$FIX" commit -q -am "Hand off $1"
}

echo "0231 AC7 — after develop -> develop, the next leg of the same ticket is dispatched"
scaffold
add_row 0911 'Sliced' develop ready ''
add_sliced 0911 develop ready S1 a/x.md '- [x] S1 — scaffolding — discharges none
- [ ] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
fixture_handed_off_from 0911 develop
out="$(run_next --drive --completed develop:0911)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch, not the same-stage escalation" "$rc" 0 "$out"
assert_eq "dispatches that ticket's next leg"                 "$(dispatch_line "$out")" 'DISPATCH  develop 0911'

echo "0231 AC7 — after develop -> verify, that ticket alone is verified"
# 0912 was started by this run and shares 0911's file, so the gate recovery would batch the two.
# A leg is its own verify unit (FR5, FR11): the develop session that built it built nothing else.
scaffold
add_row 0911 'Sliced'        verify ready ''
add_row 0912 'Another built' verify ready ''
add_sliced 0911 verify ready S2 a/x.md '- [ ] S1 — scaffolding — discharges none
- [ ] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
add_ticket 0912 verify ready '[]' '' a/x.md
seal
out="$(run_next --drive --completed develop:0911 --started 0912)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                 "$rc" 0 "$out"
assert_eq "verifies the leg's ticket alone"    "$(dispatch_line "$out")" 'DISPATCH  verify 0911'

echo "0231 AC7 — after a leg verify passes, the next leg is dispatched"
scaffold
add_row 0911 'Sliced' develop ready ''
add_sliced 0911 develop ready S2 a/x.md '- [x] S1 — scaffolding — discharges none
- [x] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
fixture_handed_off_from 0911 verify
out="$(run_next --drive --completed verify:0911)" && rc=0 || rc=$?
assert_rc "exits 0 — a pass is not a bounce"   "$rc" 0 "$out"
assert_eq "dispatches the next leg"            "$(dispatch_line "$out")" 'DISPATCH  develop 0911'

# AMENDED BY 0234 (AC2), on the user's call: the bounce re-dispatches the leg's ticket, where 0231
# delivered an escalation. Same fixture.
echo "0231 AC7 / 0234 AC2 — after a leg verify fails, the leg is re-dispatched to develop"
scaffold
add_row 0911 'Sliced' develop ready ''
add_sliced 0911 develop ready S2 a/x.md '- [ ] S1 — scaffolding — discharges none
- [ ] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
# Handed off out of verify, as a real bounce is: the unticked S2 alone is what says "bounce".
fixture_handed_off_from 0911 verify
out="$(run_next --drive --completed verify:0911)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"           "$rc" 0 "$out"
assert_eq           "re-dispatches the leg"        "$(dispatch_line "$out")" 'DISPATCH  develop 0911'
assert_not_contains "escalates nothing"            "$out" 'ESCALATE'

echo "0231 FR8 — a develop that ended no leg is the same-stage loop, not a further leg"
# The state a verify pass leaves, then a develop session that died before it claimed: the item's last
# commit is still verify's hand-off, so nothing came out of develop and dispatching again would loop.
scaffold
add_row 0911 'Sliced' develop ready ''
add_sliced 0911 develop ready S2 a/x.md '- [x] S1 — scaffolding — discharges none
- [x] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
fixture_handed_off_from 0911 verify
out="$(run_next --drive --completed develop:0911)" && rc=0 || rc=$?
assert_rc           "exits 4 — a person decides"    "$rc" 4 "$out"
assert_contains     "names the same-stage loop"     "$out" 'ESCALATE  0911 is still at next: develop after a completed develop'
assert_not_contains "and dispatches nothing"        "$out" 'DISPATCH'

echo "0231 FR8 — a ticket with every slice ticked has no further leg to dispatch"
scaffold
add_row 0911 'Sliced' develop ready ''
add_sliced 0911 develop ready S2 a/x.md '- [x] S1 — scaffolding — discharges none
- [x] S2 — the rest — discharges none'
fixture_handed_off_from 0911 develop
out="$(run_next --drive --completed develop:0911)" && rc=0 || rc=$?
assert_rc           "exits 4 — nothing is left to build"  "$rc" 4 "$out"
assert_not_contains "and dispatches nothing"              "$out" 'DISPATCH'

echo "0231 AC8 — a started ticket with slices left is finished before a higher-ranked row"
scaffold
add_row 0920 'Ranked above' develop ready ''
add_row 0921 'Sliced'       develop ready ''
add_ticket 0920 develop ready '[]' '' b/y.md
add_sliced 0921 develop ready S2 a/x.md '- [x] S1 — scaffolding — discharges none
- [x] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
fixture_handed_off_from 0921 develop
out="$(run_next --drive --completed develop:0921 --scope 0921 --scope 0920)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"           "$rc" 0 "$out"
assert_eq "dispatches the sliced ticket" "$(dispatch_line "$out")" 'DISPATCH  develop 0921'

echo "0231 FR8 — the same preference holds in the rank walk, from --started alone"
out="$(run_next --drive --started 0921 --scope 0921 --scope 0920)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                  "$rc" 0 "$out"
assert_eq "the started leg goes before rank 1"  "$(dispatch_line "$out")" 'DISPATCH  develop 0921'
out="$(run_next --drive --scope 0921 --scope 0920)" && rc=0 || rc=$?
assert_eq "and without it, rank decides"        "$(dispatch_line "$out")" 'DISPATCH  develop 0920'

echo "0231 FR8 — a sliced ticket is its own dispatch unit, never a gate member"
# A leg is handed off with `--slice`, per ticket; a gate session working a slice of one ticket and
# all of another would end the leg with no hand-off that describes it.
scaffold
add_row 0920 'Ranked above' develop ready ''
add_row 0921 'Sliced'       develop ready ''
add_ticket 0920 develop ready '[]' '' a/x.md
add_sliced 0921 develop ready S2 a/x.md '- [x] S1 — scaffolding — discharges none
- [x] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
fixture_handed_off_from 0921 develop
out="$(run_next --drive)" && rc=0 || rc=$?
assert_eq "the gate above it does not take it in"   "$(dispatch_line "$out")" 'DISPATCH  develop 0920'
out="$(run_next --drive --completed develop:0921)" && rc=0 || rc=$?
assert_eq "and its leg takes nothing in"            "$(dispatch_line "$out")" 'DISPATCH  develop 0921'
# Ranked first, unstarted, in the plain walk: it leads a gate of one.
scaffold
add_row 0921 'Sliced'      develop ready ''
add_row 0922 'Ranked below' develop ready ''
add_sliced 0921 develop ready '' a/x.md '- [ ] S1 — scaffolding — discharges none
- [ ] S2 — the rest — discharges AC1'
add_ticket 0922 develop ready '[]' '' a/x.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_eq "leading the walk, it is a gate of one"   "$(dispatch_line "$out")" 'DISPATCH  develop 0921'

echo "0231 AC9 — every row one gate developed is named in one verify session"
# The 0220 shape: three rows built by one develop session, sharing no file and no parent NOW — the
# gate joined them through a member that has since left verify, or a session corrected an
# `expects:` after the gate formed. Re-running the join over what is at verify splits them.
scaffold
add_row 0931 'Gate lead'   verify ready ''
add_row 0932 'Gate member' verify ready ''
add_row 0933 'Gate member' verify ready ''
add_ticket 0931 verify ready '[]' '' a/one.md
add_ticket 0932 verify ready '[]' '' b/two.md
add_ticket 0933 verify ready '[]' '' c/three.md
seal
out="$(run_next --drive --completed develop:0931 --started 0932 --started 0933)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                       "$rc" 0 "$out"
assert_eq "names all three in one verify session"    "$(dispatch_line "$out")" 'DISPATCH  verify 0931 0932 0933'

echo "0231 AC9 — a sliced ticket's leg does not join a gate's verify session"
add_row 0934 'Sliced' verify ready ''
add_sliced 0934 verify ready S1 a/one.md '- [ ] S1 — the behaviour — discharges AC1
- [ ] S2 — the rest — discharges AC2'
seal
out="$(run_next --drive --completed develop:0931 --started 0932 --started 0933 --started 0934)" && rc=0 || rc=$?
assert_eq "the gate's batch leaves the leg out"      "$(dispatch_line "$out")" 'DISPATCH  verify 0931 0932 0933'

# --- 0231 S4 — waiting and out-of-scope rows, and the held design file ------------------------
# FR9 (absorbing 0226) and FR10 (absorbing 0212). FR9's "in-scope" presupposes a confirmed scope:
# with no --scope, a waiting row still stops the walk exactly as 0038 AC9 and 0188 AC3 assert.

# A `## Waiting on` carrying the FR14 brief, every subsection and two options. `next` does not read
# its shape (S5's `handoff` does); AC10 names a complete brief, so the fixture carries one.
waiting_brief() {
  append_section "$1" '## Waiting on

### Outcome
Retention that legal can sign.
### Where it stands
Everything else in scope keeps running.
### What needs you
Does legal accept the shorter retention window?
### Options
#### Option A — accept
Pros, cons, and what would have to be true.
#### Option B — keep the long window
Pros, cons, and what would have to be true.
### Recommendation
Option A.
### What to do
Reply A or B; resume with /sprint.
### If no answer
This row waits; nothing else does.'
}

echo "0231 AC10 — an in-scope waiting row is stepped over while other in-scope work is takeable"
scaffold
add_row 0941 'Waits on a person' design  waiting ''
add_row 0942 'In-scope develop'  develop ready   ''
add_ticket 0941 design  waiting '[]' '' a/one.md
add_ticket 0942 develop ready   '[]' '' b/two.md
waiting_brief 0941
seal
out="$(run_next --drive --scope 0941 --scope 0942)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"                     "$rc" 0 "$out"
assert_contains     "a NOTE names the waiting row"           "$(first_line "$out" 'NOTE      0941')" 'waiting on a person'
assert_eq           "and the develop row is dispatched"      "$(dispatch_line "$out")" 'DISPATCH  develop 0942'
assert_not_contains "nothing escalates"                      "$out" 'ESCALATE'

echo "0231 AC10 — with the waiting row the only in-scope work, exit 4"
out="$(run_next --drive --scope 0941)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"                     "$rc" 4 "$out"
assert_contains     "on the waiting row"                     "$out" 'ESCALATE  0941'
assert_contains     "carrying its question"                  "$out" 'shorter retention window'
assert_not_contains "and dispatches nothing"                 "$out" 'DISPATCH'

echo "0231 FR9 — a stage that leaves its row waiting does not halt a scope with other work"
out="$(run_next --drive --completed design:0941 --scope 0941 --scope 0942)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"                     "$rc" 0 "$out"
assert_eq           "the other in-scope row is dispatched"   "$(dispatch_line "$out")" 'DISPATCH  develop 0942'
out="$(run_next --drive --completed design:0941 --scope 0941)" && rc=0 || rc=$?
assert_rc           "and alone in scope it escalates"        "$rc" 4 "$out"

echo "0231 FR9 — stepped over for in-scope work the walk then cannot dispatch, the waiting row escalates"
# The other in-scope row is a design row naming a file a running develop session holds, so the walk
# steps over it too (0188). Nothing is dispatched: the waiting row is what the run stops on, exit 4,
# not COMPLETE.
scaffold
add_row 0971 'Waits on a person'          develop waiting     ''
add_row 0972 'An in-scope design, held'   design  ready       ''
add_row 0973 'A develop in progress'      develop in-progress ''
add_ticket 0971 develop waiting '[]' '' a/one.md
add_ticket 0972 design  ready   '[]' '' f/held.md
add_ticket_held 0973 develop in-progress '[]' '' f/held.md 'fx73'
waiting_brief 0971
seal
out="$(run_next --drive --scope 0971 --scope 0972)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"                     "$rc" 4 "$out"
assert_contains     "on the waiting row"                     "$out" 'ESCALATE  0971'
assert_contains     "carrying its question"                  "$(printf '%s\n' "$out" | grep -A1 'ESCALATE  0971')" 'shorter retention window'

echo "0231 FR9 — a waiting row that is in scope but ranked below in-scope work does not stop it"
scaffold
add_row 0942 'In-scope develop'  develop ready   ''
add_row 0941 'Waits on a person' develop waiting ''
add_ticket 0942 develop ready   '[]' '' b/two.md
add_ticket 0941 develop waiting '[]' '' a/one.md
seal
out="$(run_next --drive --scope 0941 --scope 0942)" && rc=0 || rc=$?
assert_eq           "rank 1 is dispatched"                   "$(dispatch_line "$out")" 'DISPATCH  develop 0942'

echo "0231 AC11 — out-of-scope waiting and next: queue rows above a finished scope: NOTE, exit 5"
scaffold
set_threshold 8
add_row 0951 'Waits, out of scope'       develop waiting ''
add_row 0952 'Needs specifying, outside' queue   ready   ''
add_ticket 0951 develop waiting '[]' '' a/one.md
add_ticket 0952 queue   ready   '[]' '' b/two.md
add_done 0953
eight_findings
seal
out="$(run_next --drive --scope 0953)" && rc=0 || rc=$?
assert_rc           "exits 5 — the findings gate"            "$rc" 5 "$out"
assert_contains     "the waiting row is stepped over"        "$(first_line "$out" 'NOTE      0951')" 'outside the confirmed scope'
assert_contains     "the queue row is stepped over"          "$(first_line "$out" 'NOTE      0952')" 'outside the confirmed scope'
assert_contains     "and the tail is dispatched"             "$out" 'DISPATCH  retro, then queue'
assert_not_contains "no escalation masks it"                 "$out" 'ESCALATE'

echo "0231 AC11 — an IN-scope next: queue row still escalates"
out="$(run_next --drive --scope 0952)" && rc=0 || rc=$?
assert_rc           "exits 4"                                "$rc" 4 "$out"
assert_contains     "on the queue row"                       "$out" 'ESCALATE  0952'

# A design session holding a file in `touches:` that its `expects:` never predicted — the shape 0212
# names: the design pass widened its reading after it claimed.
# add_design_holding <id> <expects path> <touches path>
add_design_holding() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: design
status: in-progress
qa_level: unit
size: s
parent: ""
blocked_by: []
expects:
  - $2  # new
claimed_by: "fx61"
claimed_at: 2026-09-09T00:00:00Z
touches:
  - $3  # new
---

## Problem
ITEM
}

echo "0231 AC12 — a develop row expecting a file a design session holds in touches: waits, exit 6"
for held in f/held.md g/other.md; do
  scaffold
  add_row 0961 'A design in progress' design  in-progress ''
  add_row 0962 'The develop head'     develop ready       ''
  add_design_holding 0961 x/read.md "$held"
  add_ticket 0962 develop ready '[]' '' f/held.md
  seal
  out="$(run_next --drive)" && rc=0 || rc=$?
  if [ "$held" = f/held.md ]; then
    assert_rc           "exits 6 — wait"                   "$rc" 6 "$out"
    wline="$(first_line "$out" 'WAIT      ')"
    assert_contains     "the WAIT line names the design"   "$wline" '0961'
    assert_contains     "and the file"                     "$wline" 'f/held.md'
    assert_not_contains "no DISPATCH for the develop row"  "$out" 'DISPATCH'
  else
    assert_rc           "with disjoint files it exits 0"   "$rc" 0 "$out"
    assert_eq           "and dispatches the develop row"   "$(dispatch_line "$out")" 'DISPATCH  develop 0962'
  fi
done

echo "0231 AC12 — a develop that left its row unchanged while the design still holds the file waits"
scaffold
add_row 0961 'A design in progress' design  in-progress ''
add_row 0962 'The develop head'     develop ready       ''
add_design_holding 0961 x/read.md f/held.md
add_ticket 0962 develop ready '[]' '' f/held.md
seal
out="$(run_next --drive --completed develop:0962)" && rc=0 || rc=$?
assert_rc           "exits 6, not 4"                         "$rc" 6 "$out"
assert_contains     "naming the design"                      "$(first_line "$out" 'WAIT      ')" '0961'
assert_not_contains "not the loop escalation"                "$out" 'same ticket, same stage'
add_design_holding 0961 x/read.md g/other.md
seal
out="$(run_next --drive --completed develop:0962)" && rc=0 || rc=$?
assert_rc           "with the file released it is the loop again" "$rc" 4 "$out"

echo "0231 FR10 — a sliced ticket's next leg waits on a held design file too"
scaffold
add_row 0961 'A design in progress' design  in-progress ''
add_row 0963 'Sliced'               develop ready       ''
add_design_holding 0961 x/read.md f/held.md
add_sliced 0963 develop ready S1 f/held.md '- [x] S1 — groundwork — discharges none
- [ ] S2 — the behaviour — discharges AC1'
fixture_handed_off_from 0963 develop
out="$(run_next --drive --completed develop:0963)" && rc=0 || rc=$?
assert_rc           "exits 6 — wait"                         "$rc" 6 "$out"
assert_contains     "the WAIT line names the leg"            "$(first_line "$out" 'WAIT      ')" '0963'
assert_not_contains "and dispatches nothing"                 "$out" 'DISPATCH'

# --- 0234 S1, amended by 0244 S2 (0249) — a re-entry is routed, and `--drive` reads no count -----
# A verify bounce re-dispatches develop, an in-scope contract-wrong hand-off (from verify, develop
# or design) dispatches a queue repair, and a re-entry into design goes to the rank walk. 0234
# bounded each by `bounce_max` against the supervisor's `--bounces`; 0244 FR14 removed the bound,
# because a count cannot tell converging work from a loop. The loop judgement is the supervisor's,
# from `tools/sprint-ledger.sh loops`, and `--bounces` is accepted, ignored and named in one NOTE so
# an older supervisor does not stop. The fixtures that asserted a `bounce_max` ESCALATE now assert
# the dispatch (0249 AC5).

# set_config <yaml lines> — the fixture's whole config.yml.
set_config() { printf 'project: Fixture\n%s\n' "$1" > "$FIX/.tickets/config.yml"; }
# The NOTE lines printed before the first DISPATCH line, so a NOTE after it does not count.
notes_before_dispatch() { printf '%s\n' "$1" | awk '/^DISPATCH/ { exit } /^NOTE/ { print }'; }
# How many lines of $1 contain $2, as a figure assert_eq can compare.
count_lines() { printf '%s\n' "$1" | grep -cF -- "$2" || true; }

fx_develop() { scaffold; add_row 0101 'A bounced ticket' develop ready ''; add_ticket 0101 develop ready '[]' '' a/one.md; }
fx_queue()   { scaffold; add_row 0101 'A stale contract' queue ready '';   add_ticket 0101 queue ready '[]' '' a/one.md; }
fx_design()  {
  scaffold; add_row 0101 'A question' design ready ''; add_ticket 0101 design ready '[]' '' a/one.md
  append_section 0101 '## Open design question

Is the cap per run or per ticket?'
}

BOUNCES_IGNORED="NOTE      --bounces is ignored since 0244 — loop judgement is the supervisor's (tools/sprint-ledger.sh loops)"

echo "0249 AC1 — past the old bound, a verify bounce re-dispatches develop and --bounces is ignored"
fx_develop; set_config 'bounce_max: 2'; seal
out="$(run_next --drive --completed verify:0101 --bounces 0101=3)" && rc=0 || rc=$?
assert_rc           "exits 0"                       "$rc" 0 "$out"
assert_contains     "re-dispatches develop"         "$out" 'DISPATCH  develop 0101'
assert_contains     "prints the --bounces NOTE"     "$out" "$BOUNCES_IGNORED"
assert_not_contains "and no ESCALATE line"          "$out" 'ESCALATE'
note="$(notes_before_dispatch "$out" | grep 'bounced from verify' || true)"
assert_contains     "a NOTE before it names the id"      "$note" '0101'
assert_contains     "and the item verify recorded in"    "$note" '.tickets/items/0101-'
assert_not_contains "and no count against a bound"       "$note" ' of 2)'

echo "0249 AC1 — the row instead at next: design, past the old bound: no ESCALATE line"
fx_design; set_config 'bounce_max: 2'; seal
out="$(run_next --drive --completed verify:0101 --bounces 0101=3)" && rc=0 || rc=$?
assert_rc           "after verify: exits 0"         "$rc" 0 "$out"
assert_not_contains "and no ESCALATE line"          "$out" 'ESCALATE'
out="$(run_next --drive --completed verify:0101 --scope 0101 --bounces 0101=3)" && rc=0 || rc=$?
assert_rc           "in scope: exits 0"             "$rc" 0 "$out"
assert_contains     "dispatches design"             "$out" 'DISPATCH  design 0101'
assert_not_contains "and no ESCALATE line"          "$out" 'ESCALATE'
out="$(run_next --drive --completed develop:0101 --scope 0101 --bounces 0101=3)" && rc=0 || rc=$?
assert_rc           "after develop: exits 0"        "$rc" 0 "$out"
assert_contains     "dispatches design"             "$out" 'DISPATCH  design 0101'
assert_not_contains "and no ESCALATE line"          "$out" 'ESCALATE'

echo "0249 FR14 — bounce_max: 0 no longer escalates a bounce; --drive reads no count"
fx_develop; set_config 'bounce_max: 0'; seal
out="$(run_next --drive --completed verify:0101)" && rc=0 || rc=$?
assert_rc           "verify bounce: exits 0"        "$rc" 0 "$out"
assert_contains     "re-dispatches develop"         "$out" 'DISPATCH  develop 0101'
assert_not_contains "without --bounces, no NOTE about it" "$out" '--bounces'
fx_queue; set_config 'bounce_max: 0'; seal
out="$(run_next --drive --completed develop:0101 --scope 0101)" && rc=0 || rc=$?
assert_rc           "queue after develop: exits 0"  "$rc" 0 "$out"
assert_contains     "dispatches queue"              "$out" 'DISPATCH  queue 0101'

echo "0249 FR14 — any --bounces input is accepted, ignored, and named once"
fx_develop; seal
for bad_arg in '101=1' '0101=0' '0101=x' '0101'; do
  out="$(run_next --drive --completed verify:0101 --bounces "$bad_arg")" && rc=0 || rc=$?
  assert_rc         "--bounces $bad_arg exits 0"    "$rc" 0 "$out"
  assert_contains   "and dispatches develop"        "$out" 'DISPATCH  develop 0101'
done
out="$(run_next --drive --completed verify:0101 --bounces 0101=1 --bounces 0101=2 --bounces 0102=9)" && rc=0 || rc=$?
assert_rc           "several, one id twice: exits 0" "$rc" 0 "$out"
assert_eq           "the NOTE prints once"          "$(count_lines "$out" '--bounces is ignored')" 1
out="$(run_next --drive --bounces --completed verify:0101)" && rc=0 || rc=$?
assert_rc           "a bare --bounces before a flag: exits 0" "$rc" 0 "$out"
assert_contains     "and still reads --completed"   "$out" 'DISPATCH  develop 0101'

echo "0249 FR12 — a malformed bounce_max is no longer --drive's to refuse (loops validates it)"
for bad_max in 'two' '-1'; do
  fx_develop; set_config "bounce_max: $bad_max"; seal
  out="$(run_next --drive --completed verify:0101)" && rc=0 || rc=$?
  assert_rc         "bounce_max: $bad_max exits 0"  "$rc" 0 "$out"
  assert_contains   "and dispatches develop"        "$out" 'DISPATCH  develop 0101'
done

# NOT AC8 AS WRITTEN. AC8 asks for exit 5 with no `--scope`, but with no `--scope` the gate site
# defers by 0174's rule and every develop dispatch exits 0, so that fixture cannot tell a bounce
# that takes the gate from one that skips it. This is the form that can (a scope with no live work
# left, where the gate fires); the correction is the author's (0234 *Notes & decisions*).
echo "0234 FR1 (AC8, proposed form) — a bounce re-dispatch takes the findings gate like any develop dispatch"
fx_develop; set_config 'findings_threshold: 2'
add_findings "$(printf -- '- 2026-11-01 — one.\n- 2026-11-02 — two.')"
seal
out="$(run_next --drive --completed verify:0101 --scope 0102)" && rc=0 || rc=$?
assert_rc           "exits 5 — the findings gate"   "$rc" 5 "$out"
assert_not_contains "and dispatches no develop"     "$out" 'DISPATCH  develop'

echo "0234 AC9 — a contract-wrong verify bounce outside the confirmed scope still escalates"
fx_queue; seal
out="$(run_next --drive --completed verify:0101 --bounces 0101=1)" && rc=0 || rc=$?
assert_rc           "no --scope: exits 4"           "$rc" 4 "$out"
assert_contains     "as the stale contract"         "$out" 'the contract is stale'
assert_not_contains "and dispatches no queue"       "$out" 'DISPATCH  queue'
add_row 0102 'Other scope work' develop ready ''; add_ticket 0102 develop ready '[]' '' b/two.md; seal
out="$(run_next --drive --completed verify:0101 --bounces 0101=1 --scope 0102)" && rc=0 || rc=$?
assert_rc           "--scope 0102 only: exits 4"    "$rc" 4 "$out"
assert_contains     "as the stale contract"         "$out" 'the contract is stale'
assert_not_contains "and dispatches no queue"       "$out" 'DISPATCH  queue'

echo "0234 AC13 — an in-scope contract-wrong verify bounce dispatches a queue repair"
fx_queue; seal
out="$(run_next --drive --completed verify:0101 --scope 0101)" && rc=0 || rc=$?
assert_rc           "exits 0"                       "$rc" 0 "$out"
assert_contains     "dispatches queue"              "$out" 'DISPATCH  queue 0101'
assert_not_contains "escalates nothing"             "$out" 'ESCALATE'
note="$(notes_before_dispatch "$out" | grep 'next: queue' || true)"
assert_contains     "a NOTE before it names the id"      "$note" '0101'
assert_contains     "the hand-off target"                "$note" 'next: queue'
assert_not_contains "no count against a bound (0249)"    "$note" ' of 2)'
assert_contains     "and the item"                       "$note" '.tickets/items/0101-'

echo "0249 AC5 (was 0234 AC14) — the queue repair past the old bound still dispatches"
fx_queue; set_config 'bounce_max: 1'; seal
out="$(run_next --drive --completed verify:0101 --scope 0101 --bounces 0101=3)" && rc=0 || rc=$?
assert_rc           "exits 0"                       "$rc" 0 "$out"
assert_contains     "dispatches queue"              "$out" 'DISPATCH  queue 0101'
assert_not_contains "and no ESCALATE line"          "$out" 'ESCALATE'

echo "0234 AC15 — after the repair, a queue completion at develop/ready routes as usual"
fx_develop; seal
out="$(run_next --drive --completed queue:0101 --scope 0101)" && rc=0 || rc=$?
assert_rc           "exits 0"                       "$rc" 0 "$out"
assert_contains     "dispatches develop"            "$out" 'DISPATCH  develop 0101'
assert_not_contains "escalates nothing"             "$out" 'ESCALATE'

echo "0234 AC16 — a repair left waiting or at next: queue is a person's; it never loops"
scaffold; add_row 0101 'A narrowing' queue waiting ''; add_ticket 0101 queue waiting '[]' '' a/one.md
append_section 0101 '## Waiting on

Narrow AC3 or drop the second fixture?'
seal
out="$(run_next --drive --completed queue:0101)" && rc=0 || rc=$?
assert_rc           "no --scope: exits 4"           "$rc" 4 "$out"
assert_contains     "as waiting on a person"        "$out" 'ESCALATE  0101 is waiting on a person'
assert_not_contains "dispatches nothing"            "$out" 'DISPATCH'
out="$(run_next --drive --completed queue:0101 --scope 0101)" && rc=0 || rc=$?
assert_rc           "--scope 0101: exits 4"         "$rc" 4 "$out"
assert_not_contains "dispatches nothing"            "$out" 'DISPATCH'
fx_queue; seal
out="$(run_next --drive --completed queue:0101 --scope 0101 --bounces 0101=1)" && rc=0 || rc=$?
assert_rc           "left at queue/ready: exits 4"  "$rc" 4 "$out"
assert_contains     "as the stale contract"         "$out" 'the contract is stale'
assert_not_contains "and dispatches no queue"       "$out" 'DISPATCH  queue'

echo "0234 AC18 — a design re-entry after verify dispatches design; develop -> queue is a repair"
fx_design; seal
out="$(run_next --drive --completed verify:0101 --scope 0101)" && rc=0 || rc=$?
assert_rc           "design after verify: exits 0"  "$rc" 0 "$out"
assert_contains     "dispatches design"             "$out" 'DISPATCH  design 0101'
assert_not_contains "escalates nothing"             "$out" 'ESCALATE'
fx_queue; seal
out="$(run_next --drive --completed develop:0101 --scope 0101)" && rc=0 || rc=$?
assert_rc           "queue after develop: exits 0"  "$rc" 0 "$out"
assert_contains     "dispatches queue"              "$out" 'DISPATCH  queue 0101'
note="$(notes_before_dispatch "$out" | grep 'next: queue' || true)"
assert_contains     "a NOTE before it names the id" "$note" '0101'

# --- 0234 AC29, AC30 — `--drive` dispatches no develop while a develop row is running ----------
# One develop session at a time (0234 FR29): every path that would print `DISPATCH  develop` waits
# (exit 6) while another develop row is held or in-progress; design and verify dispatch are not held.
# fx_running <with design 0103 above 0102?> — 0101 at develop / in-progress held by `aaaa`, 0102 at
# develop / ready. 0101's `touches:` is empty, so its scope is its `expects:` (x/held.md), which
# neither 0102 nor 0103 names.
fx_running() {
  scaffold
  add_row 0101 'A running develop' develop in-progress ''
  [ -z "$1" ] || add_row 0103 'A design question' design ready ''
  add_row 0102 'The next develop'  develop ready       ''
  add_ticket_held 0101 develop in-progress '[]' '' x/held.md '"aaaa"'
  add_ticket 0102 develop ready '[]' '' y/other.md
  [ -z "$1" ] || add_ticket 0103 design ready '[]' '' z/design.md
  seal
}

echo "0234 AC29 — --drive waits on a running develop row, and dispatches once it is done"
fx_running ""
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 6 — wait"                          "$rc" 6 "$out"
assert_contains     "a WAIT line names the running develop"   "$(first_line "$out" 'WAIT      ')" '0101'
assert_not_contains "and prints no DISPATCH  develop"         "$out" 'DISPATCH  develop'
sed -i.bak '/^| 0101 /d' "$FIX/.tickets/QUEUE.md" && rm -f "$FIX/.tickets/QUEUE.md.bak"
printf -- '---\nid: "0101"\ntitle: Fixture 0101\nnext:\nstatus: done\nblocked_by: []\nclaimed_by:\n---\n' \
  > "$FIX/.tickets/items/0101-fixture.md"
add_done 0101 'A running develop'
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "with 0101 done: exits 0"                 "$rc" 0 "$out"
assert_contains     "and dispatches develop 0102"             "$out" 'DISPATCH  develop 0102'

echo "0234 AC30 — a verify bounce waits too; a design row beside a running develop is dispatched"
fx_running ""
out="$(run_next --drive --completed verify:0102)" && rc=0 || rc=$?
assert_rc           "bounce from verify: exits 6"             "$rc" 6 "$out"
assert_not_contains "and prints no DISPATCH  develop"         "$out" 'DISPATCH  develop'
fx_running yes
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "design ranked above: exits 0"            "$rc" 0 "$out"
assert_contains     "and dispatches design 0103"              "$out" 'DISPATCH  design 0103'

# --- result -----------------------------------------------------------------------------------
# --- 0242 S1 — next reads the comma form, and holds an exclusive row back (FR14, FR20, FR23) ------
echo "0242 AC20 — a comma-separated scalar expects: is printed as its paths"
scaffold
add_row 0301 'Comma form' develop ready 0000
add_ticket_expects 0301 develop ready '[]' '' ' a.ts, b.ts'
out="$(run_next develop)"
assert_contains "EXPECTS names both paths" "$out" 'EXPECTS   a.ts b.ts'
assert_not_contains "is not read as unpredicted" "$out" 'EXPECTS   not predicted'

echo "0242 AC26 — an exclusive-claim row is not offered while another row is held"
scaffold
add_row 0302 'Rename everything' develop ready 0000
add_ticket_expects 0302 develop ready '[]' '' ' "*"'
add_row 0303 'Held elsewhere' verify in-progress 0000
add_ticket_held 0303 verify in-progress '[]' '' some/file.md '"cc33"'
add_row 0304 'Ordinary' develop ready 0000
add_ticket_expects 0304 develop ready '[]' '' ' other/file.md'
out="$(run_next develop)"
assert_not_contains "0302 is not printed as TAKE" "$out" 'TAKE      0302'
assert_contains "says why, naming the holder" "$out" 'SKIP      0302 | expects "*", an exclusive claim, and it waits until nothing else is held: 0303 [cc33]'
assert_contains "the walk carries on to the next clear row" "$out" 'TAKE      0304'

echo "0242 AC26 — and is offered once nothing else is held"
scaffold
add_row 0302 'Rename everything' develop ready 0000
add_ticket_expects 0302 develop ready '[]' '' ' "*"'
out="$(run_next develop)"
assert_contains "0302 is TAKE" "$out" 'TAKE      0302'

echo "0242 AC29 — --help names the collision test without an ordinal"
scaffold
out="$(run_next --help)"
assert_contains "names the file-scope test" "$out" 'held out on the file-scope test'
for ord in 'that third test' 'that fourth test' 'that second test' 'that first test'; do
  assert_not_contains "no ordinal: $ord" "$out" "$ord"
done

# --- 0242 S2 — a claim with no file scope, and bare ./next answering "what can I take?" (0066) ----
echo "0242 AC32 — a held verify row with no touches: says it holds no file scope"
scaffold
add_row 0401 'A free row' develop ready 0000
add_row 0402 'Held at verify' verify in-progress 0000
add_item_scope 0401 develop ready free/file.md '' ''
add_item_scope 0402 verify in-progress built/file.md '' '"aa11"'
seal
out="$(run_next develop)" && rc=0 || rc=$?
line="$(claimed_line "$out" 0402)"
assert_contains     "says the stage holds no file scope" "$line" 'verify holds no file scope'
assert_not_contains "not the undeclared wording"         "$line" 'none declared'
assert_not_contains "and not told to assume it held"     "$line" 'assume held, ask'
out="$(run_next)" && rc=0 || rc=$?
assert_contains     "bare ./next says the same"          "$(claimed_line "$out" 0402)" 'verify holds no file scope'

echo "0242 AC32 — a held develop row with no touches: still reads as undeclared"
scaffold
add_row 0403 'Held at develop' develop in-progress 0000
add_item_scope 0403 develop in-progress guessed/file.md '' '"aa11"'
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_contains     "keeps the undeclared wording"       "$(claimed_line "$out" 0403)" 'assume held, ask'
assert_not_contains "and not the no-scope wording"       "$(claimed_line "$out" 0403)" 'holds no file scope'

echo "0242 AC34/AC40 — a waiting row 1 names its question, and the takeable row is printed beside it"
scaffold
add_row 0411 'Waiting on a person' develop waiting 0000
add_row 0412 'Takeable underneath' develop ready 0000
add_ticket 0411 develop waiting '[]' '' a/one.md
append_section 0411 '## Waiting on

Does the author want the long form or the short one?'
add_ticket 0412 develop ready '[]' '' b/two.md
seal
out="$(run_next)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "ROW 1 says it is not takeable, with the question" "$out" 'ROW 1:     0411 | Waiting on a person | develop | waiting — not takeable: waiting on: Does the author want the long form or the short one?'
assert_contains "and the topmost takeable row is printed, marked" "$out" 'TAKEABLE:  0412 | Takeable underneath | develop | ready'

echo "0242 AC40 — a blocked row 1 names the blocker's id"
scaffold
add_row 0421 'Blocked on top' develop blocked 0000
add_row 0422 'Takeable underneath' verify ready 0000
add_row 0423 'The open blocker' develop waiting 0000
add_ticket 0421 develop blocked '["0423"]' '' a/one.md
add_ticket 0422 verify ready '[]' '' b/two.md
add_ticket 0423 develop waiting '[]' '' c/three.md
seal
out="$(run_next)" && rc=0 || rc=$?
assert_contains "ROW 1 names the blocking id" "$out" 'ROW 1:     0421 | Blocked on top | develop | blocked — not takeable: blocked by 0423'
assert_contains "the takeable row is the verify one" "$out" 'TAKEABLE:  0422 | Takeable underneath | verify | ready'

echo "0242 AC40 — a held row 1 names its holder"
scaffold
add_row 0431 'Held on top' develop in-progress 0000
add_row 0432 'Takeable underneath' develop ready 0000
add_ticket_held 0431 develop in-progress '[]' '' a/one.md '"dd44"'
add_ticket 0432 develop ready '[]' '' b/two.md
seal
out="$(run_next)" && rc=0 || rc=$?
assert_contains "ROW 1 names the holder" "$out" 'ROW 1:     0431 | Held on top | develop | in-progress — not takeable: held by [dd44]'
assert_contains "the takeable row is printed" "$out" 'TAKEABLE:  0432 | Takeable underneath | develop | ready'

echo "0242 AC34 — nothing takeable anywhere says so"
scaffold
add_row 0441 'Waiting on a person' develop waiting 0000
add_ticket 0441 develop waiting '[]' '' a/one.md
seal
out="$(run_next)" && rc=0 || rc=$?
assert_contains "names the absence" "$out" 'TAKEABLE:  none — no row is takeable at any stage'

echo "0242 AC35 — a takeable row 1 is printed once, unmarked"
scaffold
add_row 0451 'Takeable on top' develop ready 0000
add_row 0452 'Also takeable' develop ready 0000
add_ticket 0451 develop ready '[]' '' a/one.md
add_ticket 0452 develop ready '[]' '' b/two.md
seal
out="$(run_next)" && rc=0 || rc=$?
assert_eq           "ROW 1 is the row, unchanged" "$(printf '%s\n' "$out" | grep '^ROW 1:')" 'ROW 1:     0451 | Takeable on top | develop | ready'
assert_not_contains "no TAKEABLE line repeats it" "$out" 'TAKEABLE:'
assert_not_contains "and ROW 1 is not marked"     "$out" 'not takeable'

# --- 0242 S3 (was 0229, 0230, 0227) ------------------------------------------------------------

# $1 id, $2 a closed status, $3 the claimed_by value written verbatim — an item with no QUEUE.md
# row, which is the shape every closed ticket takes once `close` drops its row.
add_closed_item() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next:
status: $2
qa_level: unit
size: s
blocked_by: []
expects:
  - some/file.md  # new
claimed_by: $3
claimed_at:
touches:
---

## Problem
ITEM
}

for closed in done withdrawn rejected; do
  echo "0242 AC41/AC42 — a $closed item still carrying a token is drift"
  scaffold
  add_row 0501 'An agreeing open row' develop ready 0000
  add_ticket 0501 develop ready '[]' '' a/one.md
  add_closed_item 0502 "$closed" '"ab12"'
  seal
  out="$(run_next --drift)" && rc=0 || rc=$?
  assert_rc_nonzero "exits non-zero"            "$rc" "$out"
  assert_eq         "one DRIFT line"            "$(printf '%s\n' "$out" | grep -c '^DRIFT')" 1
  assert_contains   "names id, status, token"   "$(printf '%s\n' "$out" | grep '^DRIFT')" \
    "DRIFT     0502 | status $closed, item claimed_by: ab12 — a closed item keeps its token; clear claimed_by:"
done

echo "0242 AC43 — a done item with an empty claimed_by: is not drift"
scaffold
add_row 0511 'An agreeing open row' develop ready 0000
add_ticket 0511 develop ready '[]' '' a/one.md
add_closed_item 0512 done ''
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc           "exits 0"          "$rc" 0 "$out"
assert_not_contains "no DRIFT line"    "$out" 'DRIFT'

echo "0242 FR32 — an open item's token is judged exactly as before"
scaffold
add_row 0521 'Held and saying so' develop in-progress 0000
add_ticket_held 0521 develop in-progress '[]' '' a/one.md '"cd34"'
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc           "a held open row is not drift" "$rc" 0 "$out"

echo "0242 AC44 — --help's --drift line names a closed item keeping a token"
scaffold
seal
out="$(run_next --help)" && rc=0 || rc=$?
assert_contains "names the class" "$(printf '%s\n' "$out" | awk '/\.\/next --drift/ { on = 1 } on && /\.\/next --ac-digest/ { exit } on')" \
  'a closed item keeping a token'

echo "0242 AC45 — an empty queue says so on ROW 1"
scaffold
seal
out="$(run_next)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "ROW 1 reads none" "$(printf '%s\n' "$out" | grep '^ROW 1:')" 'ROW 1:     none — the queue holds no rows'

echo "0242 AC46 — a one-row queue prints the row unchanged"
scaffold
add_row 0001 'Fixture row' develop ready ''
add_ticket 0001 develop ready '[]' '' a/one.md
seal
out="$(run_next)" && rc=0 || rc=$?
assert_eq "ROW 1 is the row" "$(printf '%s\n' "$out" | grep '^ROW 1:')" 'ROW 1:     0001 | Fixture row | develop | ready'

# FR40's buffer: a preamble whose fenced example matches the by-hand reader regex
# `^- (\*\*)?20[0-9]{2}-`, the rule, and two entries, one of them [->NNNN]-marked. Line numbers are
# fixed by construction: the example is line 6, the entries lines 11 and 13.
fr40_findings() {
  {
    printf '# Findings\n\nAn entry looks like this:\n\n```\n'
    printf -- '- 2026-09-05 [->0060] — **what happened.** why it matters.\n'
    printf '```\n\n---\n\n'
    printf -- '- 2026-11-01 — **a first entry.** why it matters.\n'
    printf '  its continuation line.\n'
    printf -- '- 2026-11-02 [->0242] — **a second entry, handed over.** why it matters.\n'
    [ -z "${1:-}" ] || printf '%s\n' "$1"
  } > "$FIX/.tickets/FINDINGS.md"
}

echo "0242 AC47/AC48 — --findings-list lists the two entries, never the preamble's example, and agrees with --findings"
scaffold
fr40_findings
seal
list="$(run_next --findings-list)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$list"
assert_eq "exactly two lines" "$(printf '%s\n' "$list" | grep -c .)" 2
assert_contains "the first entry, by line number"  "$list" 'FINDINGS.md:11  - 2026-11-01 — **a first entry.** why it matters.'
assert_contains "the second entry, by line number" "$list" 'FINDINGS.md:13  - 2026-11-02 [->0242] — **a second entry, handed over.** why it matters.'
assert_not_contains "not the fenced example"       "$list" ':6  '
assert_not_contains "nor any continuation line"    "$list" 'continuation'
count="$(run_next --findings | awk '/^FINDINGS/ { print $2; exit }')"
assert_eq "the count equals the listing's line count" "$count" "$(printf '%s\n' "$list" | grep -c .)"

echo "0242 AC49 — a body line with no date is listed as MALFORMED, with its line number"
scaffold
fr40_findings '- a bullet with no date at all.'
seal
list="$(run_next --findings-list)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero, as --findings does" "$rc" "$list"
assert_contains "listed, marked, numbered" "$list" 'MALFORMED '
assert_contains "at line 14"               "$(printf '%s\n' "$list" | grep '^MALFORMED')" 'FINDINGS.md:14  - a bullet with no date at all.'
assert_eq "and the two entries still listed" "$(printf '%s\n' "$list" | grep -v '^MALFORMED' | grep -c 'FINDINGS.md:')" 2

echo "0242 FR36 — --findings-list reads the tools buffer --findings counts"
scaffold
fr40_findings
TOOLS_FIX="$(mktemp -d)"
mkdir -p "$TOOLS_FIX/.tickets"
printf '# Findings\n\n---\n\n- 2026-11-03 — a tools entry.\n' > "$TOOLS_FIX/.tickets/FINDINGS.md"
printf 'project: Fixture\ntools:\n  path: %s\n' "$TOOLS_FIX" > "$FIX/.tickets/config.yml"
seal
list="$(run_next --findings-list)" && rc=0 || rc=$?
assert_eq "three lines, both buffers" "$(printf '%s\n' "$list" | grep -c .)" 3
assert_contains "the tools entry, by its own path" "$list" "$TOOLS_FIX/.tickets/FINDINGS.md:5  - 2026-11-03 — a tools entry."
rm -rf "$TOOLS_FIX"

echo "a carried entry, worked out and waiting for a push to another repo, is counted apart from the gate's number"
printf '# Findings\n\n---\n\n- 2026-11-01 — [for tools] **Lead.** Text. **Exact change (retro):** edit.\n- 2026-11-02 — [for tools] not worked out yet.\n- 2026-11-03 — a local entry that says **Exact change** and names no repo.\n' > "$FIX/.tickets/FINDINGS.md"
mkdir -p "$TOOLS_FIX/.tickets"
printf '# Findings\n\n---\n' > "$TOOLS_FIX/.tickets/FINDINGS.md"
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 0"                                  "$rc" 0
assert_contains "the gate counts the other two"            "$out" 'FINDINGS  2 entries'
assert_contains "and the carried one is named beside them" "$out" 'and 1 carried, not counted'
assert_contains "the age limit does not date from it"      "$out" 'oldest entry 2026-11-02'
assert_contains "and the listing still shows it"           "$(run_next --findings-list)" '2026-11-01'
rm -rf "$TOOLS_FIX"

echo "0242 FR36 — --help documents --findings-list"
scaffold
seal
out="$(run_next --help)" && rc=0 || rc=$?
assert_contains "in the usage line" "$(printf '%s\n' "$out" | head -1)" '--findings-list'
assert_contains "and described"     "$out" './next --findings-list'

# --- 0242 S15 (0155) — an expects: path that exists nowhere is drift unless it is marked new -----
# `add_ticket_expects` marks every entry `# new` (FR64), so these cases write the list verbatim.
# $1 id, $2 status, $3 the expects block body — a leading newline then `  - ` entries, as written.
add_ticket_raw() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: develop
status: $2
qa_level: unit
size: s
parent: ""
blocked_by: []
expects:$3
claimed_by:
claimed_at:
touches:
---

## Problem
ITEM
}
EXP_FIX='correct the path, or mark it '"'"'# new'"'"' if this ticket creates it'

echo "0242 AC28 — an open row expecting a path that exists nowhere is reported, and --drift exits 1"
scaffold
add_row 0401 'Names a ghost' develop ready 0000
add_ticket_raw 0401 ready '
  - ghost/file.md'
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc "exits 1" "$rc" 1 "$out"
assert_contains "names the id and the path, in FR61's form" "$out" \
  "DRIFT     0401 | expects: ghost/file.md exists nowhere — $EXP_FIX"
AC28_DRIFT="$(printf '%s\n' "$out" | grep '^DRIFT     0401 | expects:' || true)"

echo "0242 AC83 — --drive exits 4 on the class and prints the same line --drift prints"
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 4 — escalate" "$rc" 4 "$out"
assert_contains "prints --drift's expects: line" "$out" "$AC28_DRIFT"
out="$(run_next --help)" && rc=0 || rc=$?
assert_contains "the --drift usage text names the class" "$out" "an expects: path that exists nowhere and is not marked '# new'"

echo "0242 AC81 — '# new' and '# new — …' exempt an entry; '# renewed' and '# not new' do not"
scaffold
add_row 0411 'Marked new' develop ready 0000
add_ticket_raw 0411 ready '
  - made/here.md  # new'
add_row 0412 'Marked new, with a reason' develop ready 0000
add_ticket_raw 0412 ready '
  - made/there.md  # new — created by S8'
add_row 0413 'Renewed' develop ready 0000
add_ticket_raw 0413 ready '
  - old/thing.md  # renewed'
add_row 0414 'Not new' develop ready 0000
add_ticket_raw 0414 ready '
  - old/other.md  # not new'
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_not_contains "# new exempts the entry"            "$out" 'DRIFT     0411'
assert_not_contains "# new — created by S8 exempts it"   "$out" 'DRIFT     0412'
assert_contains "# renewed is printed"                   "$out" 'DRIFT     0413 | expects: old/thing.md exists nowhere'
assert_contains "# not new is printed"                   "$out" 'DRIFT     0414 | expects: old/other.md exists nowhere'

echo "0242 AC82 — an existing path and a matching glob are present, a matching-nothing glob is not, a DONE row is never checked"
scaffold
mkdir -p "$FIX/real"
: > "$FIX/real/there.md"
: > "$FIX/real/one.sh"
add_row 0421 'Existing path' develop ready 0000
add_ticket_raw 0421 ready '
  - real/there.md'
add_row 0422 'Glob matching one' develop ready 0000
add_ticket_raw 0422 ready '
  - real/*.sh'
add_row 0423 'Glob matching none' develop ready 0000
add_ticket_raw 0423 ready '
  - real/*.py'
add_ticket_raw 0424 done '
  - long/gone.md'
add_done 0424
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_eq "only the glob matching none is reported, in FR61's form" \
  "$(printf '%s\n' "$out" | grep '| expects:' || true)" \
  "DRIFT     0423 | expects: real/*.py exists nowhere — $EXP_FIX"

echo "0242 FR61 — a held row is checked too: expects: is queue's prediction whoever holds the row"
scaffold
add_row 0431 'Held, ghost path' develop in-progress 0000
add_ticket_held 0431 develop in-progress '[]' '' ghost/held.md '"dd44"'
sed_i 's|^  - ghost/held.md  # new$|  - ghost/held.md|' "$FIX/.tickets/items/0431-fixture.md"
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_contains "the held row's path is reported" "$out" 'DRIFT     0431 | expects: ghost/held.md exists nowhere'

# 0242 S13 (0236 FR72): a design pass whose decision changes another item hands its own item to
# `next: queue` (FR68), and `--drive` dispatches that queue pass in scope rather than escalating it
# as a stale contract. Same count, same bound, same findings gate as the verify/develop arm.
fx_s13() { scaffold; add_row 0001 'A decision with sibling consequences' queue ready ''; add_ticket 0001 queue ready '[]' '' a/one.md; }

echo "0242 AC86 — an in-scope design -> queue hand-off dispatches queue"
fx_s13; seal
out="$(run_next --drive --scope 0001 --completed design:0001)" && rc=0 || rc=$?
assert_rc           "exits 0"                       "$rc" 0 "$out"
assert_contains     "dispatches queue"              "$out" 'DISPATCH  queue 0001'
assert_not_contains "escalates nothing"             "$out" 'ESCALATE'
note="$(notes_before_dispatch "$out" | grep 'next: queue' || true)"
assert_contains     "a NOTE before it names design" "$note" 'from design'
assert_contains     "and the id"                    "$note" '0001'

echo "0249 AC3 (was 0242 AC87's past-bound case) — an in-scope design -> queue hand-off past the old bound dispatches queue"
fx_s13; set_config 'bounce_max: 2'; seal
out="$(run_next --drive --scope 0001 --completed design:0001 --bounces 0001=3)" && rc=0 || rc=$?
assert_rc           "exits 0"                       "$rc" 0 "$out"
assert_contains     "dispatches queue"              "$out" 'DISPATCH  queue 0001'
assert_not_contains "and no ESCALATE line"          "$out" 'ESCALATE'

echo "0242 AC87 / 0249 AC3 — out of scope, with no --scope, or after queue: it still escalates"
fx_s13; seal
add_row 0002 'Other scope work' develop ready ''; add_ticket 0002 develop ready '[]' '' b/two.md; seal
out="$(run_next --drive --scope 0002 --completed design:0001)" && rc=0 || rc=$?
assert_rc           "out of scope: exits 4"         "$rc" 4 "$out"
assert_contains     "as the stale contract"         "$out" 'the contract is stale'
assert_not_contains "and dispatches no queue"       "$out" 'DISPATCH  queue'
out="$(run_next --drive --completed design:0001)" && rc=0 || rc=$?
assert_rc           "no --scope: exits 4"           "$rc" 4 "$out"
assert_not_contains "and dispatches no queue"       "$out" 'DISPATCH  queue'
out="$(run_next --drive --scope 0001 --completed queue:0001)" && rc=0 || rc=$?
assert_rc           "after queue: exits 4"          "$rc" 4 "$out"
assert_contains     "as the stale contract"         "$out" 'the contract is stale'
assert_not_contains "and dispatches no queue"       "$out" 'DISPATCH  queue'
out="$(run_next --drive --scope 0001 --completed prototype:0001)" && rc=0 || rc=$?
assert_rc           "after any other stage: exits 4" "$rc" 4 "$out"
assert_not_contains "and dispatches no queue"       "$out" 'DISPATCH  queue'

echo "0242 AC91 — the --drive usage names design's hand-off to queue"
out="$(run_next --help)" && rc=0 || rc=$?
assert_contains     "names design beside verify and develop" "$out" 'a verify, develop or design sent to next: queue'

# --- 0243 S1: an outcome's slices are child tickets, and only outcomes are ranked ----------------
# $1 id, $2 next, $3 status, $4 parent (empty for none)
add_child() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Slice $1
next: $2
status: $3
qa_level: unit
size: s
parent: ${4:+"$4"}
blocked_by: []
expects:
  - some/file.md  # new
claimed_by:
claimed_at:
touches:
---

## Acceptance criteria

- [ ] AC1 — slice $1 holds
ITEM
}
# The AC7 fixture: outcome 0010 ranked above an unsliced 0020, slices 0011 (develop) and 0012 (design).
epic_fixture() {
  scaffold
  add_row 0010 "Outcome" develop ready ""
  add_row 0020 "Plain" develop ready ""
  cat > "$FIX/.tickets/items/0010-fixture.md" <<'ITEM'
---
id: "0010"
title: Outcome
next:
status: active
parent:
blocked_by: []
claimed_by:
---

## Outcome

The whole of it.

## Progress

- [ ] S1 — 0011 — the first slice
- [ ] S2 — 0012 — the second slice
ITEM
  add_child 0011 develop ready 0010
  add_child 0012 design ready 0010
  add_item 0020 ready '[]'
}

echo "0243 AC7 — an outcome is taken through its first takeable child, at the stage asked"
epic_fixture
seal
out="$(run_next)"
assert_contains     "bare ./next offers the first open child" "$out" 'TAKEABLE:  0011 | Slice 0011 | develop | ready'
assert_not_contains "and never the outcome itself" "$out" 'TAKEABLE:  0010'
assert_contains     "row 1 says the outcome is taken through its slices" "$out" '0010 | Outcome | develop | ready — not takeable: an outcome, taken through its slices'
out="$(run_next develop)"
assert_contains     "./next develop takes 0011" "$out" 'TAKE      0011 | Slice 0011 |'
assert_not_contains "not the outcome" "$out" 'TAKE      0010'
out="$(run_next design)"
assert_contains     "./next design takes 0012, under a row whose Next reads develop" "$out" 'TAKE      0012 | Slice 0012 |'
add_child 0011 develop in-progress 0010
sed_i 's/^claimed_by:$/claimed_by: aa11/' "$FIX/.tickets/items/0011-fixture.md"
seal
out="$(run_next develop)"
assert_contains     "a held child is skipped, and the next ranked outcome taken" "$out" 'TAKE      0020 |'
assert_contains     "and the held child shows among the claimed files" "$out" '  0011 [aa11]'

echo "0243 AC8 — --drift reports an epic's family out of shape, and nothing on a well-formed one"
epic_fixture
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc           "a well-formed epic is no drift" "$rc" 0 "$out"
assert_not_contains "nothing about 0010-0012" "$out" 'DRIFT'
add_child 0013 develop ready 0010
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc_nonzero   "an unlisted child exits non-zero" "$rc" "$out"
assert_contains     "and is named" "$out" 'DRIFT     0013 | parent: 0010, whose Progress does not list it'
epic_fixture
add_row 0012 "Slice 0012" design ready ""
add_child 0014 develop ready 0011
sed_i 's/^- \[ \] S2 — 0012 — the second slice$/&\
- [ ] S3 — 0015 — a slice with no file/' "$FIX/.tickets/items/0010-fixture.md"
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc_nonzero   "a malformed family exits non-zero" "$rc" "$out"
assert_contains     "a child holding a row" "$out" 'DRIFT     0012 | a slice of 0010 holds a QUEUE.md row'
assert_contains     "a third level" "$out" 'DRIFT     0014 | a third level: parent 0011 has parent 0010'
assert_contains     "a listed id with no item" "$out" 'DRIFT     0010 | Progress lists 0015, and items/0015-*.md resolves to nothing'
epic_fixture
add_child 0012 design ready 0099
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_contains     "a listed id naming another parent" "$out" 'DRIFT     0010 | Progress lists 0012, whose parent: is 0099'
epic_fixture
add_child 0011 verify ready 0010
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_contains     "the row caches the first open child's stage (FR15)" "$out" 'DRIFT     0010 | row Next develop, item next: verify'
scaffold
add_row 0030 "Legacy project child" develop ready 0031
add_item 0030 ready '[]'
sed_i 's/^blocked_by:/parent: "0031"\
blocked_by:/' "$FIX/.tickets/items/0030-fixture.md"
add_child 0031 develop ready 0032
add_child 0032 develop ready ""
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_not_contains "a legacy parent: tree with no epic in it is left alone" "$out" 'third level'

# --- 0243 S3: one build leg per outcome, and --drive per child in slice order -----------------
# $1 0011's next:, $2 its status, $3 0012's next:, $4 its status. The row shows 0011's (FR15), and
# 0012 names another file, so a design on it never collides with 0011's develop (0188).
s3_fixture() {
  epic_fixture
  add_child 0011 "$1" "$2" 0010
  add_child 0012 "$3" "$4" 0010
  sed_i 's#^  - some/file.md  \# new$#  - other/file.md  \# new#' "$FIX/.tickets/items/0012-fixture.md"
  sed_i "s/^| 0010 | Outcome | develop | ready |/| 0010 | Outcome | $1 | $2 |/" "$FIX/.tickets/QUEUE.md"
}
s3_hold() { sed_i "s/^claimed_by:\$/claimed_by: $2/" "$FIX/.tickets/items/$1-fixture.md"; }
s3_done() {
  sed_i 's/^status: .*/status: done/; s/^next: .*/next:/' "$FIX/.tickets/items/$1-fixture.md"
  sed_i "s/^- \[ \] \(S[0-9]* — $1 —\)/- [x] \1/" "$FIX/.tickets/items/0010-fixture.md"
  add_done "$1"
}

echo "0243 AC13 — one build leg per outcome: a later slice waits while an earlier one is at verify"
s3_fixture verify ready develop ready
seal
out="$(run_next develop)"
assert_not_contains "./next develop does not offer 0012"            "$out" 'TAKE      0012'
assert_contains     "and says which slice holds the lane"           "$out" 'SKIP      0012 | one build leg per outcome, and 0011 holds it'
assert_contains     "the next ranked outcome is offered instead"   "$out" 'TAKE      0020'
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_not_contains "--drive --propose dispatches no develop of 0012" "$out" 'develop 0012'
assert_not_contains "and names 0012 in no proposed gate"            "$out" 'TICKET    0012'
assert_contains     "it dispatches the leg already open: verify 0011" "$out" 'DISPATCH  verify 0011'
s3_fixture verify in-progress develop ready
s3_hold 0011 aa11
seal
out="$(run_next develop)"
assert_not_contains "nor while 0011 is held at verify"             "$out" 'TAKE      0012'
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_not_contains "and --drive keeps 0012 out of the gate"       "$out" 'develop 0012'
sed_i 's#^  - other/file.md  \# new$#  - some/file.md  \# new#' "$FIX/.tickets/items/0012-fixture.md"
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_contains     "a gate formed for another outcome leaves 0012 out, though they share a file" "$out" 'DISPATCH  develop 0020'
assert_not_contains "and 0012 does not join it"                     "$out" 'DISPATCH  develop 0020 0012'
s3_fixture develop ready develop in-progress
s3_hold 0012 bb12
sed_i 's/^| 0010 | Outcome | develop | ready |/| 0010 | Outcome | develop | ready |/' "$FIX/.tickets/QUEUE.md"
seal
out="$(run_next develop)"
assert_not_contains "a held later slice holds the lane against an earlier one" "$out" 'TAKE      0011'
s3_fixture develop ready develop ready
seal
out="$(run_next develop)"
assert_contains     "of two ready build slices, the first is takeable" "$out" 'TAKE      0011'
s3_fixture design ready develop ready
seal
out="$(run_next develop)"
assert_contains     "with 0011 at design, 0012 is offered"          "$out" 'TAKE      0012'
s3_fixture queue ready develop ready
seal
out="$(run_next develop)"
assert_contains     "with 0011 at queue, 0012 is offered"           "$out" 'TAKE      0012'
s3_fixture verify ready develop ready
s3_done 0011
sed_i 's/^| 0010 | Outcome | verify | ready |/| 0010 | Outcome | develop | ready |/' "$FIX/.tickets/QUEUE.md"
seal
out="$(run_next develop)"
assert_contains     "with 0011 done, 0012 is offered"               "$out" 'TAKE      0012'
s3_fixture develop waiting develop ready
seal
out="$(run_next develop)"
assert_contains     "a waiting build slice holds no lane (FR6)"     "$out" 'TAKE      0012'
s3_fixture verify ready develop ready
seal
out="$(run_next)"
assert_not_contains "bare ./next does not offer 0012 as takeable"   "$out" 'TAKEABLE:  0012'

echo "0243 AC2 — --drive dispatches design on a sibling beside a running develop leg"
s3_fixture develop in-progress design ready
s3_hold 0011 aa11
seal
out="$(run_next --drive --started 0011)" && rc=0 || rc=$?
assert_rc           "exits 0 — a dispatch"                          "$rc" 0 "$out"
assert_contains     "design on 0012, not a wait on 0011"            "$out" 'DISPATCH  design 0012'
assert_not_contains "and never the epic by its own id"              "$out" 'DISPATCH  design 0010'
out="$(run_next --drive --started 0011 --scope 0010)" && rc=0 || rc=$?
assert_contains     "a scope naming the outcome brings its slices"  "$out" 'DISPATCH  design 0012'

echo "0243 AC5 — verify passing a slice leads straight to design on the next, with no develop between"
s3_fixture verify ready design ready
s3_done 0011
sed_i 's/^| 0010 | Outcome | verify | ready |/| 0010 | Outcome | design | ready |/' "$FIX/.tickets/QUEUE.md"
seal
out="$(run_next --drive --completed verify:0011)" && rc=0 || rc=$?
assert_rc           "exits 0 — a dispatch"                          "$rc" 0 "$out"
assert_contains     "the next dispatch is design on 0012"           "$out" 'DISPATCH  design 0012'
assert_not_contains "with no develop session between"               "$out" 'DISPATCH  develop'

echo "0243 FR24 — a slice handed from develop to verify dispatches verify on that slice"
s3_fixture verify ready design ready
seal
out="$(run_next --drive --completed develop:0011)" && rc=0 || rc=$?
assert_contains     "verify 0011, by the slice's own next:"         "$out" 'DISPATCH  verify 0011'

echo "0243 FR6 — in --drive a waiting slice parks no sibling, and the run stops on it only when nothing else goes"
s3_fixture design waiting develop ready
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_contains     "develop 0012 is dispatched past the waiting 0011" "$out" 'DISPATCH  develop 0012'
s3_fixture design waiting design waiting
sed_i '/^| 0020 |/d' "$FIX/.tickets/QUEUE.md"; rm "$FIX/.tickets/items/0020-fixture.md"
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "with nothing else, the waiting slice is escalated" "$rc" 4 "$out"
assert_contains     "naming it"                                     "$out" 'ESCALATE  0011 is waiting on a person'

echo "0252 AC1 — --scope steps over an out-of-scope develop row above the in-scope one"
scaffold
add_row 0001 'Outside the scope' develop ready ''
add_row 0002 'In the scope'      develop ready ''
add_ticket 0001 develop ready '[]' '' own/one.md
add_ticket 0002 develop ready '[]' '' own/two.md
seal
out="$(run_next --drive --scope 0002)" && rc=0 || rc=$?
assert_rc           "exits 0"                                       "$rc" 0 "$out"
assert_contains     "a NOTE steps over 0001 as outside the scope"   "$(first_line "$out" 'NOTE      0001')" 'outside the confirmed scope'
assert_contains     "and dispatches develop 0002"                   "$out" 'DISPATCH  develop 0002'
assert_not_contains "never develop 0001"                            "$out" 'DISPATCH  develop 0001'

echo "0252 AC5 — with no --scope, AC1's fixture dispatches develop 0001 as before"
out="$(run_next --drive)" && rc=0 || rc=$?
assert_contains     "DISPATCH  develop 0001"                        "$out" 'DISPATCH  develop 0001'
assert_not_contains "with no NOTE about scope"                      "$out" 'outside the confirmed scope'

echo "0252 AC2 — --scope steps over an out-of-scope verify row above the in-scope develop row"
scaffold
add_row 0001 'Outside the scope' verify  ready ''
add_row 0002 'In the scope'      develop ready ''
add_ticket 0001 verify  ready '[]' '' own/one.md
add_ticket 0002 develop ready '[]' '' own/two.md
seal
out="$(run_next --drive --scope 0002)" && rc=0 || rc=$?
assert_rc           "exits 0"                                       "$rc" 0 "$out"
assert_contains     "a NOTE steps over 0001 as outside the scope"   "$(first_line "$out" 'NOTE      0001')" 'outside the confirmed scope'
assert_contains     "and dispatches develop 0002"                   "$out" 'DISPATCH  develop 0002'
assert_not_contains "and no verify dispatch"                        "$out" 'DISPATCH  verify'

echo "0252 AC6 — a started out-of-scope verify row is still finished before start"
out="$(run_next --drive --started 0001 --scope 0002)" && rc=0 || rc=$?
assert_rc           "exits 0"                                       "$rc" 0 "$out"
assert_contains     "DISPATCH  verify 0001"                         "$out" 'DISPATCH  verify 0001'
assert_not_contains "and no develop gate first"                     "$out" 'DISPATCH  develop'
# With no in-scope row left to reach the develop arm, the verify arm itself must finish it.
scaffold
add_row 0001 'Outside the scope, started' verify ready ''
add_ticket 0001 verify ready '[]' '' own/one.md
seal
out="$(run_next --drive --started 0001 --scope 0002)" && rc=0 || rc=$?
assert_rc           "alone, it exits 0"                             "$rc" 0 "$out"
assert_contains     "alone, DISPATCH  verify 0001"                  "$out" 'DISPATCH  verify 0001'
# Ranked below an in-scope develop row, it is finished through started_verify, ahead of the gate.
scaffold
add_row 0002 'In the scope'               develop ready ''
add_row 0001 'Outside the scope, started' verify  ready ''
add_ticket 0002 develop ready '[]' '' own/two.md
add_ticket 0001 verify  ready '[]' '' own/one.md
seal
out="$(run_next --drive --started 0001 --scope 0002)" && rc=0 || rc=$?
assert_contains     "below the gate, DISPATCH  verify 0001"         "$out" 'DISPATCH  verify 0001'
assert_not_contains "below the gate, no develop gate first"         "$out" 'DISPATCH  develop'

echo "0252 AC3 — given --scope, an out-of-scope row sharing a file is left out of the gate"
scaffold
add_row 0001 'In the scope'      develop ready ''
add_row 0002 'Shares the file'   develop ready ''
add_ticket 0001 develop ready '[]' '' own/shared.md
add_ticket 0002 develop ready '[]' '' own/shared.md
seal
out="$(run_next --drive --scope 0001)" && rc=0 || rc=$?
assert_rc           "exits 0"                                       "$rc" 0 "$out"
assert_eq           "the gate is 0001 alone"                        "$(first_line "$out" 'DISPATCH  develop')" 'DISPATCH  develop 0001'

echo "0252 AC5 — with no --scope, AC3's fixture gates both rows as before"
out="$(run_next --drive)" && rc=0 || rc=$?
assert_eq           "the gate is 0001 and 0002"                     "$(first_line "$out" 'DISPATCH  develop')" 'DISPATCH  develop 0001 0002'

echo "0252 AC4 — a scope with nothing left ends the walk rather than dispatching an out-of-scope row"
scaffold
add_row 0001 'Outside the scope' develop ready ''
add_ticket 0001 develop ready '[]' '' own/one.md
seal
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc           "below the threshold it exits 3"                "$rc" 3 "$out"
assert_contains     "COMPLETE"                                      "$out" 'COMPLETE'
assert_not_contains "with no DISPATCH"                              "$out" 'DISPATCH'
set_threshold 1
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
seal
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc           "at the threshold it exits 5"                   "$rc" 5 "$out"
assert_not_contains "and no develop dispatch"                       "$out" 'DISPATCH  develop'

# --- 0256 S4 (FR15) — a child's split request routes to queue, and its pieces join the run ------
# A sprint's `--scope` names the outcome only. The route under test is the existing re-entry plus the
# `--scope` loop's epic expansion: a child handed from develop to `next: queue` (a `split requested:`
# line) is dispatched to queue, and a sibling the split mints under the epic, after the scope was
# named, is dispatched on a later `--drive`. 0020 is a ranked row outside the scope.
# split_epic <0011 next> <0011 status> <Progress lines> — epic 0010, its row showing 0011's stage.
split_epic() {
  scaffold
  add_row 0010 "Outcome" "$1" "$2" ""
  add_row 0020 "Plain" develop ready ""
  cat > "$FIX/.tickets/items/0010-fixture.md" <<ITEM
---
id: "0010"
title: Outcome
next:
status: active
parent:
blocked_by: []
claimed_by:
---

## Outcome

The whole of it.

## Progress

$3
ITEM
  add_child 0011 "$1" "$2" 0010
  add_item 0020 ready '[]'
}

echo "0256 AC12 — a child handed from develop to next: queue, scoped only by its epic, is dispatched to queue"
split_epic queue ready '- [ ] S1 — 0011 — the slice that asked to be split'
seal
out="$(run_next --drive --scope 0010 --completed develop:0011)" && rc=0 || rc=$?
assert_rc           "exits 0 — a dispatch"                          "$rc" 0 "$out"
assert_contains     "queue on the child"                            "$out" 'DISPATCH  queue 0011'
assert_not_contains "and no escalation"                             "$out" 'ESCALATE'

echo "0256 AC13 — a sibling minted under the epic after the scope was named is dispatched"
split_epic queue ready '- [x] S1 — 0011 — the kept slice
- [ ] S2 — 0012 — the split-off slice'
sed_i 's/^status: .*/status: done/; s/^next: .*/next:/' "$FIX/.tickets/items/0011-fixture.md"
add_done 0011
add_child 0012 develop ready 0010
sed_i 's/^| 0010 | Outcome | queue | ready |/| 0010 | Outcome | develop | ready |/' "$FIX/.tickets/QUEUE.md"
seal
out="$(run_next --drive --scope 0010)" && rc=0 || rc=$?
assert_rc           "exits 0 — a dispatch"                          "$rc" 0 "$out"
assert_contains     "develop on the new sibling"                    "$out" 'DISPATCH  develop 0012'
assert_not_contains "and not the out-of-scope row"                  "$out" 'DISPATCH  develop 0020'

# --- 0271 — the double gate: blocked on a ticket AND a person ----------------------------------
# The representation the design chose: `status: blocked`, the ticket in `blocked_by`, and a complete
# `## Waiting on` brief written now, dormant until the blocker closes. `close`'s reconcile writes
# `waiting` when it frees such a row; these cases are the reads, including a reconcile that never ran.
DOUBLE_GATE='## Waiting on

### What needs you
The owner merges and smoke-tests the deploy.'

echo "0271 AC1 — a blocked row with an open blocker and a Waiting on brief is no drift"
scaffold
add_row 0001 'Double gated' develop blocked 0000
add_item 0001 blocked '["0002"]'
append_section 0001 "$DOUBLE_GATE"
add_row 0002 'The blocker' develop ready 0000
add_item 0002 ready '[]'
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc           "0271 AC1 --drift exits 0" "$rc" 0 "$out"
assert_not_contains "0271 AC1 --drift names no drift for 0001" "$out" 'DRIFT     0001'
out="$(run_next develop)" && rc=0 || rc=$?
assert_not_contains "0271 AC1 while 0002 is open, 0001 is not offered" "$out" 'TAKE      0001'

echo "0271 AC3 — blocker done, reconcile never ran: not offered, and drift says derived waiting"
scaffold
add_row 0001 'Double gated' develop blocked 0000
add_item 0001 blocked '["0002"]'
append_section 0001 "$DOUBLE_GATE"
add_item 0002 done '[]'
add_done 0002
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_not_contains "0271 AC3 ./next develop does not offer 0001" "$out" 'TAKE      0001'
assert_contains     "0271 AC3 it is skipped as waiting on a person" "$out" 'SKIP      0001 | waiting on'
assert_contains     "0271 AC3 the skip names the person gate" "$out" 'The owner merges and smoke-tests the deploy.'
out="$(run_next --drift)" && rc=0 || rc=$?
assert_rc_nonzero   "0271 AC3 --drift exits non-zero" "$rc" "$out"
assert_contains     "0271 AC3 --drift reads written blocked, derived waiting" "$out" 'DRIFT     0001 | written blocked, derived waiting'
assert_not_contains "0271 AC3 --drift does not read derived ready" "$out" 'derived ready'
out="$(run_next)" && rc=0 || rc=$?
assert_contains     "0271 AC3 bare ./next's why-not reads waiting on" "$out" 'waiting on: The owner merges and smoke-tests the deploy.'
out="$(run_next --drive)" && rc=0 || rc=$?
# --drive escalates on any drift before its walk (0142), and this state is drift by FR4, so the walk's
# own waiting branch is not reachable here; what is observable is that nothing is dispatched for it.
assert_contains     "0271 AC3 --drive escalates on it" "$out" 'ESCALATE'
assert_not_contains "0271 AC3 --drive dispatches nothing for 0001" "$out" 'DISPATCH  develop 0001'

echo "0271 AC4 — a ready row keeping its answered Waiting on as the record is still offered"
scaffold
add_row 0001 'Resumed' develop ready 0000
add_item 0001 ready '[]'
append_section 0001 "$DOUBLE_GATE"
seal
out="$(run_next develop)" && rc=0 || rc=$?
assert_contains     "0271 AC4 ./next develop offers 0001" "$out" 'TAKE      0001'

echo "0271 FR4 — a row written waiting with an open blocker is still drift"
scaffold
add_row 0001 'Wrong pair' develop waiting 0000
add_item 0001 waiting '["0002"]'
append_section 0001 "$DOUBLE_GATE"
add_row 0002 'The blocker' develop ready 0000
add_item 0002 ready '[]'
seal
out="$(run_next --drift)" && rc=0 || rc=$?
assert_contains     "0271 FR4 written waiting, derived blocked" "$out" 'DRIFT     0001 | written waiting, derived blocked'

# --- 0138 AC5 — --parked lists the ideas that hold no row -------------------------------------------
# parked_item <id> <title> <next> <status> <parent-value>
parked_item() {
  printf -- '---\nid: "%s"\ntitle: %s\nnext: %s\nstatus: %s\nparent: %s\nblocked_by: []\nexpects:\nclaimed_by:\ntouches:\n---\n\n## Problem\n\nnext: develop\n' \
    "$1" "$2" "$3" "$4" "$5" > "$FIX/.tickets/items/$1-fixture.md"
}
echo "0138 AC5 — --parked prints exactly the parked item"
scaffold
add_row 0001 'Ranked, unspecified' queue ready ''
parked_item 0001 'Ranked, unspecified' queue ready ''
parked_item 0002 'A parked idea: with a colon' 'queue  # not specified' ready ''
parked_item 0003 'A slice' queue ready '"0001"'
parked_item 0004 'Closed' queue done ''
parked_item 0005 'Withdrawn' queue withdrawn ''
parked_item 0006 'Rowless at another stage' develop ready ''
seal
out="$(run_next --parked)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "one line, its id and title" "$out" '0002 | A parked idea: with a colon'

echo "0138 AC5 — with nothing parked it prints nothing and exits 0"
scaffold
add_row 0001 'Ranked, unspecified' queue ready ''
parked_item 0001 'Ranked, unspecified' queue ready ''
seal
out="$(run_next --parked)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "and prints nothing" "$out" ''
scaffold; seal
out="$(run_next --parked)" && rc=0 || rc=$?
assert_rc "an empty items directory exits 0" "$rc" 0 "$out"
assert_eq "and prints nothing either" "$out" ''
out="$(run_next --help)" && rc=0 || rc=$?
assert_contains "--help documents it" "$out" './next --parked'

echo
echo "$PASS passed, $FAIL failed"
TALLIED=1
[ "$FAIL" -eq 0 ] || exit 1
