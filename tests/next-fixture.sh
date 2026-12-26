# Shared by tests/next*.test.sh and sourced, never run: the fixture builders and assertions for
# skills/queue/templates/next. One file of cases became four so they can run at the same time, and
# four copies of this would drift.
#
# The caller sets ROOT, PASS, FAIL and WORK, a directory of its own. Every fixture is built inside
# WORK, a sibling checkout included, so files running at once never share a path.

# `sed -i` takes a different argument on BSD and GNU sed, so edit through a temporary file.
sed_i() { for _f; do :; done; sed "$@" > "$_f.tmp" && cat "$_f.tmp" > "$_f" && rm "$_f.tmp"; }

# The harness runs the TEMPLATE copy below, never .tickets/<script>: a mutation applied to
# the installed copy lands a real diff and reddens nothing.
NEXT_SRC="$ROOT/skills/queue/templates/next"
[ -f "$NEXT_SRC" ] || { echo "no next script at $NEXT_SRC" >&2; exit 2; }
FIX="$WORK/fixture"

# --- fixture ----------------------------------------------------------------------------------
# $1, optional: the header cells for a table that is NOT the canonical five, e.g.
# 'Status | ID | Owner | Next | Title'. With no argument the canonical header is written byte for
# byte as before, so every pre-0038 case scaffolds exactly the table it always did.
scaffold() {
  rm -rf "$FIX"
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

# --- used by more than one file -------------------------------------------------------------------

# One CLAIMED FILES line, whole, for the given id — asserted entire rather than by cell, so a
# stray comment or an extra space cannot hide behind a substring match.
claimed_line() { printf '%s\n' "$1" | grep "^  $2 \[" || true; }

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

# $1 id, $2 the Problem body line. The fixture helpers above end every item at a bare `## Problem`
# heading, and the WORK line is drawn from the first non-empty line UNDER it.
add_problem() {
  printf '\n%s\n' "$2" >> "$FIX/.tickets/items/$1-fixture.md"
}

# $1 threshold, $2 max sprints. Both verbatim, so a case can supply a non-number.
set_findings_limits() {
  printf 'project: Fixture\nfindings_threshold: %s\nfindings_max_sprints: %s\n' "$1" "$2" \
    > "$FIX/.tickets/config.yml"
}

# A backlog with one takeable develop row, so `--drive` has something to dispatch when the gate
# does NOT fire. Without it every case below exits 3 and the two outcomes are indistinguishable.
one_takeable_row() {
  add_row 0001 'Fixture' develop ready ''
  add_item 0001 ready '[]'
}

dispatch_line() { printf '%s\n' "$1" | grep '^DISPATCH' | head -1; }

# Eight entries against a threshold of eight — crossed on the count, exactly at the limit.
eight_findings() {
  add_findings "$(printf -- '- 2026-01-0%s — entry %s.\n' 1 1; printf -- '- 2026-01-0%s — entry %s.\n' 2 2 3 3 4 4 5 5 6 6 7 7 8 8)"
}

#
# The user's rule (2026-09-24, run-20260924T050130Z): a sprint is planned from the first develop-ready
# row; the related design rows and the NEXT sprint's head are designed in parallel; design may run
# beside develop, verify or design where the files do not conflict. These run the real script.
first_line() { printf '%s\n' "$1" | grep "^$2" || true; }
