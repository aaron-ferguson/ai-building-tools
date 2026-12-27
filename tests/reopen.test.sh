#!/bin/sh
#
# Behavioural guard for skills/queue/templates/reopen (0161).
#
# Reopening a closed ticket for another verify pass was the one lifecycle transition with no
# script. The first time it was needed (2026-09-13, commit ecc6a60) a `queue` session composed it
# by hand inside one locked shell call: row DONE.md -> QUEUE.md, `next: verify`, `status: ready`,
# `closed:` removed, ACs unticked, QA evidence kept, a dated reason appended. Every one of those is
# a step a session under load can drop, and a dropped one is invisible afterwards.
#
# So, as in tests/handoff.test.sh, the assertions are about the RESULTING STATE and every refusal
# is asserted on its message AND on the fixture being byte-for-byte unchanged — `exits non-zero`
# alone is satisfied by a refusal that half-edited a file first (`testing-conventions.md`).
#
# Usage:  tests/reopen.test.sh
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

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
# The TEMPLATE copy runs here, never .claude/backlog/reopen: a mutation applied to the installed
# copy lands a real diff and reddens nothing.
REOPEN_SRC="$ROOT/skills/queue/templates/reopen"
NEXT_SRC="$ROOT/skills/queue/templates/next"
[ -f "$REOPEN_SRC" ] || { echo "no reopen script at $REOPEN_SRC" >&2; exit 2; }

PASS=0
FAIL=0
FIX=""

cleanup() { [ -n "$FIX" ] && rm -rf "$FIX"; return 0; }
cleanup_all() { cleanup; rm -rf "$SHIM"; }
trap 'announce_abort cleanup_all' EXIT
trap cleanup_all INT TERM

# macOS awk refuses a line break in a `-v` value; Linux awk accepts it, so a Linux run alone cannot
# see the defect. This stand-in refuses it everywhere, then runs the real awk.
SHIM="$(mktemp -d)"
cat > "$SHIM/awk" <<SHIM
#!/bin/sh
NL='
'
prev=""
for a in "\$@"; do
  if [ "\$prev" = "-v" ]; then
    case "\$a" in *"\$NL"*) echo "awk: newline in string" >&2; exit 2 ;; esac
  fi
  prev="\$a"
done
exec "$(command -v awk)" "\$@"
SHIM
chmod +x "$SHIM/awk"
PATH="$SHIM:$PATH"

# --- assertions -------------------------------------------------------------------------------
# The shape tests/handoff.test.sh carries: every assertion reports what it matched against, always
# on FAIL and on a pass only under SHOW_MATCHED. A suite here is self-contained and sources nothing.
# copy-begin: saw-prefix
# A declared copy: tests/declared-copies.test.sh reds unless every copy of this block is identical.
saw()         { printf '%s\n' "$1" | sed '1s/^/         saw: /; 1!s/^/              /'; }
# copy-end: saw-prefix
# copy-begin: saw-on-pass
# A declared copy: tests/declared-copies.test.sh reds unless every copy of this block is identical.
saw_on_pass() { [ -n "${SHOW_MATCHED:-}" ] && saw "$1"; return 0; }
# copy-end: saw-on-pass

ok()   { PASS=$((PASS + 1)); echo "  ok   — $1"; }
bad()  { FAIL=$((FAIL + 1)); echo "  FAIL — $1"; }

assert_contains() {
  case "$2" in
    *"$3"*) ok "$1"; saw_on_pass "$2" ;;
    *)      bad "$1"; echo "         expected to contain: $3"; saw "$2" ;;
  esac
}

assert_not_contains() {
  case "$2" in
    *"$3"*) bad "$1"; echo "         expected NOT to contain: $3"; saw "$2" ;;
    *)      ok "$1"; saw_on_pass "$2" ;;
  esac
}

assert_eq() {
  if [ "$2" = "$3" ]; then ok "$1"; saw_on_pass "$2"; else
    bad "$1"; echo "         expected exactly: $3"; saw "$2"; fi
}

assert_rc() {
  if [ "$2" -eq "$3" ]; then ok "$1"; saw_on_pass "$4"; else
    bad "$1"; saw "wanted exit $3, got exit $2
$4"; fi
}

assert_rc_nonzero() {
  if [ "$2" -ne 0 ]; then ok "$1"; saw_on_pass "$3"; else
    bad "$1"; saw "wanted any exit but 0
$3"; fi
}

# Deliberately the LEGACY location (0182 AC10): every other script suite moved its fixtures to
# `.tickets/`, and this one is what proves a script still works end to end at `.claude/backlog/`.
BL() { printf '%s' "$FIX/.claude/backlog"; }

# A refusal that edits half a file and then exits non-zero satisfies "refuses"; it does not
# satisfy "changes nothing". Fingerprint every backlog file, the lock directory included.
fingerprint() { find "$(BL)" -type f | LC_ALL=C sort | xargs cksum; }

assert_unchanged() {
  if [ "$2" = "$(fingerprint)" ]; then ok "$1"; else
    bad "$1"; saw "the backlog changed:
$(cd "$FIX" && git status --porcelain)"; fi
}

# The table's data rows, header and separator excluded — "the first table row" in AC1's words.
data_rows() { awk '/^\|/ { n++; if (n > 2) print }' "$(BL)/$1"; }

# One `## ` section's body, heading excluded, up to the next `## ` heading or EOF.
section() {
  awk -v h="$2" 'index($0, h) == 1 { f = 1; next } f && /^## / { exit } f' "$1"
}

# --- fixture ----------------------------------------------------------------------------------
QHEAD='| ID | Title | Next | Status | Parent |'
QSEP='|------|-------|------|--------|--------|'
DHEAD='| ID | Title | Type | QA | Closed | Item |'
DSEP='|------|-------|------|----|--------|------|'

# The closed item under test. Two ticked ACs, a QA evidence body, notes, and a stale token — the
# last because closed items in this repo's own backlog do carry one, and a reopened ticket that
# kept it would read as held.
write_done_item() {
  cat > "$(BL)/items/0101-fixture.md" <<'ITEM'
---
id: "0101"
title: Fixture closed ticket
type: feature
next:
status: done
qa_level: unit
parent: "0100"
blocked_by: []
claimed_by: "old1"
claimed_at: 2026-09-01T00:00:00Z
touches:
  - src/one.ts
closed: 2026-09-10
---

## Problem

A fixture.

## Acceptance criteria

- [x] AC1 — the first criterion.
- [x] AC2 — the second criterion.

## QA evidence

- AC1 — ran `tests/one.test.sh`: 3 passed.
- [x] a ticked line outside the criteria, which must survive untouched.

## Notes & decisions

- 2026-09-01 — built.
ITEM
}

# $1 status, $2 blocked_by (inline list), $3 claimed_by (bare, empty for none), $4 id
write_dep_item() {
  by=""
  [ -z "$3" ] || by="\"$3\""
  cat > "$(BL)/items/$4-fixture.md" <<ITEM
---
id: "$4"
title: Dependent $4
type: feature
next: develop
status: $1
qa_level: unit
blocked_by: $2
claimed_by: $by
claimed_at:
touches:
---

## Problem

A dependent.
ITEM
}

# $@ the QUEUE.md data rows
scaffold() {
  cleanup
  FIX="$(mktemp -d)"
  mkdir -p "$(BL)/items"
  git -C "$FIX" init -q -b main
  git -C "$FIX" config user.email test@example.invalid
  git -C "$FIX" config user.name "reopen test"

  {
    printf '# Backlog\n\n%s\n%s\n' "$QHEAD" "$QSEP"
    for r in "$@"; do printf '%s\n' "$r"; done
  } > "$(BL)/QUEUE.md"
  {
    printf '# Done\n\n%s\n%s\n' "$DHEAD" "$DSEP"
    printf '%s\n' '| 0101 | Fixture closed ticket | feature | unit | 2026-09-10 | [items/0101-fixture.md](items/0101-fixture.md) |'
    printf '%s\n' '| 0099 | An older close | bug | unit | 2026-09-01 | [items/0099-fixture.md](items/0099-fixture.md) |'
  } > "$(BL)/DONE.md"
  write_done_item

  cp "$REOPEN_SRC" "$(BL)/reopen"; chmod +x "$(BL)/reopen"
  cp "$NEXT_SRC" "$(BL)/next"; chmod +x "$(BL)/next"
}

commit_fixture() { git -C "$FIX" add -A; git -C "$FIX" commit -q -m "fixture"; }

run_reopen() { (cd "$FIX" && .claude/backlog/reopen "$@" 2>&1); }

# --- AC1 — a closed ticket goes back to verify, in one committed invocation ---------------------
echo "AC1 — reopen moves the row, resets the item, keeps the evidence, and commits three files"
scaffold '| 0102 | Another row | develop | ready |  |'
write_dep_item ready '[]' "" 0102
commit_fixture
QA_BEFORE="$(section "$(BL)/items/0101-fixture.md" '## QA evidence')"
out="$(run_reopen 0101 top "fixture reason")" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "the first table row of QUEUE.md is 0101 at verify | ready" \
  "$(data_rows QUEUE.md | head -1)" '| 0101 | Fixture closed ticket | verify | ready | 0100 |'
assert_eq "the row that was first is now second" "$(data_rows QUEUE.md | sed -n 2p)" '| 0102 | Another row | develop | ready |  |'
assert_not_contains "DONE.md has no 0101 row" "$(data_rows DONE.md)" '| 0101 |'
assert_contains "DONE.md keeps its other rows" "$(data_rows DONE.md)" '| 0099 |'
ITEM="$(cat "$(BL)/items/0101-fixture.md")"
assert_contains "the item reads next: verify" "$ITEM" '
next: verify
'
assert_contains "the item reads status: ready" "$ITEM" '
status: ready
'
assert_not_contains "the item carries no closed: line" "$ITEM" 'closed:'
assert_not_contains "no - [x] remains under ## Acceptance criteria" \
  "$(section "$(BL)/items/0101-fixture.md" '## Acceptance criteria')" '- [x]'
assert_contains "the criteria are unticked, not deleted" \
  "$(section "$(BL)/items/0101-fixture.md" '## Acceptance criteria')" '- [ ] AC2 — the second criterion.'
assert_eq "the ## QA evidence body is byte-for-byte unchanged" \
  "$(section "$(BL)/items/0101-fixture.md" '## QA evidence')" "$QA_BEFORE"
assert_contains "the last line of ## Notes & decisions carries the reason" \
  "$(section "$(BL)/items/0101-fixture.md" '## Notes & decisions' | grep . | tail -1)" 'fixture reason'
assert_contains "the notes line is dated" \
  "$(section "$(BL)/items/0101-fixture.md" '## Notes & decisions' | grep . | tail -1)" "$(date -u +%Y-%m-%d)"
assert_contains "the earlier note survives" "$ITEM" '- 2026-09-01 — built.'
assert_contains "the stale claimed_by: is cleared" "$ITEM" '
claimed_by:
'
assert_not_contains "the stale touches: entry is gone" "$ITEM" '  - src/one.ts'
assert_eq "git show --name-only HEAD lists exactly the three files" \
  "$(git -C "$FIX" show --name-only --format= HEAD | LC_ALL=C sort)" \
  "$(printf '%s\n' .claude/backlog/DONE.md .claude/backlog/QUEUE.md .claude/backlog/items/0101-fixture.md)"
assert_contains "the commit names the reopen" "$(git -C "$FIX" log -1 --format=%s)" 'Reopen 0101'
assert_contains "the commit carries the Co-Authored-By trailer" \
  "$(git -C "$FIX" log -1 --format='%(trailers:key=Co-Authored-By,valueonly)')" 'noreply@anthropic.com'
assert_eq "nothing is left uncommitted" "$(git -C "$FIX" status --porcelain)" ''
assert_not_contains "no .lock/ remains after a successful run" "$(ls -a "$(BL)")" '.lock'
assert_contains "./next --drift agrees with the result" "$( (cd "$FIX" && .claude/backlog/next --drift) 2>&1 || true)" 'no drift'

# --- AC2 — above:<row-id> places the row directly above that row --------------------------------
echo "AC2 — above:0103 puts 0101 directly above 0103"
scaffold '| 0102 | Row two | develop | ready |  |' '| 0103 | Row three | develop | ready |  |'
commit_fixture
out="$(run_reopen 0101 above:0103 "r")" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "the rows read 0102, 0101, 0103" "$(data_rows QUEUE.md | cut -d'|' -f2 | tr -d ' ' | tr '\n' ' ')" '0102 0101 0103 '

# --- AC3 — a ticket that is not done is refused, and nothing changes ----------------------------
echo "AC3 — 0101 at status: ready is refused"
scaffold
sed 's/^status: done$/status: ready/' "$(BL)/items/0101-fixture.md" > "$FIX/t" && mv "$FIX/t" "$(BL)/items/0101-fixture.md"
commit_fixture
before="$(fingerprint)"
out="$(run_reopen 0101 top "r")" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the status it found" "$out" "status: ready"
assert_eq "git status --porcelain over the backlog is empty" "$(git -C "$FIX" status --porcelain -- .claude/backlog)" ''
assert_unchanged "nothing changed" "$before"
assert_not_contains "no .lock/ remains after a refused run" "$(ls -a "$(BL)")" '.lock'

# --- FR2 — every other refusal changes nothing and releases the lock ----------------------------
echo "FR2 — DONE.md holds no row for it"
scaffold
awk '!/^\| 0101 /' "$(BL)/DONE.md" > "$FIX/t" && mv "$FIX/t" "$(BL)/DONE.md"
commit_fixture
before="$(fingerprint)"
out="$(run_reopen 0101 top "r")" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "says DONE.md has no row" "$out" "DONE.md"
assert_unchanged "nothing changed" "$before"
assert_not_contains "no .lock/ remains" "$(ls -a "$(BL)")" '.lock'

echo "FR2 — QUEUE.md already holds a row for it"
scaffold '| 0101 | Fixture closed ticket | verify | ready |  |'
commit_fixture
before="$(fingerprint)"
out="$(run_reopen 0101 top "r")" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "says QUEUE.md already has the row" "$out" "QUEUE.md already"
assert_unchanged "nothing changed" "$before"
assert_not_contains "no .lock/ remains" "$(ls -a "$(BL)")" '.lock'

for dirty in QUEUE.md DONE.md; do
  echo "FR2 — $dirty is dirty"
  scaffold '| 0102 | Row two | develop | ready |  |'
  commit_fixture
  printf '%s\n' '| 0999 | Another session'"'"'s row | develop | ready |  |' >> "$(BL)/$dirty"
  before="$(fingerprint)"
  out="$(run_reopen 0101 top "r")" && rc=0 || rc=$?
  assert_rc_nonzero "exits non-zero" "$rc" "$out"
  assert_contains "names the uncommitted file" "$out" "uncommitted"
  assert_unchanged "nothing changed" "$before"
  assert_not_contains "no .lock/ remains" "$(ls -a "$(BL)")" '.lock'
done

echo "FR2 — an empty reason"
scaffold
commit_fixture
before="$(fingerprint)"
out="$(run_reopen 0101 top "")" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "says a reason is required" "$out" "reason"
assert_unchanged "nothing changed" "$before"
out="$(run_reopen 0101 top "   ")" && rc=0 || rc=$?
assert_rc_nonzero "a whitespace-only reason is empty too" "$rc" "$out"
assert_unchanged "nothing changed" "$before"

echo "FR2 — above:<row-id> naming no row in QUEUE.md"
scaffold '| 0102 | Row two | develop | ready |  |'
commit_fixture
before="$(fingerprint)"
out="$(run_reopen 0101 above:0103 "r")" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the missing row" "$out" "0103"
assert_unchanged "nothing changed" "$before"
assert_not_contains "no .lock/ remains" "$(ls -a "$(BL)")" '.lock'

echo "FR2 — a position that is neither top nor above:<id>"
scaffold
commit_fixture
before="$(fingerprint)"
out="$(run_reopen 0101 bottom "r")" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the position it was given" "$out" "bottom"
assert_unchanged "nothing changed" "$before"

# --- AC5 — a busy lock is refused and left alone -------------------------------------------------
echo "AC5 — .lock/ already present"
scaffold
commit_fixture
mkdir "$(BL)/.lock"
printf 'claim 0042 by beef\n' > "$(BL)/.lock/held-by"
before="$(fingerprint)"
out="$(run_reopen 0101 top "r")" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the holder" "$out" "claim 0042 by beef"
assert_unchanged "nothing changed, the other holder's lock included" "$before"
assert_eq "the lock it did not create is still there" "$(cat "$(BL)/.lock/held-by")" 'claim 0042 by beef'

# --- AC4 / FR3 — dependents are re-blocked, in reverse of close ---------------------------------
echo "AC4 — an unheld ready dependent naming 0101 becomes blocked, row and item"
scaffold '| 0102 | Dependent 0102 | develop | ready |  |' '| 0103 | Dependent 0103 | develop | waiting |  |' '| 0104 | Dependent 0104 | develop | ready |  |'
write_dep_item ready '["0101"]' "" 0102
write_dep_item waiting '["0101"]' "" 0103
printf '\n## Waiting on\n\nThe author.\n' >> "$(BL)/items/0103-fixture.md"
write_dep_item ready '[]' "" 0104
commit_fixture
out="$(run_reopen 0101 top "r")" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "0102's row reads blocked" "$(data_rows QUEUE.md)" '| 0102 | Dependent 0102 | develop | blocked |  |'
assert_contains "0102's item reads blocked" "$(cat "$(BL)/items/0102-fixture.md")" '
status: blocked
'
assert_contains "a waiting dependent is re-blocked too — close restores waiting from ## Waiting on" \
  "$(data_rows QUEUE.md)" '| 0103 | Dependent 0103 | develop | blocked |  |'
assert_contains "a row not naming 0101 is left alone" "$(data_rows QUEUE.md)" '| 0104 | Dependent 0104 | develop | ready |  |'
assert_contains "./next --drift prints no drift" "$( (cd "$FIX" && .claude/backlog/next --drift) 2>&1 || true)" 'no drift'
assert_contains "the dependents ride in the same commit" "$(git -C "$FIX" show --name-only --format= HEAD)" 'items/0102-fixture.md'
assert_eq "nothing is left uncommitted" "$(git -C "$FIX" status --porcelain)" ''
assert_contains "reports what it re-blocked" "$out" '0102'

echo "FR3 — a done ticket naming 0101 is history, not a dependent"
scaffold
write_dep_item done '["0101"]' "stale" 0105
commit_fixture
out="$(run_reopen 0101 top "r")" && rc=0 || rc=$?
assert_rc "exits 0, a stale token on a done item notwithstanding" "$rc" 0 "$out"
assert_contains "0105 stays done" "$(cat "$(BL)/items/0105-fixture.md")" '
status: done
'

echo "FR3 — a held dependent makes it refuse, naming the dependent"
scaffold '| 0102 | Dependent 0102 | develop | in-progress |  |'
write_dep_item in-progress '["0101"]' "c0de" 0102
commit_fixture
before="$(fingerprint)"
out="$(run_reopen 0101 top "r")" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the held dependent" "$out" "0102"
assert_unchanged "nothing changed" "$before"
assert_not_contains "no .lock/ remains" "$(ls -a "$(BL)")" '.lock'

# --- 0242 S6 (0219) — a reopen of a develop self-close leaves a ticket verify can close ----------
# $1 the close_by: line to add after qa_level:, or empty for none. The fixture item carries none.
set_close_by() {
  [ -n "$1" ] || return 0
  awk -v l="$1" '{ print } /^qa_level:/ { print l }' "$(BL)/items/0101-fixture.md" > "$FIX/t" &&
    mv "$FIX/t" "$(BL)/items/0101-fixture.md"
}
notes_last() { section "$(BL)/items/0101-fixture.md" '## Notes & decisions' | grep . | tail -1; }

echo "AC63 — reopening a close_by: develop item writes close_by: verify and says so"
scaffold
set_close_by 'close_by: develop'
commit_fixture
out="$(run_reopen 0101 top "fixture reason")" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
ITEM="$(cat "$(BL)/items/0101-fixture.md")"
assert_contains "the item reads close_by: verify" "$ITEM" '
close_by: verify
'
assert_not_contains "the item no longer reads close_by: develop" "$ITEM" 'close_by: develop
'
assert_contains "the last notes line carries the reason" "$(notes_last)" 'fixture reason'
assert_contains "the last notes line records the reset" "$(notes_last)" 'close_by: develop → verify'
assert_eq "git show --name-only HEAD lists exactly the item, QUEUE.md and DONE.md" \
  "$(git -C "$FIX" show --name-only --format= HEAD | LC_ALL=C sort)" \
  "$(printf '%s\n' .claude/backlog/DONE.md .claude/backlog/QUEUE.md .claude/backlog/items/0101-fixture.md)"

echo "AC64 — the reopened ticket, claimed and with QA evidence written, closes at verify"
cp "$ROOT/skills/queue/templates/claim" "$(BL)/claim"; chmod +x "$(BL)/claim"
cp "$ROOT/skills/queue/templates/close" "$(BL)/close"; chmod +x "$(BL)/close"
git -C "$FIX" add -- .claude/backlog/claim .claude/backlog/close
git -C "$FIX" commit -q -m "scripts" -- .claude/backlog/claim .claude/backlog/close
out="$( (cd "$FIX" && .claude/backlog/claim 0101 ab12) 2>&1)" && rc=0 || rc=$?
assert_rc "the reopened row claims" "$rc" 0 "$out"
awk '{ print } /^## QA evidence/ { print ""; print "Conventions: ../conventions"; print "- AC1, AC2 — re-verified: tests/one.test.sh, 3 passed." }' \
  "$(BL)/items/0101-fixture.md" > "$FIX/t" && mv "$FIX/t" "$(BL)/items/0101-fixture.md"
git -C "$FIX" commit -q -m "QA evidence" -- .claude/backlog/items/0101-fixture.md
out="$( (cd "$FIX" && .claude/backlog/close 0101 ab12) 2>&1)" && rc=0 || rc=$?
assert_rc "./close exits 0" "$rc" 0 "$out"
assert_not_contains "it never names develop as the closing stage" "$out" "the stage that may close it is 'develop'"

echo "AC65 — a reopen leaves close_by: verify, and an absent close_by:, exactly as they were"
scaffold
set_close_by 'close_by: verify'
commit_fixture
out="$(run_reopen 0101 top "r")" && rc=0 || rc=$?
assert_rc "close_by: verify — exits 0" "$rc" 0 "$out"
assert_contains "close_by: verify still reads close_by: verify" "$(cat "$(BL)/items/0101-fixture.md")" '
close_by: verify
'
assert_eq "close_by: verify — exactly one close_by: line" "$(grep -c '^close_by:' "$(BL)/items/0101-fixture.md")" 1
assert_not_contains "close_by: verify — no reset is recorded" "$(notes_last)" 'close_by: develop → verify'
scaffold
commit_fixture
out="$(run_reopen 0101 top "r")" && rc=0 || rc=$?
assert_rc "no close_by: — exits 0" "$rc" 0 "$out"
assert_not_contains "no close_by: — still has no close_by: line" "$(cat "$(BL)/items/0101-fixture.md")" 'close_by:'
assert_not_contains "no close_by: — no reset is recorded" "$(notes_last)" '→ verify'

# --- AC6 — queue Step 1's operation table runs ./reopen ------------------------------------------
echo "AC6 — skills/queue/SKILL.md Step 1's table contains ./reopen"
STEP1="$(awk '/^## Step 1 /{f=1;next} f&&/^## /{exit} f' "$ROOT/skills/queue/SKILL.md")"
assert_contains "a table row in Step 1 runs ./reopen" "$(printf '%s\n' "$STEP1" | grep '^|' || true)" './reopen'

# --- NFR Documentation — the script names what it replaces ---------------------------------------
echo "NFR — the header comment names the by-hand composition it replaces"
assert_contains "the header cites ecc6a60" "$(sed -n '1,/^set /p' "$REOPEN_SRC")" 'ecc6a60'

# --- 0242 AC69 (0235) — a reopen off the shared branch refuses up front -------------------------
# 0257: one backlog commit on main that <branch> lacks, then back on <branch>
diverge_main() { # diverge_main <repo> <backlog dir, repo-relative> <branch>
  git -C "$1" switch -q main; echo x >> "$1/$2/from-main.md"
  git -C "$1" add -- "$2/from-main.md"; git -C "$1" commit -q -m from-main -- "$2/from-main.md"
  git -C "$1" switch -q "$3"; }
branch_list() { git -C "$1" branch --list --format='%(refname:short)' | LC_ALL=C sort | tr '\n' ' '; }
echo "0242 AC69, 0257 AC5 — a reopen on 'feature' behind main's backlog refuses, keeps the row in DONE.md"
scaffold '| 0102 | Another row | develop | ready |  |'
commit_fixture
git -C "$FIX" switch -q -c feature
diverge_main "$FIX" .claude/backlog feature
before_n="$(git -C "$FIX" rev-list --count HEAD)"
out="$(run_reopen 0101 top "r")" && rc=0 || rc=$?
assert_rc "exits 1" "$rc" 1 "$out"
assert_contains "FR42's first line names main and the count" "$out" \
  "refusing to reopen 0101: 'main' has 1 backlog commit(s) this checkout's HEAD lacks"
assert_contains "names git merge main" "$out" "git merge main"
assert_not_contains "never suggests a switch" "$out" "git switch"
assert_contains "the row is still in DONE.md" "$(data_rows DONE.md)" '| 0101 |'
assert_not_contains "and absent from QUEUE.md" "$(data_rows QUEUE.md)" '| 0101 |'
assert_eq "no commit is added" "$(git -C "$FIX" rev-list --count HEAD)" "$before_n"
branches_before="$(branch_list "$FIX")"
git -C "$FIX" merge -q --no-edit main
out="$(run_reopen 0101 top "r")" && rc=0 || rc=$?
assert_rc "0257 AC4/AC5: after git merge main it exits 0" "$rc" 0 "$out"
assert_eq "0257 AC4: HEAD is still feature" "$(git -C "$FIX" symbolic-ref --short HEAD)" feature
assert_eq "0257 AC4: the branch list is unchanged" "$(branch_list "$FIX")" "$branches_before"


# --- 0243 S2: a slice of an epic is a ticket of its own (FR18-FR21) ------------------------------
# The fixture outcome 0010 lists S1 0011 and S2 0012 in its `## Progress`; neither child has a row,
# and 0010's row shows its first open child. Every backlog script is copied, so a case can claim,
# hand off, close and reopen in one fixture. $1 is 0011's next:, $2 is 0012's.
sl_fixture() {
  cleanup
  FIX="$(mktemp -d)"
  mkdir -p "$FIX/.tickets/items"
  git -C "$FIX" init -q -b main
  git -C "$FIX" config user.email test@example.invalid
  git -C "$FIX" config user.name "slice test"
  for sl_s in next claim handoff close reopen; do
    cp "$ROOT/skills/queue/templates/$sl_s" "$FIX/.tickets/$sl_s"; chmod +x "$FIX/.tickets/$sl_s"
  done
  printf '# Backlog\n\n| ID | Title | Next | Status | Parent |\n|---|---|---|---|---|\n| 0010 | Outcome | %s | ready |  |\n| 0020 | Plain | develop | ready |  |\n' "$1" > "$FIX/.tickets/QUEUE.md"
  printf '# Done\n\n| ID | Title | Type | QA | Closed | Item |\n|---|---|---|---|---|---|\n' > "$FIX/.tickets/DONE.md"
  cat > "$FIX/.tickets/items/0010-outcome.md" <<'SLITEM'
---
id: "0010"
title: Outcome
type: feature
next:
status: active
parent:
blocked_by: []
claimed_by:
claimed_at:
touches:
---

## Outcome

The whole of it.

## Progress

- [ ] S1 — 0011 — the first slice
- [ ] S2 — 0012 — the second slice
SLITEM
  sl_child 0011 "$1" "0010"
  sl_child 0012 "$2" "0010"
  sl_child 0020 develop ""
  git -C "$FIX" add -A
  git -C "$FIX" commit -q -m fixture
}
sl_child() {
  cat > "$FIX/.tickets/items/$1-slice.md" <<SLITEM
---
id: "$1"
title: Slice $1
type: feature
next: $2
status: ready
qa_level: unit
close_by: verify
parent: ${3:+"$3"}
blocked_by: []
expects:
  - some/file.md
claimed_by:
claimed_at:
touches:
---

## Acceptance criteria

- [ ] AC1 — slice $1 holds

## QA evidence

Conventions: ../conventions

## Notes & decisions
SLITEM
}
# One script run in the fixture; its output lands in the fixture's .git, so it is never in a status.
sl_run() { sl_script="$1"; shift; (cd "$FIX" && ".tickets/$sl_script" "$@") > "$FIX/.git/sl.out" 2>&1; }
sl_out() { cat "$FIX/.git/sl.out"; }
sl_tok() { sed -n 's/^claimed_by: "\(.*\)"/\1/p' "$FIX/.tickets/items/$1-"*.md; }
sl_sum() { cksum < "$(ls "$FIX/.tickets/items/$1-"*.md)"; }
sl_cell() { awk -F'|' -v id="$1" -v c="$2" '/^\|/ { v = $2; gsub(/ /, "", v); if (v == id) { w = $c; gsub(/^ +| +$/, "", w); print w } }' "$FIX/.tickets/QUEUE.md"; }
sl_fm() { awk -v k="$2" 'NR == 1 { next } /^---$/ { exit } index($0, k ":") == 1 { sub("^" k ": *", ""); gsub(/"/, ""); print; exit }' "$(ls "$FIX/.tickets/items/$1-"*.md)"; }
sl_line() { grep -- "— $1 —" "$FIX/.tickets/items/0010-outcome.md"; }
sl_commits() { git -C "$FIX" rev-list --count HEAD; }
sl_is() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1"; echo "         want: $3"; echo "         saw:  $2"; sl_out | sed 's/^/         out:  /'; fi; }

echo "0243 AC3 — a slice is revisited by a reopen to a named stage, with no rank position"
sl_fixture develop develop
sl_before="$(sl_sum 0011)"
sl_n="$(sl_commits)"
sl_run reopen 0012 design "the second slice needs another look" && sl_rc=0 || sl_rc=$?
sl_is "./reopen 0012 design succeeds" "$sl_rc" "0"
sl_is "0012 is at next: design, ready" "$(sl_fm 0012 next)|$(sl_fm 0012 status)" "design|ready"
sl_is "its Progress line is unticked" "$(sl_line 0012)" "- [ ] S2 — 0012 — the second slice"
sl_is "0011's item file is byte-unchanged" "$(sl_sum 0011)" "$sl_before"
sl_is "no status is written to the epic" "$(sl_fm 0010 status)" "active"
sl_is "in one commit" "$(sl_commits)" "$((sl_n + 1))"
(cd "$FIX" && .tickets/next develop) > "$FIX/.git/sl.out" 2>&1 || true
case "$(sl_out)" in *"TAKE      0011"*) ok "./next develop offers 0011" ;; *) bad "./next develop offers 0011"; sl_out | sed 's/^/         /' ;; esac
sl_n="$(sl_commits)"
sl_run reopen 0020 design "a ranked ticket" < /dev/null && sl_rc=0 || sl_rc=$?
sl_is "a stage in place of a position is refused for a ticket that is not a slice" "$sl_rc" "1"
case "$(sl_out)" in *"it is not a slice of an epic"*) ok "naming why, and the ranked form" ;; *) bad "naming why, and the ranked form"; sl_out | sed 's/^/         /' ;; esac
sl_is "and commits nothing" "$(sl_commits)" "$sl_n"

echo "0243 FR21 — reopening a done slice of a done epic reopens the epic"
sl_fixture verify verify
for sl_c in 0011 0012; do sl_run claim "$sl_c"; sl_run close "$sl_c" "$(sl_tok "$sl_c")"; done
sl_is "(the epic closed with its last slice)" "$(sl_fm 0010 status)" "done"
sl_run reopen 0011 queue "the first slice is wrong" && sl_rc=0 || sl_rc=$?
sl_is "./reopen 0011 queue succeeds" "$sl_rc" "0"
sl_is "0011 is at next: queue, ready" "$(sl_fm 0011 next)|$(sl_fm 0011 status)" "queue|ready"
sl_is "its line is unticked, its sibling's is not" "$(sl_line 0011)|$(sl_line 0012)" "- [ ] S1 — 0011 — the first slice|- [x] S2 — 0012 — the second slice"
sl_is "the epic is active again" "$(sl_fm 0010 status)" "active"
sl_is "its row is back, showing 0011" "$(sl_cell 0010 4)|$(sl_cell 0010 5)" "queue|ready"
grep -q '^| 0010 |' "$FIX/.tickets/DONE.md" && bad "the epic's DONE.md row is removed" || ok "the epic's DONE.md row is removed"
grep -q '^| 0011 |' "$FIX/.tickets/DONE.md" && bad "and the slice's" || ok "and the slice's"

# --- 0243 S3: waiting has a scripted exit (FR22), and a waiting slice parks no sibling (FR6) -----
echo "0243 AC12 — a waiting slice parks no sibling, and ./reopen --resume is its exit"
sl_fixture design develop
sed -i.bak 's/^status: ready$/status: waiting/' "$FIX/.tickets/items/0011-slice.md" && rm "$FIX/.tickets/items/0011-slice.md.bak"
sed -i.bak 's/^| 0010 | Outcome | design | ready |/| 0010 | Outcome | design | waiting |/' "$FIX/.tickets/QUEUE.md" && rm "$FIX/.tickets/QUEUE.md.bak"
git -C "$FIX" commit -qam "0011 waits"
sl_run next develop
sl_is "./next develop offers 0012 beside the waiting 0011" "$(sl_out | grep '^TAKE' | cut -c1-14)" "TAKE      0012"
sl_c0="$(sl_commits)"
sl_run reopen 0011 --resume && sl_rc=0 || sl_rc=$?
sl_is "./reopen 0011 --resume succeeds" "$sl_rc" "0"
sl_is "0011 is at next: design, ready" "$(sl_fm 0011 next)|$(sl_fm 0011 status)" "design|ready"
sl_is "the epic's row shows it" "$(sl_cell 0010 4)|$(sl_cell 0010 5)" "design|ready"
sl_is "in one commit" "$(sl_commits)" "$((sl_c0 + 1))"
sl_is "which carries the item and QUEUE.md only" "$(git -C "$FIX" show --name-only --format= HEAD | LC_ALL=C sort | tr '\n' ' ')" ".tickets/QUEUE.md .tickets/items/0011-slice.md "
sl_is "and leaves the tree clean" "$(git -C "$FIX" status --porcelain)" ""
sl_c0="$(sl_commits)"; sl_s0="$(sl_sum 0011)"; sl_q0="$(cksum < "$FIX/.tickets/QUEUE.md")"
sl_run reopen 0011 --resume && sl_rc=0 || sl_rc=$?
[ "$sl_rc" -ne 0 ] && ok "the same command on a ready item exits non-zero" || bad "the same command on a ready item exits non-zero"
sl_is "and says why" "$(sl_out | grep -c 'only a waiting item is resumed')" "1"
sl_is "and changes nothing" "$(sl_commits)|$(sl_sum 0011)|$(cksum < "$FIX/.tickets/QUEUE.md")" "$sl_c0|$sl_s0|$sl_q0"
[ ! -d "$FIX/.tickets/.lock" ] && ok "and leaves no lock" || bad "and leaves no lock"

echo "0243 FR22 — --resume is for any ticket, and takes the stage it is given"
sl_fixture develop develop
sed -i.bak 's/^status: ready$/status: waiting/' "$FIX/.tickets/items/0020-slice.md" && rm "$FIX/.tickets/items/0020-slice.md.bak"
sed -i.bak 's/^| 0020 | Plain | develop | ready |/| 0020 | Plain | develop | waiting |/' "$FIX/.tickets/QUEUE.md" && rm "$FIX/.tickets/QUEUE.md.bak"
git -C "$FIX" commit -qam "0020 waits"
sl_run reopen 0020 --resume design && sl_rc=0 || sl_rc=$?
sl_is "an unsliced ticket resumes at the stage given" "$sl_rc|$(sl_fm 0020 next)|$(sl_fm 0020 status)" "0|design|ready"
sl_is "and its own row shows it" "$(sl_cell 0020 4)|$(sl_cell 0020 5)" "design|ready"
sl_run reopen 0020 --resume nowhere && sl_rc=0 || sl_rc=$?
[ "$sl_rc" -ne 0 ] && ok "a stage that is not one is refused" || bad "a stage that is not one is refused"

echo "--resume sends an unheld ready develop ticket back to design or queue, and nowhere else"
sl_fixture develop develop
sl_run reopen 0020 --resume design && sl_rc=0 || sl_rc=$?
sl_is "a ready develop ticket goes back to design" "$sl_rc|$(sl_fm 0020 next)|$(sl_cell 0020 4)" "0|design|design"
sl_c0="$(sl_commits)"
sl_run reopen 0020 --resume verify && sl_rc=0 || sl_rc=$?
sl_is "a ready ticket is not sent on to verify" "$sl_rc|$(sl_fm 0020 next)|$(sl_commits)" "1|design|$sl_c0"
sl_fixture develop develop
sl_run claim 0020
sl_run reopen 0020 --resume design && sl_rc=0 || sl_rc=$?
sl_is "a held one is refused" "$sl_rc|$(sl_fm 0020 next)" "1|develop"

# --- 0277: the answer is recorded, and the landing is the one the graph derives ------------------
# sl_wait <blocked_by entry or empty> [<no-brief>] — 0020 waits on a person, with a brief unless told not to.
sl_wait() {
  sl_fixture develop develop
  sl_w="$FIX/.tickets/items/0020-slice.md"
  sed -i.bak -e 's/^status: ready$/status: waiting/' -e "s/^blocked_by:.*/blocked_by: [$1]/" "$sl_w" && rm "$sl_w.bak"
  [ -n "${2:-}" ] || printf '\n## Waiting on\n\n### What needs you\nBlue or green?\n\n## Notes & decisions\n\n- a note\n' >> "$sl_w"
  sed -i.bak 's/^| 0020 | Plain | develop | ready |/| 0020 | Plain | develop | waiting |/' "$FIX/.tickets/QUEUE.md" && rm "$FIX/.tickets/QUEUE.md.bak"
  git -C "$FIX" commit -qam "0020 waits"
  sl_c0="$(sl_commits)"
}
# sl_section <heading> — that section of 0020, heading excluded.
sl_section() { awk -v h="## $1" '/^## /{ on = ($0 == h); next } on' "$FIX/.tickets/items/0020-slice.md"; }

echo "0277 AC1 — --resume --answer records the answer and moves the row in one commit"
sl_wait ""
sl_run reopen 0020 --resume --answer "Green, says the owner" && sl_rc=0 || sl_rc=$?
sl_is "it succeeds, and the row and item read ready" "$sl_rc|$(sl_fm 0020 status)|$(sl_cell 0020 4)|$(sl_cell 0020 5)" "0|ready|develop|ready"
sl_is "the dated answer is under ## Waiting on" "$(sl_section 'Waiting on' | grep -c "^$(date -u +%Y-%m-%d): Green, says the owner\$")" "1"
sl_is "and the question is still there" "$(sl_section 'Waiting on' | grep -c '^Blue or green?$')" "1"
sl_is "and the next section is untouched" "$(sl_section 'Notes & decisions' | tr -d '\n')" "- a note"
sl_is "in one commit, with a clean tree and no lock" "$(sl_commits)|$(git -C "$FIX" status --porcelain)" "$((sl_c0 + 1))|"
sl_wait ""
sl_run reopen 0020 --resume design --answer 'first line
## second line' && sl_rc=0 || sl_rc=$?
sl_is "it takes a stage as well, and an answer holding a line break opens no section" \
  "$sl_rc|$(sl_fm 0020 next)|$(sl_section 'Waiting on' | grep -c ': first line ## second line$')" "0|design|1"

echo "0277 AC3 — a resume lands on the status the graph derives"
sl_wait '"0011"'
sl_run reopen 0020 --resume --answer "Green" && sl_rc=0 || sl_rc=$?
sl_is "an open blocker lands it blocked, row and item" "$sl_rc|$(sl_fm 0020 status)|$(sl_cell 0020 5)" "0|blocked|blocked"
sl_is "and names the blocker" "$(sl_out | grep -c 'still open: 0011')" "1"
sl_run next --drift || true
sl_is "and ./next --drift has nothing to say of it" "$(sl_out | grep -c 'DRIFT *0020 | written')" "0"
sl_run claim 0011; sl_run handoff 0011 "$(sl_tok 0011)" verify; sl_run claim 0011; sl_run close 0011 "$(sl_tok 0011)"
sl_is "the blocker's close frees it to ready: the person is not asked twice" "$(sl_fm 0011 status)|$(sl_fm 0020 status)|$(sl_cell 0020 5)" "done|ready|ready"
sl_is "and the answer is still in the item" "$(grep -c ': Green$' "$FIX/.tickets/items/0020-slice.md")" "1"

sl_wait '"0011"'
sed -i.bak 's/^status: ready$/status: done/' "$FIX/.tickets/items/0011-slice.md" && rm "$FIX/.tickets/items/0011-slice.md.bak"
git -C "$FIX" commit -qam "0011 is done"
sl_run reopen 0020 --resume && sl_rc=0 || sl_rc=$?
sl_is "a done blocker lands it ready" "$sl_rc|$(sl_fm 0020 status)|$(sl_cell 0020 5)" "0|ready|ready"

echo "0277 AC4 — an answer that is empty, or has nowhere to go, is refused"
for sl_case in empty no-brief missing; do
  case "$sl_case" in no-brief) sl_wait "" no-brief ;; *) sl_wait "" ;; esac
  sl_s0="$(sl_sum 0020)|$(cksum < "$FIX/.tickets/QUEUE.md")|$sl_c0"
  case "$sl_case" in
    empty)    sl_run reopen 0020 --resume --answer "  " && sl_rc=0 || sl_rc=$? ;;
    no-brief) sl_run reopen 0020 --resume --answer "Green" && sl_rc=0 || sl_rc=$? ;;
    missing)  sl_run reopen 0020 --resume --answer && sl_rc=0 || sl_rc=$? ;;
  esac
  [ "$sl_rc" -ne 0 ] && ok "$sl_case: exits non-zero" || bad "$sl_case: exits non-zero"
  sl_is "$sl_case: names --answer" "$(sl_out | grep -c -- '--answer' | sed 's/^[1-9].*/some/')" "some"
  sl_is "$sl_case: changes nothing" "$(sl_sum 0020)|$(cksum < "$FIX/.tickets/QUEUE.md")|$(sl_commits)" "$sl_s0"
  [ ! -d "$FIX/.tickets/.lock" ] && ok "$sl_case: leaves no lock" || bad "$sl_case: leaves no lock"
done

echo
echo "a reason holding a line break is recorded, on macOS awk too"
scaffold '| 0102 | Another row | develop | ready |  |'
commit_fixture
out="$(run_reopen 0101 top 'first line of the reason
second line of the reason')" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "both lines are in the item" "$(cat "$(BL)/items/0101-fixture.md")" 'first line of the reason
second line of the reason'

echo "reopen: $PASS passed, $FAIL failed"
TALLIED=1
[ "$FAIL" -eq 0 ]
