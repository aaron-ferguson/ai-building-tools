#!/bin/sh
#
# Behavioural guard for skills/queue/templates/claim.
#
# The script edits a markdown table, so its only real contract is what it does to a file of a
# given shape — there is nothing to unit test underneath that. Each case therefore scaffolds a
# throwaway git repo with one table shape, runs `claim` against it, and asserts on the exit code,
# the message, and the resulting row. Fixtures are removed on the way out, including on failure.
#
# The defect this exists to catch (0022): `claim` read Status by fixed column index, so the
# five-column table 0010 introduced made every row read as empty and every claim was refused —
# silently, with a message blaming the row. A shape it cannot read must be an error, never a
# refusal that looks like a full backlog.
#
# Usage:  tests/claim.test.sh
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
# The harness runs the TEMPLATE copy below, never .tickets/<script>: a mutation applied to
# the installed copy lands a real diff and reddens nothing.
CLAIM_SRC="$ROOT/skills/queue/templates/claim"
[ -f "$CLAIM_SRC" ] || { echo "no claim script at $CLAIM_SRC" >&2; exit 2; }

PASS=0
FAIL=0
FIX=""

cleanup() { [ -n "$FIX" ] && rm -rf "$FIX" "$FIX.wt"; return 0; }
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

# --- fixture ----------------------------------------------------------------------------------
# $1 header row, $2 separator row, $3 the single data row, $4 the id that row carries, $5 the
# item's `expects:` block — the whole key, so a case can supply `expects:` bare or with entries
# under it — and $6 the item's `touches:` block, same rule. Both default to bare, which is what
# every case written before 0082 assumed.
scaffold() {
  cleanup
  FIX="$(mktemp -d)"
  mkdir -p "$FIX/.tickets/items"
  git -C "$FIX" init -q -b main
  git -C "$FIX" config user.email test@example.invalid
  git -C "$FIX" config user.name "claim test"

  {
    printf '# Backlog\n\n'
    printf '%s\n%s\n%s\n' "$1" "$2" "$3"
  } > "$FIX/.tickets/QUEUE.md"

  cat > "$FIX/.tickets/items/$4-fixture.md" <<ITEM
---
id: "$4"
title: Fixture
status: ready
${5:-expects:}
claimed_by:
claimed_at:
${6:-touches:}
---

## Problem
ITEM

  cp "$CLAIM_SRC" "$FIX/.tickets/claim"
  chmod +x "$FIX/.tickets/claim"
  git -C "$FIX" add -A
  git -C "$FIX" commit -q -m "fixture"
}

run_claim() { (cd "$FIX" && .tickets/claim "$1" tok0 2>&1); }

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

# An exit code carries no evidence of its own, so both helpers take the captured output as an
# optional trailing argument and report it the same way every other assertion does. The inline
# `[ "$rc" -eq 0 ] && ok … || bad …` form these replace printed `got:` on three cases and nothing
# at all on the other two — a third debugging interface in the suite FR4 exists to keep to one.
assert_rc() {
  seen="exit $2"
  if [ $# -ge 4 ]; then seen="$seen
$4"; fi
  if [ "$2" -eq "$3" ]; then ok "$1"; saw_on_pass "$seen"; else
    bad "$1"; saw "wanted exit $3
$seen"; fi
}

assert_rc_nonzero() {
  seen="exit $2"
  if [ $# -ge 3 ]; then seen="$seen
$3"; fi
  if [ "$2" -ne 0 ]; then ok "$1"; saw_on_pass "$seen"; else
    bad "$1"; saw "wanted any exit but 0
$seen"; fi
}

# `assert_contains` is satisfied by a string that has *grown*, so it cannot say "unchanged". A
# refusal's second half is exactly that claim (0082 AC4), and asserting it loosely is the shape
# `testing-conventions.md` calls a guard that runs and cannot fail.
assert_eq() {
  if [ "$2" = "$3" ]; then ok "$1"; saw_on_pass "$2"; else
    bad "$1"; echo "         expected exactly:"; saw "$3"; echo "         got:"; saw "$2"; fi
}

# `assert_contains` cannot say "once". AC1's whole claim is that a re-claim does not DUPLICATE a
# path, and a substring match is satisfied by two copies as happily as by one — the exact shape of
# guard `testing-conventions.md` calls one that runs and cannot fail.
# The `touches:` block ALONE, never the whole item. AC1's claim is about duplication inside that
# block, and `expects:` legitimately carries the same paths one key above it — a count over the
# file therefore reads 2 for a correct result, which is a guard anchored to the document rather
# than to the claim (`testing-conventions.md`).
touches_block() {
  awk '
    NR == 1 && /^---$/ { fm = 1; next }
    fm && /^---$/      { exit }
    fm && /^touches:/  { intou = 1; print; next }
    intou && /^[ \t]/ { print; next }
    intou             { exit }
  ' "$FIX/.tickets/items/$1-fixture.md"
}

assert_count() {
  n="$(printf '%s\n' "$2" | grep -cF "$3" || true)"
  if [ "$n" = "$4" ]; then ok "$1"; saw_on_pass "$n occurrence(s) of $3"; else
    bad "$1"; echo "         expected $4 occurrence(s) of: $3"; saw "found $n in:
$2"; fi
}

# Match the whole line rather than looking a cell up by index: a harness that reimplements the
# parser under test passes and fails with it, and this one did — it reported a correct claim as a
# missing row because it was still finding the id in column 2.
assert_row() {
  table="$(sed -n '/^|/p' "$FIX/.tickets/QUEUE.md")"
  if grep -Fxq "$2" "$FIX/.tickets/QUEUE.md"; then
    ok "$1"
    saw_on_pass "$table"
  else
    bad "$1"
    echo "         expected row: $2"
    saw "$table"
  fi
}

FIVE_HEAD='| ID | Title | Next | Status | Parent |'
FIVE_SEP='|------|-------|------|--------|--------|'
EIGHT_HEAD='| ID | Title | Type | Size | QA | Status | Owner | Item |'
EIGHT_SEP='|------|-------|------|------|----|--------|-------|------|'

# --- AC1 — five-column table, ready row ------------------------------------------------------
echo "AC1 — five-column ready row is claimed, written and committed"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0001 | A fixture row | develop | ready | 0000 |' 0001
out="$(run_claim 0001)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "row is set in-progress" '| 0001 | A fixture row | develop | in-progress | 0000 |'
assert_contains "item records the token" "$(cat "$FIX/.tickets/items/0001-fixture.md")" 'claimed_by: "tok0"'
assert_contains "the claim is committed" "$(git -C "$FIX" log -1 --format=%s)" 'Claim 0001 [tok0]'
assert_contains "nothing is left uncommitted" "clean$(git -C "$FIX" status --porcelain)" 'clean'

# --- AC2 — five-column table, blocked row ----------------------------------------------------
echo "AC2 — a blocked row is refused by its actual status"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0002 | A blocked row | develop | blocked | 0000 |' 0002
out="$(run_claim 0002)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the actual status" "$out" 'blocked'
assert_not_contains "does not report an empty status" "$out" "is ''"
assert_not_contains "does not read ownership from a column" "$out" 'owner'
assert_row "the row is untouched" '| 0002 | A blocked row | develop | blocked | 0000 |'

# --- AC3 — pre-0010 eight-column table -------------------------------------------------------
echo "AC3 — a pre-0010 eight-column table still claims"
scaffold "$EIGHT_HEAD" "$EIGHT_SEP" '| 0003 | An old row | bug | s | unit | ready | — | items/0003.md |' 0003
out="$(run_claim 0003)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "the Status cell is the one that changed" '| 0003 | An old row | bug | s | unit | in-progress | — | items/0003.md |'

# --- AC4 — a table with no Status column -----------------------------------------------------
echo "AC4 — a table with no Status column is an explicit error"
scaffold '| ID | Title | Next | Parent |' '|------|-------|------|--------|' '| 0004 | No status column | develop | 0000 |' 0004
out="$(run_claim 0004)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "quotes the header it found" "$out" 'ID | Title | Next | Parent'
assert_contains "says what is missing" "$out" 'Status'
assert_row "the row is untouched" '| 0004 | No status column | develop | 0000 |'

# --- FR1 — column order is not a contract ----------------------------------------------------
# Neither AC pins order-independence, and AC1 and AC3 alone are satisfiable by any parser that
# happens to try both indices. Status first is the cheapest case that only a by-name parser passes.
echo "FR1 — a reordered table claims by name, not by index"
scaffold '| Status | ID | Title | Next | Parent |' '|--------|------|-------|------|--------|' '| ready | 0005 | Reordered | develop | 0000 |' 0005
out="$(run_claim 0005)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "the Status cell is the one that changed" '| in-progress | 0005 | Reordered | develop | 0000 |'

# --- 0082 AC1, AC2 — a provisional touches: is written from expects: --------------------------
# The defect: `claim` committed the row and the ownership keys and then *printed* an instruction
# to set `touches:` by hand, so the one field the other window reads to decide what is safe to
# take was the only part of the claim that was neither written nor committed. AetherWorks 0091
# ran to completion with none.
echo "0082 AC1 — expects: is written as a provisional touches:, inside the claim commit"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0006 | Has expects | develop | ready | 0000 |' 0006 'expects:
  - src/alpha.ts
  - tests/alpha.test.ts'
out="$(run_claim 0006)" && rc=0 || rc=$?
item="$(cat "$FIX/.tickets/items/0006-fixture.md")"
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "touches: carries the whole expects list" "$item" 'touches:
  - src/alpha.ts
  - tests/alpha.test.ts
---'
assert_contains "expects: is left as queue wrote it" "$item" 'expects:
  - src/alpha.ts'
# Written is not committed, and committed is the whole reason this is a script. Assert on the
# commit's own diff rather than on the file, so a write left dirty cannot pass.
assert_contains "the provisional scope is IN the claim commit" \
  "$(git -C "$FIX" show --format= -U0 HEAD -- .tickets/items/0006-fixture.md)" \
  '+  - src/alpha.ts'
assert_contains "nothing is left uncommitted" "clean$(git -C "$FIX" status --porcelain)" 'clean'
assert_contains "the report says to narrow it" "$out" 'NARROW it'
assert_not_contains "does not tell the session the field is unset" "$out" 'now set touches:'

# --- 0082 AC3 — no expects: keeps today's behaviour -------------------------------------------
# A provisional scope invented from nothing would be worse than none (FR2), so the bare case has
# to stay bare AND say so — silence here reads as "a scope was written".
echo "0082 AC3 — an item with no expects: claims as it does today, and the report says so"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0007 | No expects | develop | ready | 0000 |' 0007
out="$(run_claim 0007)" && rc=0 || rc=$?
item="$(cat "$FIX/.tickets/items/0007-fixture.md")"
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "touches: is left empty" "$item" 'touches:
---'
assert_contains "the item is still claimed" "$item" 'claimed_by: "tok0"'
assert_contains "the report says the scope is unset" "$out" 'unset'

# --- 0082 AC4, AC5 — a foreign uncommitted QUEUE.md edit is refused, not narrated --------------
# The defect: `claim` detected another session's uncommitted row edit, said its commit would
# carry it, and committed anyway — AetherWorks 0091's row is attributed to `Claim 0034 [fc89]`.
# A script holding the lock can refuse instead of narrating.
echo "0082 AC4 — a foreign uncommitted QUEUE.md edit is refused and nothing is changed"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0008 | Ready row | develop | ready | 0000 |' 0008
printf '| 0009 | Another session mid-edit | develop | in-progress | 0000 |\n' >> "$FIX/.tickets/QUEUE.md"
before_queue="$(cat "$FIX/.tickets/QUEUE.md")"
before_item="$(cat "$FIX/.tickets/items/0008-fixture.md")"
before_head="$(git -C "$FIX" rev-parse HEAD)"
before_index="$(git -C "$FIX" diff --cached --name-only)"
out="$(run_claim 0008)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the row it would have carried" "$out" '0009 | Another session mid-edit'
assert_contains "says what to do about it" "$out" 'restore'
assert_eq "QUEUE.md is byte-identical" "$(cat "$FIX/.tickets/QUEUE.md")" "$before_queue"
assert_eq "the item is byte-identical" "$(cat "$FIX/.tickets/items/0008-fixture.md")" "$before_item"
assert_eq "the index is untouched" "$(git -C "$FIX" diff --cached --name-only)" "$before_index"
assert_eq "no claim was committed" "$(git -C "$FIX" rev-parse HEAD)" "$before_head"
assert_contains "the lock is not left behind" "none$(ls "$FIX/.tickets/.lock" 2>/dev/null)" 'none'

echo "0082 AC5 — that refusal reads as its own ground, not as one of the other three"
assert_contains "says it is refusing, not warning" "$out" 'refusing to claim'
assert_contains "names the actual cause" "$out" 'uncommitted'
assert_not_contains "is not the stage refusal" "$out" 'not ready'
assert_not_contains "is not the table-shape refusal" "$out" 'Status column'
assert_not_contains "is not the missing-row refusal" "$out" 'no row for'

# --- 0106 AC1, AC2 — a populated touches: is a verified scope and is never overwritten ---------
# The defect: on a RE-claim, `claim` printed `touches:` with the whole `expects:` seed and then
# stopped skipping the old entries at the first line that was not a `- ` bullet — a standalone
# comment. So the previous session's deliberately narrowed list came back BELOW the widened seed,
# with its explanatory comment now annotating the wrong list and every shared path listed twice
# (0039, then 0086, which is what made it systematic rather than a one-off).
#
# The fix is the rule `develop` already states for `expects:` versus `touches:` — a prediction never
# overwrites a verified scope — so the seed applies only where the field is EMPTY.
echo "0106 AC1 — a re-claim leaves a populated touches: exactly as the previous session narrowed it"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0010 | Re-claimed | develop | ready | 0000 |' 0010 'expects:
  - src/alpha.ts
  - src/beta.ts
  - tests/alpha.test.ts' 'touches:
  # narrowed: src/beta.ts is read, never written
  - src/alpha.ts'
out="$(run_claim 0010)" && rc=0 || rc=$?
item="$(cat "$FIX/.tickets/items/0010-fixture.md")"
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "the narrowed block survives intact, comment and all" "$item" 'touches:
  # narrowed: src/beta.ts is read, never written
  - src/alpha.ts
---'
assert_count "the kept path appears once, not twice" "$(touches_block 0010)" '  - src/alpha.ts' 1
# The ENTRY form, not the bare path: the narrowing comment names src/beta.ts too, so a substring
# match on the path alone fails against a correct result.
assert_not_contains "the seed did not re-add the path the narrowing excluded" "$(touches_block 0010)" '- src/beta.ts'
assert_contains "the item is still claimed" "$item" 'claimed_by: "tok0"'

echo "0106 AC2 — and the report says the field was left alone, and what it kept"
assert_contains "says it was left as the previous session set it" "$out" 'left as the previous session set it'
assert_contains "prints the paths it kept" "$out" 'src/alpha.ts'
assert_not_contains "does not tell the session a fresh seed was written" "$out" 'set provisionally from expects:'

# --- 0106 AC3 — a non-building stage gets no build scope --------------------------------------
# `verify` opens none of the files a build scope names — it writes the item and the queue — so a QA
# claim that seeded `expects:` reserved seven paths against the other window for a pass that touched
# none of them, which is exactly the suboptimal pick `touches:` exists to avoid.
echo "0106 AC3 — a row at next: verify is not seeded from expects:"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0011 | Up for QA | verify | ready | 0000 |' 0011 'expects:
  - src/alpha.ts
  - tests/alpha.test.ts'
out="$(run_claim 0011)" && rc=0 || rc=$?
item="$(cat "$FIX/.tickets/items/0011-fixture.md")"
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "touches: is left empty" "$item" 'touches:
---'
assert_contains "expects: is left as queue wrote it" "$item" 'expects:
  - src/alpha.ts'
assert_contains "the item is still claimed" "$item" 'claimed_by: "tok0"'
assert_contains "the report names the stage it declined to seed for" "$out" 'verify'
assert_contains "the report says why, not just that" "$out" 'does not build'
assert_not_contains "does not claim a provisional scope was written" "$out" 'set provisionally from expects:'

# --- 0145 AC6 — a stage that does not build is told touches: stays empty ------------------------
# The message used to say "Set it to what <stage> will write", while the design skill never asks a
# session to set the field and the empty-is-held ownership rule would then hold every file. A
# non-building claim already owns the only paths it writes, its item and its row.
for stage in verify design; do
  echo "0145 AC6 — a row at next: $stage is told touches: stays empty"
  scaffold "$FIVE_HEAD" "$FIVE_SEP" "| 0013 | Not a build | $stage | ready | 0000 |" 0013 'expects:
  - src/alpha.ts'
  out="$(run_claim 0013)" && rc=0 || rc=$?
  assert_rc "exits 0" "$rc" 0 "$out"
  assert_contains "says touches: stays empty" "$out" 'touches: stays empty'
  assert_contains "says the release reports any other path" "$out" 'the release will report'
  assert_not_contains "no longer asks for what $stage will write" "$out" "to what $stage will write"
done

echo "0106 AC3 — develop is still seeded, so the stage test is a test and not a switch-off"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0012 | To build | develop | ready | 0000 |' 0012 'expects:
  - src/alpha.ts'
out="$(run_claim 0012)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "touches: carries the expects list" "$(cat "$FIX/.tickets/items/0012-fixture.md")" 'touches:
  - src/alpha.ts
---'
assert_contains "the report says to narrow it" "$out" 'NARROW it'

# --- 0090 AC2 — a missing item file is refused before the row is edited ------------------------
# `claim` resolved `items/<id>-*.md` BELOW the `mv` that writes the Status cell, so a row whose item
# is missing or misnamed left QUEUE.md edited, uncommitted and — the trap released — unlocked: the
# same fail-open shape 0082 closed on two other paths. Asserted on QUEUE.md being byte-identical,
# not on the exit status, because a refusal that has already edited the row still exits non-zero.
echo "0090 AC2 — a row whose item file is missing leaves QUEUE.md untouched"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0011 | Item was never written | develop | ready | 0000 |' 0011
rm "$FIX/.tickets/items/0011-fixture.md"
git -C "$FIX" add -A && git -C "$FIX" commit -q -m "remove the item file"
before_queue="$(cat "$FIX/.tickets/QUEUE.md")"
before_head="$(git -C "$FIX" rev-parse HEAD)"
out="$(run_claim 0011)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the missing item as the cause" "$out" 'no item file for 0011'
assert_eq "QUEUE.md is byte-identical" "$(cat "$FIX/.tickets/QUEUE.md")" "$before_queue"
assert_eq "git sees no change to QUEUE.md" "$(git -C "$FIX" diff --name-only -- .tickets/QUEUE.md)" ""
assert_eq "nothing was committed" "$(git -C "$FIX" rev-parse HEAD)" "$before_head"
assert_contains "the lock is released on that refusal" "none$(ls "$FIX/.tickets/.lock" 2>/dev/null)" 'none'

# --- 0090 AC5 — the claim commit carries the Co-Authored-By trailer ----------------------------
# Same rule and same reading as in tests/close.test.sh and tests/handoff.test.sh: the trailer is
# owed by every AI-assisted commit, and a lifecycle commit a script makes on a session's behalf is
# one (`develop` Step 1, "A lifecycle commit is not exempt from it"). Through git's trailer parser,
# so a line that merely looks like one cannot satisfy it.
echo "0090 AC5 — the claim commit carries the Co-Authored-By trailer"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0012 | Trailer check | develop | ready | 0000 |' 0012
out="$(run_claim 0012)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "git parses a Co-Authored-By trailer on the claim commit" \
  "$(git -C "$FIX" log -1 --format='%(trailers:key=Co-Authored-By,valueonly)')" \
  'Claude <noreply@anthropic.com>'
assert_contains "the subject still names the claim" "$(git -C "$FIX" log -1 --format=%s)" 'Claim 0012 [tok0]'

# --- 0067 AC7 — an exclusive claim is refused while anything else is held ----------------------
# `expects: "*"` declares a change touching every file (references/CONCURRENCY.md, *A change that
# touches every file takes an exclusive claim*). Its first precondition is that NOTHING ELSE IS
# HELD, and a precondition only written down is a precondition remembered — this is it enforced.
#
# The pair of cases is the point. The refusal alone would be satisfied by a script that refuses
# EVERY `"*"` ticket, which would make the rule unusable rather than enforced; the second case is
# what pins that the refusal is about the holders and not about the asterisk.

# A second ticket, appended to the fixture as a held row with a token in its item. Written here
# rather than in `scaffold`, which builds exactly one row and one item.
# $3 is the held row's stage, default `develop`. A case about something other than 0234 FR28 holds
# its row at `verify`, since a second develop holder is now refused for its own reason (0234 AC31).
add_held() {
  printf '| %s | Another ticket | %s | in-progress | 0000 |\n' "$1" "${3:-develop}" >> "$FIX/.tickets/QUEUE.md"
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Held fixture
status: in-progress
expects:
  - some/other/file.md
claimed_by: "$2"
claimed_at: 2026-08-24T00:00:00Z
touches:
  - some/other/file.md
---

## Problem
ITEM
  git -C "$FIX" add -A
  git -C "$FIX" commit -q -m "held fixture"
}

echo "0067 AC7 — a \"*\" claim is refused while another ticket is held, naming the holders"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0020 | A cross-cutting rename | develop | ready | 0000 |' 0020 \
  "$(printf 'expects:\n  - "*"')"
add_held 0021 zz99
before_queue="$(cat "$FIX/.tickets/QUEUE.md")"
before_item="$(cat "$FIX/.tickets/items/0020-fixture.md")"
out="$(run_claim 0020)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the ticket that holds" "$out" '0021'
assert_contains "and its token"               "$out" 'zz99'
# `assert_contains` is satisfied by a string that has grown, so "wrote neither file" needs equality.
assert_eq "QUEUE.md is byte-for-byte unchanged" "$(cat "$FIX/.tickets/QUEUE.md")" "$before_queue"
assert_eq "the item is byte-for-byte unchanged" "$(cat "$FIX/.tickets/items/0020-fixture.md")" "$before_item"

echo "0067 AC7 — and the same ticket claims normally once nothing is held"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0020 | A cross-cutting rename | develop | ready | 0000 |' 0020 \
  "$(printf 'expects:\n  - "*"')"
out="$(run_claim 0020)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "the row is set in-progress" '| 0020 | A cross-cutting rename | develop | in-progress | 0000 |'
assert_contains "the item records the token" "$(cat "$FIX/.tickets/items/0020-fixture.md")" 'claimed_by: "tok0"'

# An ORDINARY ticket must still claim while another is held — the refusal is scoped to `"*"`, and
# without this case a script refusing every claim whenever anything is held would pass above.
echo "0067 AC7 — an ordinary ticket still claims while another is held"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0022 | An ordinary ticket | develop | ready | 0000 |' 0022 \
  "$(printf 'expects:\n  - just/one/file.md')"
add_held 0023 yy88 verify
out="$(run_claim 0022)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "the ordinary row is claimed" '| 0022 | An ordinary ticket | develop | in-progress | 0000 |'


# --- 0147 AC1-AC4 — a declared path that does not exist is NAMED, not reserved in silence ------
# The defect: `expects:` can name a file that has never existed — `0075` expected
# `tests/skill-prose.test.sh`, absent from the tree and from the whole history — and `claim` seeds
# it into `touches:` verbatim. A fictional path is then held scope, against which every other
# session's file-scope check compares, until somebody narrows it by hand. The claim is the cheapest
# moment to notice, because it is the moment the script is standing in the right place to look.
#
# A warning and never a refusal (FR2): declaring a file you are about to create is the common case
# for a new guard, and refusing it would make the field unusable for exactly the tickets that need
# it most.

# Files the fixture declares. Created AFTER `scaffold`, which rm -rf's the whole tree. Untracked is
# enough — the question the script asks is `does this resolve`, not `is this committed`.
mkfile() { mkdir -p "$FIX/$(dirname "$1")"; : > "$FIX/$1"; }

echo "0147 AC1 — the path that does not exist is named, and the one that does is not"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0030 | Mixed paths | develop | ready | 0000 |' 0030 'expects:
  - src/real.ts
  - tests/never-written.test.sh'
mkfile src/real.ts
out="$(run_claim 0030)" && rc=0 || rc=$?
assert_rc "exits 0 — a path that does not exist is a warning, not a refusal" "$rc" 0 "$out"
assert_contains "says which paths do not resolve"  "$out" 'do not exist in the working tree'
assert_contains "names the one that does not"      "$out" 'tests/never-written.test.sh'
assert_not_contains "and not the one that does"    "$out" 'src/real.ts'
# The warning is about the SEED, so the seed still has to have happened — a script that reported
# the path and then declined to write it would pass the three assertions above.
assert_contains "the fictional path is still seeded, because FR2 warns rather than refuses" \
  "$(cat "$FIX/.tickets/items/0030-fixture.md")" 'touches:
  - src/real.ts
  - tests/never-written.test.sh
---'

# AC2's claim is *unchanged output*, which `assert_contains` cannot make: it is satisfied by a
# string that has grown, and an unconditional line is precisely a string that has grown. Equality
# over the whole report is the only form that reds on the mutation the criterion names.
echo "0147 AC2 — an item whose every declared path exists reports exactly what it reports today"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0031 | All real | develop | ready | 0000 |' 0031 'expects:
  - src/alpha.ts
  - tests/alpha.test.ts'
mkfile src/alpha.ts
mkfile tests/alpha.test.ts
out="$(run_claim 0031)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "the report is byte-for-byte what it was before this ticket" "$out" \
"claimed 0031 with token tok0
touches: is set provisionally from expects: (2 paths) — NARROW it to what you will
actually open, and widen it the moment the work reaches further: ./claim 0031 tok0 --touches <path>..."

# `-f` reports every directory as absent, which is the mutation AC3 names. A directory is a
# perfectly ordinary thing for a ticket to declare — `tests/`, `items/` — and reporting one as
# fiction would make the warning noise on the first ticket that scoped itself broadly.
echo "0147 AC3 — a directory that exists and a glob that matches are neither of them missing"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0032 | Dir and glob | develop | ready | 0000 |' 0032 'expects:
  - src/
  - tests/*.test.sh'
mkdir -p "$FIX/src"
mkfile tests/one.test.sh
out="$(run_claim 0032)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_not_contains "nothing is reported as fiction at all" "$out" 'do not exist in the working tree'

# And the directory test is a test rather than a switch-off: a directory that is NOT there is still
# named. Without this case, a script that skipped every path ending in `/` would pass above.
echo "0147 AC3 — a directory that does not exist is still named"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0035 | Absent dir | develop | ready | 0000 |' 0035 'expects:
  - nowhere/at/all/'
out="$(run_claim 0035)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "the absent directory is named" "$out" 'nowhere/at/all/'

# FR4: *does not exist* and *exists but another claim holds it* are different facts and the script
# already keeps them apart — the holder report is the exclusive-claim refusal above, a different
# branch with a different exit code. The mutation this case exists for is the two being answered
# from one branch, which would turn every held path into a reported fiction.
echo "0147 AC4 — a path that exists and is held by another claim is not reported as missing"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0033 | Held path | develop | ready | 0000 |' 0033 'expects:
  - some/other/file.md'
add_held 0034 yy88 verify
mkfile some/other/file.md
out="$(run_claim 0033)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_not_contains "an existing path is not fiction just because it is held" \
  "$out" 'do not exist in the working tree'

# --- 0083 AC1 — a linked worktree is refused before the lock -----------------------------------
# A REAL `git worktree add`, never a simulated layout: the check reads git's own answer, and a faked
# directory would prove only that the harness can fake one (0083 NFR Testing). The design probe saw
# a claim from a detached worktree exit 0, commit onto the detached HEAD, and become unreachable from
# every branch once the worktree was removed — which the skills tell a session to do the same turn.
# "Changes nothing" is asserted as an unmoved HEAD plus a checksum of the backlog, not as a message.
echo "0083 AC1 — a claim from a linked worktree is refused and changes nothing"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0036 | Worktree row | develop | ready | 0000 |' 0036
WT="$FIX.wt"
git -C "$FIX" worktree add -q --detach "$WT"
before_head="$(git -C "$WT" rev-parse HEAD)"
before_sums="$(find "$WT/.tickets" -type f | LC_ALL=C sort | xargs cksum)"
out="$( (cd "$WT" && .tickets/claim 0036 tok0) 2>&1 )" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names a linked worktree" "$out" 'linked worktree'
assert_contains "cites CONCURRENCY.md" "$out" 'CONCURRENCY.md'
assert_contains "names the primary checkout to run from" "$out" "$(git -C "$FIX" rev-parse --show-toplevel)"
assert_eq "no commit lands on the worktree's HEAD" "$(git -C "$WT" rev-parse HEAD)" "$before_head"
assert_eq "the worktree's backlog is byte-identical" \
  "$(find "$WT/.tickets" -type f | LC_ALL=C sort | xargs cksum)" "$before_sums"

# --- 0234 AC27, AC28 — one develop session at a time ------------------------------------------
# A develop claim refuses while another develop row is held by a DIFFERENT token; the holder's own
# token passes (one session's gate), and a claim at another stage is not affected. "Changes nothing"
# is byte equality plus an unmoved HEAD; "the lock was released" is a following claim that succeeds.
# $1 id, $2 stage, $3 status, $4 token (empty for none). Appends a row and its item, then commits.
add_staged() {
  printf '| %s | Staged fixture | %s | %s | 0000 |\n' "$1" "$2" "$3" >> "$FIX/.tickets/QUEUE.md"
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Staged fixture
status: $3
expects:
claimed_by:${4:+ \"$4\"}
claimed_at:
touches:
---

## Problem
ITEM
  git -C "$FIX" add -A
  git -C "$FIX" commit -q -m "staged fixture $1"
}
dev_fixture() {
  scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0101 | Held develop | develop | in-progress | 0000 |' 0101
  sed -i.bak 's/^claimed_by:$/claimed_by: "aaaa"/; s/^status: ready$/status: in-progress/' \
    "$FIX/.tickets/items/0101-fixture.md" && rm -f "$FIX/.tickets/items/0101-fixture.md.bak"
  git -C "$FIX" commit -q -am "hold 0101"
  add_staged 0102 develop ready ""
  add_staged 0103 design ready ""
}

echo "0234 AC27 — a second develop claim under another token is refused and changes nothing"
dev_fixture
before_queue="$(cat "$FIX/.tickets/QUEUE.md")"
before_item="$(cat "$FIX/.tickets/items/0102-fixture.md")"
before_head="$(git -C "$FIX" rev-parse HEAD)"
out="$( (cd "$FIX" && .tickets/claim 0102 bbbb) 2>&1 )" && rc=0 || rc=$?
assert_rc "exits 1" "$rc" 1 "$out"
assert_contains "names the holding row"  "$out" '0101'
assert_contains "and its token"          "$out" 'aaaa'
assert_eq "QUEUE.md is byte-for-byte unchanged" "$(cat "$FIX/.tickets/QUEUE.md")" "$before_queue"
assert_row "0102's row still reads ready" '| 0102 | Staged fixture | develop | ready | 0000 |'
assert_eq "0102's item is byte-for-byte unchanged, claimed_by: empty" \
  "$(cat "$FIX/.tickets/items/0102-fixture.md")" "$before_item"
assert_eq "HEAD has not moved" "$(git -C "$FIX" rev-parse HEAD)" "$before_head"
out="$( (cd "$FIX" && .tickets/claim 0103 cccc) 2>&1 )" && rc=0 || rc=$?
assert_rc "a following design claim exits 0 at once — the lock was released" "$rc" 0 "$out"

echo "0234 AC28 — the holder's own token claims a second develop row; another stage is unaffected"
dev_fixture
out="$( (cd "$FIX" && .tickets/claim 0102 aaaa) 2>&1 )" && rc=0 || rc=$?
assert_rc "the same token exits 0 — one session's gate" "$rc" 0 "$out"
assert_row "0102 reads in-progress" '| 0102 | Staged fixture | develop | in-progress | 0000 |'
dev_fixture
add_staged 0104 verify ready ""
out="$( (cd "$FIX" && .tickets/claim 0104 dddd) 2>&1 )" && rc=0 || rc=$?
assert_rc "a verify claim exits 0 while develop 0101 is held" "$rc" 0 "$out"
assert_row "0104 reads in-progress" '| 0104 | Staged fixture | verify | in-progress | 0000 |'

# --- result -----------------------------------------------------------------------------------
echo
# --- 0092 — the lock is held THROUGH the commit, not merely around the edit ---------------------
# `CONCURRENCY.md`, *Lock every write to the backlog directory*: the lock covers the read, the write
# AND the commit. Releasing it just before the commit leaves every other observable identical —
# right files, a landed commit, no lock left — so only a witness at commit time tells the two apart.
# The pre-commit hook is the one tests/handoff.test.sh installs; each scaffold is a fresh repo, so
# the hook never outlives this case.
echo "0092 FR1 — claim holds the lock at the moment its commit runs"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 9470 | Locked through | develop | ready | 0000 |' 9470
cat > "$FIX/.git/hooks/pre-commit" <<'HOOK'
#!/bin/sh
if [ -d "$(git rev-parse --show-toplevel)/.tickets/.lock" ]; then
  echo held > "$(git rev-parse --show-toplevel)/.lock-witness"
else
  echo released > "$(git rev-parse --show-toplevel)/.lock-witness"
fi
exit 0
HOOK
chmod +x "$FIX/.git/hooks/pre-commit"
out="$(run_claim 9470)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
witness="$(cat "$FIX/.lock-witness" 2>/dev/null || echo MISSING)"
if [ "$witness" = held ]; then ok "the lock was held when the commit ran"; else
  bad "0092 — the lock (.tickets/.lock) was not held when claim's commit ran: the witness read $witness"; fi

# --- 0242 S1 — claim reads expects: and touches: through next's parser (FR13, FR14, FR16–FR21) --
# The seeder used to read only the `- ` block form, and the exclusive detector any `*`. Each case
# is one shape the two scripts answered differently.
NEXT_SRC="$ROOT/skills/queue/templates/next"
HANDOFF_SRC="$ROOT/skills/queue/templates/handoff"

echo "0242 AC18 — an inline [\"a\", \"b\"] expects: seeds touches: with a and b"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0240 | Inline expects | develop | ready | 0000 |' 0240 'expects: ["a", "b"]'
out="$(run_claim 0240)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "touches: holds a and b" "$(touches_block 0240)" 'touches:
  - a
  - b'

# AC19: one case over every written form, comparing what `./next develop` prints with what `claim`
# seeds, so the two readers cannot drift apart again. The comma scalar is FR14's form, parsed.
for form in 'expects:
  - src/one.ts
  - src/two.ts' 'expects: ["src/one.ts", "src/two.ts"]' 'expects: src/one.ts, src/two.ts'; do
  echo "0242 AC19/AC20 — next develop and claim name the same paths: $(printf '%s' "$form" | head -1)"
  scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0241 | Same paths | develop | ready | 0000 |' 0241 "$form"
  cp "$NEXT_SRC" "$FIX/.tickets/next"; chmod +x "$FIX/.tickets/next"
  git -C "$FIX" add -A; git -C "$FIX" commit -q -m "next"
  nexp="$( (cd "$FIX" && .tickets/next develop) 2>&1 | sed -n 's/^EXPECTS   //p' | tr -s ' ' '\n' | sed '/^$/d')"
  out="$(run_claim 0241)" && rc=0 || rc=$?
  assert_rc "claim exits 0" "$rc" 0 "$out"
  assert_eq "next develop prints both paths" "$nexp" 'src/one.ts
src/two.ts'
  assert_eq "claim seeds the paths next printed" "$(touches_block 0241 | sed -n 's/^  - //p')" "$nexp"
done

echo "0242 AC22 — no expects: and no touches: key: claim adds an empty key and handoff succeeds"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0242 | No scope keys | develop | ready | 0000 |' 0242 'next: develop' 'size: s'
cp "$HANDOFF_SRC" "$FIX/.tickets/handoff"; chmod +x "$FIX/.tickets/handoff"
git -C "$FIX" add -A; git -C "$FIX" commit -q -m "handoff"
out="$(run_claim 0242)" && rc=0 || rc=$?
assert_rc "claim exits 0" "$rc" 0 "$out"
assert_eq "the item carries an empty touches: key" "$(touches_block 0242)" 'touches:'
assert_contains "reported through the backfill note" "$out" 'item predated some of the claim keys; added them'
out="$( (cd "$FIX" && .tickets/handoff 0242 tok0 design) 2>&1 )" && rc=0 || rc=$?
assert_rc "handoff to design exits 0" "$rc" 0 "$out"
assert_not_contains "handoff does not refuse a missing key" "$out" 'has no: touches'

echo "0242 AC23 — expects: entries and no touches: key: touches: holds them exactly once"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0243 | Seed once | develop | ready | 0000 |' 0243 'expects:
  - src/alpha.ts
  - src/beta.ts' 'size: s'
out="$(run_claim 0243)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "touches: holds the entries once" "$(touches_block 0243)" 'touches:
  - src/alpha.ts
  - src/beta.ts'
assert_count "one touches: key" "$(cat "$FIX/.tickets/items/0243-fixture.md")" 'touches:' 1

echo "0242 AC24 — a populated inline touches: is left byte-identical"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0244 | Keep scope | develop | ready | 0000 |' 0244 'expects:
  - src/alpha.ts' 'touches: ["keep/me.md", "and/me.md"]'
out="$(run_claim 0244)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "touches: is unchanged" "$(touches_block 0244)" 'touches: ["keep/me.md", "and/me.md"]'

echo "0242 AC25 — a glob entry is not an exclusive claim"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0245 | Glob expects | develop | ready | 0000 |' 0245 'expects:
  - tests/*.test.sh'
add_held 0246 xx77 verify
out="$(run_claim 0245)" && rc=0 || rc=$?
assert_rc "exits 0 while another row is held" "$rc" 0 "$out"
assert_not_contains "is not refused as exclusive" "$out" 'exclusive claim over the whole tree'
assert_eq "touches: keeps the glob as written" "$(touches_block 0245)" 'touches:
  - tests/*.test.sh'

echo "0242 AC27 — claim names a collision with a held row's touches: and its holder"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0247 | Shares a file | develop | ready | 0000 |' 0247 'expects:
  - some/other/file.md
  - mine/only.md'
add_held 0248 ww66 verify
out="$(run_claim 0247)" && rc=0 || rc=$?
assert_rc "exits 0 — a report, not a refusal" "$rc" 0 "$out"
assert_contains "names the collision, the path and the holder" "$out" 'COLLIDES  0247 | some/other/file.md — held by 0248 [ww66]'
assert_not_contains "does not name an unshared path" "$out" 'mine/only.md — held'

echo "0242 AC27 — no collision, no report"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0249 | Clear | develop | ready | 0000 |' 0249 'expects:
  - mine/only.md'
add_held 0250 vv55 verify
out="$(run_claim 0249)" && rc=0 || rc=$?
assert_not_contains "says nothing collides" "$out" 'COLLIDES'

# --- 0242 S2 — the message is stage-aware, --help answers, --touches writes the scope (0066) ----
echo "0242 AC30 — a verify claim is not told to set touches:"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0260 | Up for QA | verify | ready | 0000 |' 0260 'expects:
  - src/alpha.ts'
out="$(run_claim 0260)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "says verify holds no file scope" "$out" 'verify holds no file scope'
for word in 'NARROW it' 'set it in' 'widen it'; do
  assert_not_contains "no instruction: $word" "$out" "$word"
done

echo "0242 AC30 — nor when the item still carries an earlier session's touches:"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0261 | Up for QA | verify | ready | 0000 |' 0261 'expects:
  - src/alpha.ts' 'touches:
  - src/alpha.ts'
out="$(run_claim 0261)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_not_contains "no instruction to widen it" "$out" 'widen it'
assert_contains "says verify holds no file scope" "$out" 'verify holds no file scope'

# The verify 357a bounce: the --touches branch printed "widen it" whatever the stage. FR29's write
# still happens at verify; only the instruction is gated on a building stage.
echo "0242 AC30 — nor when the verify claim is given --touches"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0270 | Up for QA | verify | ready | 0000 |' 0270 'expects:
  - src/alpha.ts'
out="$(cd "$FIX" && .tickets/claim 0270 tok0 --touches path/a 2>&1)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "the scope is still reported as written" "$out" 'touches: is set from --touches (1 paths)'
for word in 'NARROW it' 'set it in' 'widen it'; do
  assert_not_contains "no instruction: $word" "$out" "$word"
done
assert_contains "says verify holds no file scope" "$out" 'verify holds no file scope'

echo "0242 AC31 — a develop claim is told to set touches:"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0262 | Build it | develop | ready | 0000 |' 0262 'expects:
  - src/alpha.ts'
out="$(run_claim 0262)" && rc=0 || rc=$?
assert_contains "seeded: told to narrow it" "$out" 'NARROW it'
assert_contains "by command, not by a file to edit" "$out" './claim 0262 tok0 --touches <path>...'
assert_not_contains "no hand edit is named" "$out" '.tickets/items/'
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0263 | Build it | develop | ready | 0000 |' 0263
out="$(run_claim 0263)" && rc=0 || rc=$?
assert_contains "nothing to seed: told to set it, by command" "$out" 'set it before you open anything: ./claim 0263 tok0 --touches'
assert_not_contains "and not told it holds no scope" "$out" 'holds no file scope'

echo "0242 AC33 — ./claim --help prints usage and exits zero"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0264 | Anything | develop | ready | 0000 |' 0264
out="$(cd "$FIX" && .tickets/claim --help 2>&1)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "prints the usage line" "$out" 'usage: claim <id> [token] [--touches <path>...]'
assert_contains "documents --touches" "$out" '--touches <path>...'
assert_not_contains "does not read the flag as an id" "$out" 'no row for --help'
out="$(cd "$FIX" && .tickets/claim -h 2>&1)" && rc=0 || rc=$?
assert_rc "-h exits 0 too" "$rc" 0 "$out"
assert_eq "nothing was claimed" "$(git -C "$FIX" log --oneline | wc -l | tr -d ' ')" 1

echo "0242 AC38 — --touches writes exactly the named paths, in the claim's own commit"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0265 | Build it | develop | ready | 0000 |' 0265
out="$(cd "$FIX" && .tickets/claim 0265 tok0 --touches path/a path/b 2>&1)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "touches: holds path/a and path/b" "$(touches_block 0265)" 'touches:
  - path/a
  - path/b'
assert_row "the row reads in-progress" '| 0265 | Build it | develop | in-progress | 0000 |'
assert_eq "one commit on top of the fixture" "$(git -C "$FIX" log --oneline | wc -l | tr -d ' ')" 2
assert_eq "that commit is the claim" "$(git -C "$FIX" log -1 --format=%s)" 'Claim 0265 [tok0]'
assert_eq "and carries both files" "$(git -C "$FIX" show --name-only --format= HEAD | LC_ALL=C sort | tr '\n' ' ')" '.tickets/QUEUE.md .tickets/items/0265-fixture.md '
assert_eq "the tree is clean" "$(git -C "$FIX" status --porcelain)" ''
assert_contains "the report says the scope was declared" "$out" 'touches: is set from --touches (2 paths)'
assert_not_contains "and does not ask for it to be set" "$out" 'set it before'

echo "0242 AC39 — --touches never takes expects:'s paths"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0266 | Build it | develop | ready | 0000 |' 0266 'expects:
  - src/alpha.ts
  - src/beta.ts'
out="$(cd "$FIX" && .tickets/claim 0266 tok0 --touches path/a 2>&1)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "touches: holds only path/a" "$(touches_block 0266)" 'touches:
  - path/a'
assert_contains "expects: is left as queue wrote it" "$(cat "$FIX/.tickets/items/0266-fixture.md")" 'expects:
  - src/alpha.ts
  - src/beta.ts'

echo "0242 AC39 — --touches replaces an earlier session's touches:, never merges with it"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0267 | Build it | develop | ready | 0000 |' 0267 'expects:
  - src/alpha.ts' 'touches:
  - old/one.md
  - old/two.md'
out="$(cd "$FIX" && .tickets/claim 0267 tok0 --touches path/a 2>&1)" && rc=0 || rc=$?
assert_eq "touches: holds only path/a" "$(touches_block 0267)" 'touches:
  - path/a'

echo "0242 FR29 — --touches with no path, or an unknown flag, refuses and changes nothing"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0268 | Build it | develop | ready | 0000 |' 0268
for args in '0268 tok0 --touches' '0268 tok0 --frobnicate x' '0268 --touches' '--frobnicate'; do
  # shellcheck disable=SC2086
  out="$(cd "$FIX" && .tickets/claim $args 2>&1)" && rc=0 || rc=$?
  assert_rc "claim $args exits 2" "$rc" 2 "$out"
  assert_contains "claim $args prints usage" "$out" 'usage: claim'
done
assert_row "the row is untouched" '| 0268 | Build it | develop | ready | 0000 |'
assert_eq "no commit was made" "$(git -C "$FIX" log --oneline | wc -l | tr -d ' ')" 1
assert_eq "no lock is left" "$([ -e "$FIX/.tickets/.lock" ] && echo held || echo free)" free

# --- 0242 S7 (0235), 0257 — the backlog is written on one branch -------------------------------
# Every fixture above starts on `main` (FR57). These move to a work branch, or name another shared
# branch, and assert 0257 FR8: the write refuses only when the shared branch carries a backlog
# commit HEAD lacks, and then up front — no commit, byte-identical backlog, no lock taken.
backlog_sums() { find "$FIX/.tickets" -type f | LC_ALL=C sort | xargs cksum; }
commits() { git -C "$FIX" rev-list --count HEAD; }
branches() { git -C "$FIX" branch --list --format='%(refname:short)' | LC_ALL=C sort | tr '\n' ' '; }
# commit_on <branch> <path>: one commit on <branch> touching <path>, then back to where HEAD was
commit_on() {
  co_back="$(git -C "$FIX" symbolic-ref --short HEAD)"
  git -C "$FIX" switch -q "$1"
  mkdir -p "$(dirname "$FIX/$2")"; echo "$1" >> "$FIX/$2"
  git -C "$FIX" add -- "$2"; git -C "$FIX" commit -q -m "on $1" -- "$2"
  git -C "$FIX" switch -q "$co_back"
}

echo "0257 AC4 — a claim on a work branch with nothing to merge writes there and adds no branch"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0280 | Work branch | develop | ready | 0000 |' 0280
git -C "$FIX" switch -q -c work
before_b="$(branches)"; before_n="$(commits)"
out="$(cd "$FIX" && .tickets/claim 0280 tok0 2>&1)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "the claim commit lands on work" "$(commits)" "$((before_n + 1))"
assert_eq "HEAD is still work" "$(git -C "$FIX" symbolic-ref --short HEAD)" work
assert_eq "main did not move" "$(git -C "$FIX" rev-list --count main)" "$before_n"
assert_eq "the branch list is unchanged" "$(branches)" "$before_b"

echo "0257 AC4 — a main commit outside the backlog directory is no divergence"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0287 | Code only | develop | ready | 0000 |' 0287
git -C "$FIX" switch -q -c work
commit_on main src/app.txt
out="$(cd "$FIX" && .tickets/claim 0287 tok0 2>&1)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"

echo "0257 AC5 — a backlog commit on main that work lacks refuses, changes nothing, takes no lock"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0288 | Behind | develop | ready | 0000 |' 0288
git -C "$FIX" switch -q -c work
commit_on main .tickets/from-main.md
before_sums="$(backlog_sums)"; before_n="$(commits)"; before_b="$(branches)"
out="$(cd "$FIX" && .tickets/claim 0288 tok0 2>&1)" && rc=0 || rc=$?
assert_rc "exits 1" "$rc" 1 "$out"
assert_contains "names main and the count" "$out" "refusing to claim 0288: 'main' has 1 backlog commit(s) this checkout's HEAD lacks"
assert_contains "names git merge main" "$out" "bring them in with: git merge main, then re-run"
assert_not_contains "never suggests a switch" "$out" "git switch"
assert_not_contains "never suggests a new branch" "$out" "checkout -b"
assert_contains "says nothing changed" "$out" 'nothing was changed and no lock was taken'
assert_contains "cites the section" "$out" "see references/CONCURRENCY.md, 'The backlog is written on one branch'"
assert_eq "no commit is added" "$(commits)" "$before_n"
assert_eq "QUEUE.md and the item are byte-identical" "$(backlog_sums)" "$before_sums"
assert_eq "no lock exists" "$([ -e "$FIX/.tickets/.lock" ] && echo held || echo free)" free
git -C "$FIX" merge -q --no-edit main
out="$(cd "$FIX" && .tickets/claim 0288 tok0 2>&1)" && rc=0 || rc=$?
assert_rc "after git merge main it exits 0" "$rc" 0 "$out"
assert_eq "and the branch list is unchanged" "$(branches)" "$before_b"

echo "0257 AC6 — origin/main carrying a backlog commit HEAD lacks refuses, naming origin/main"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0289 | Remote ahead | develop | ready | 0000 |' 0289
git -C "$FIX" switch -q -c work
commit_on main .tickets/from-origin.md
git -C "$FIX" update-ref refs/remotes/origin/main main
git -C "$FIX" update-ref refs/heads/main main~1
out="$(cd "$FIX" && .tickets/claim 0289 tok0 2>&1)" && rc=0 || rc=$?
assert_rc "with local main behind it exits 1" "$rc" 1 "$out"
assert_contains "naming origin/main" "$out" "'origin/main' has 1 backlog commit(s)"
assert_contains "and git merge origin/main" "$out" "git merge origin/main"
git -C "$FIX" branch -q -D main
out="$(cd "$FIX" && .tickets/claim 0289 tok0 2>&1)" && rc=0 || rc=$?
assert_rc "with no local main it exits 1" "$rc" 1 "$out"
assert_contains "still naming origin/main" "$out" "'origin/main' has 1 backlog commit(s)"

echo "0257 AC6 — a clone with neither main nor origin/main writes"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0290 | No main | develop | ready | 0000 |' 0290
git -C "$FIX" branch -q -m main trunk
out="$(cd "$FIX" && .tickets/claim 0290 tok0 2>&1)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"

echo "0242 AC70, 0257 — shared_branch: with a trailing comment names the branch diverged from"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0281 | Keyed | develop | ready | 0000 |' 0281
printf 'shared_branch: trunk  # ours\n' > "$FIX/.tickets/config.yml"
git -C "$FIX" add -A; git -C "$FIX" commit -q -m "key"
git -C "$FIX" branch -q trunk
commit_on trunk .tickets/from-trunk.md
out="$(cd "$FIX" && .tickets/claim 0281 tok0 2>&1)" && rc=0 || rc=$?
assert_rc "on main behind trunk it exits 1" "$rc" 1 "$out"
assert_contains "naming 'trunk' as the shared branch" "$out" "'trunk' has 1 backlog commit(s) this checkout's HEAD lacks, and the shared branch is 'trunk'"
assert_contains "and its merge" "$out" "git merge trunk"
git -C "$FIX" merge -q --no-edit trunk
out="$(cd "$FIX" && .tickets/claim 0281 tok0 2>&1)" && rc=0 || rc=$?
assert_rc "after the merge it exits 0" "$rc" 0 "$out"

echo "0242 AC71, 0257 — with no key, origin/HEAD names the branch"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0282 | Remote head | develop | ready | 0000 |' 0282
git -C "$FIX" branch -q develop
commit_on develop .tickets/from-develop.md
git -C "$FIX" update-ref refs/remotes/origin/develop develop
git -C "$FIX" branch -q -D develop
git -C "$FIX" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/develop
commit_on main .tickets/unrelated-main.md
out="$(cd "$FIX" && .tickets/claim 0282 tok0 2>&1)" && rc=0 || rc=$?
assert_rc "on main behind origin/develop it exits 1" "$rc" 1 "$out"
assert_contains "naming 'origin/develop'" "$out" "'origin/develop' has 1 backlog commit(s) this checkout's HEAD lacks, and the shared branch is 'develop'"

echo "0242 AC72, 0257 — the key is consulted before origin/HEAD"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0283 | Both | develop | ready | 0000 |' 0283
printf 'shared_branch: trunk\n' > "$FIX/.tickets/config.yml"
git -C "$FIX" add -A; git -C "$FIX" commit -q -m "key"
git -C "$FIX" branch -q develop
commit_on develop .tickets/from-develop.md
git -C "$FIX" update-ref refs/remotes/origin/develop develop
git -C "$FIX" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/develop
out="$(cd "$FIX" && .tickets/claim 0283 tok0 2>&1)" && rc=0 || rc=$?
assert_rc "behind develop but keyed to an absent trunk it exits 0" "$rc" 0 "$out"

echo "0242 AC73, 0257 AC6 — a detached HEAD still refuses"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0284 | Detached | develop | ready | 0000 |' 0284
git -C "$FIX" checkout -q --detach
before_n="$(commits)"
out="$(cd "$FIX" && .tickets/claim 0284 tok0 2>&1)" && rc=0 || rc=$?
assert_rc "exits 1" "$rc" 1 "$out"
assert_contains "names the detached HEAD" "$out" "this checkout is on a detached HEAD"
assert_not_contains "never suggests a switch" "$out" "git switch"
assert_eq "no commit is added" "$(commits)" "$before_n"

echo "0242 AC74 — the branch check comes before the lock"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0285 | Locked | develop | ready | 0000 |' 0285
git -C "$FIX" switch -q -c feature
commit_on main .tickets/from-main.md
mkdir "$FIX/.tickets/.lock"; echo other > "$FIX/.tickets/.lock/held-by"
out="$(cd "$FIX" && .tickets/claim 0285 tok0 2>&1)" && rc=0 || rc=$?
assert_contains "prints FR42's first line" "$out" "refusing to claim 0285: 'main' has 1 backlog commit(s)"
assert_not_contains "and not the lock-held message" "$out" 'backlog is locked by'
assert_eq "the other session's lock is still there" "$(cat "$FIX/.tickets/.lock/held-by" 2>/dev/null)" other

# --- 0245 — the default token is minted without xxd ---------------------------------------------
# `xxd` ships with vim, not coreutils, and the cloud image these sessions run on has none: the old
# mint died at `xxd: not found` before the lock. The case keeps every PATH directory that holds no
# `xxd` as it is, and replaces each one that does with a directory linking all of its commands but
# `xxd` — so it reds on a host that HAS xxd as well as one without. Linking the whole PATH instead
# breaks wrappers that find the real command by skipping their own directory.
echo "0245 AC1/AC2 — ./claim with no token mints four hex digits on a PATH with no xxd"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0286 | No xxd | develop | ready | 0000 |' 0286
NOXXD="$FIX.wt/noxxd-bin"
mkdir -p "$NOXXD"
# An `xxd` that fails, first on PATH: claim must mint its token without it. A PATH with xxd taken
# out meant mirroring whole system directories, which Git Bash cannot do with symlinks.
printf '#!/bin/sh\necho "xxd was called" >&2\nexit 127\n' > "$NOXXD/xxd"
chmod +x "$NOXXD/xxd"
NOXXD_PATH="$NOXXD:$PATH"
assert_eq "the fixture PATH puts the failing xxd first" "$(PATH="$NOXXD_PATH" command -v xxd)" "$NOXXD/xxd"
out="$(cd "$FIX" && PATH="$NOXXD_PATH" .tickets/claim 0286 2>&1)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
tok="$(printf '%s\n' "$out" | sed -n 's/^claimed 0286 with token \(.*\)$/\1/p')"
assert_eq "prints a four-hex token" "$(printf '%s' "$tok" | grep -Ec '^[0-9a-f]{4}$' || true)" 1
# Distinct fallbacks, so an empty claimed_by: and an empty token cannot agree with each other.
cb="$(sed -n 's/^claimed_by: "\(.*\)"$/\1/p' "$FIX/.tickets/items/0286-fixture.md")"
assert_eq "claimed_by: carries that token" "${cb:-<no claimed_by>}" "${tok:-<no token>}"
assert_eq "the commit subject carries that token" "$(git -C "$FIX" log -1 --format=%s)" "Claim 0286 [$tok]"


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

echo "0243 AC1 — a slice is claimed while a sibling slice is held, and the sibling is untouched"
sl_fixture develop design
sl_run claim 0011
sl_is "0011 is claimed by its own id, with no row of its own" "$(sl_fm 0011 status)" "in-progress"
sl_is "the epic's row shows its first open child, now held" "$(sl_cell 0010 5)" "in-progress"
sl_before="$(sl_sum 0011)"
sl_run claim 0012 && sl_rc=0 || sl_rc=$?
sl_is "./claim 0012 succeeds beside 0011's claim" "$sl_rc" "0"
sl_is "0012 is held" "$(sl_fm 0012 status)" "in-progress"
sl_is "0011's item file is byte-unchanged" "$(sl_sum 0011)" "$sl_before"
sl_is "0011's claim is unchanged" "$(sl_fm 0011 claimed_by)" "$(sl_tok 0011)"
sl_is "a later slice's claim leaves the epic's row alone" "$(sl_cell 0010 4)|$(sl_cell 0010 5)" "develop|in-progress"

echo "0243 AC10 — an active epic is claimed by queue beside a held slice, and holds only itself"
sl_fixture develop design
sl_run claim 0011
sl_q="$(cat "$FIX/.tickets/QUEUE.md")"
sl_run claim 0010 && sl_rc=0 || sl_rc=$?
sl_is "./claim 0010 succeeds on status: active" "$sl_rc" "0"
sl_is "the epic is held" "$(sl_fm 0010 status)" "in-progress"
sl_is "and seeds no build scope" "$(sl_fm 0010 touches)" ""
sl_is "the epic's claim writes no row" "$(cat "$FIX/.tickets/QUEUE.md")" "$sl_q"
sl_is "only the epic's item is in the claim commit" "$(git -C "$FIX" show --name-only --format= HEAD)" ".tickets/items/0010-outcome.md"
sl_run claim 0012 && sl_rc=0 || sl_rc=$?
sl_is "./claim 0012 still succeeds after it" "$sl_rc" "0"
sl_fixture develop design
sl_q="$(cat "$FIX/.tickets/QUEUE.md")"
sl_run claim 0010
sl_is "with no slice held, the epic's claim still writes no row" "$(cat "$FIX/.tickets/QUEUE.md")" "$sl_q"

echo "0243 FR18 — a held develop slice is the one develop session, read from its item"
sl_fixture develop develop
sl_run claim 0011
sl_run claim 0020 && sl_rc=0 || sl_rc=$?
sl_is "a develop claim on another row refuses while a develop slice is held" "$sl_rc" "1"
case "$(sl_out)" in *"0011 ["*) ok "and names the slice holding it" ;; *) bad "and names the slice holding it"; sl_out | sed 's/^/         /' ;; esac

# --- 0269 — the holder re-scopes touches: by script; one --touches argument is one entry -------
# U1: `develop` Step 1 says to widen `touches:` the moment the work reaches further, and the holder's
# own `./claim <id> <token> --touches` was refused "not ready", so every widening was a hand edit.
# U2: the arguments were space-joined, so `'path  # note'` became four entries, `#` among them.
echo "0269 AC1 — the holder's ./claim <id> <token> --touches rewrites touches: and nothing else"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0280 | Build it | develop | ready | 0000 |' 0280 'expects:
  - src/alpha.ts'
(cd "$FIX" && .tickets/claim 0280 t1 >/dev/null 2>&1)
before_queue="$(cat "$FIX/.tickets/QUEUE.md")"
before_rest="$(grep -v '^  - ' "$FIX/.tickets/items/0280-fixture.md")"
before_n="$(git -C "$FIX" log --oneline | wc -l | tr -d ' ')"
out="$(cd "$FIX" && .tickets/claim 0280 t1 --touches a b 2>&1)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "touches: is exactly a, b" "$(touches_block 0280)" 'touches:
  - a
  - b'
assert_contains "the status stays in-progress" "$(cat "$FIX/.tickets/items/0280-fixture.md")" 'status: in-progress'
assert_contains "the claim keeps its token" "$(cat "$FIX/.tickets/items/0280-fixture.md")" 'claimed_by: "t1"'
assert_eq "nothing else in the item changed" "$(grep -v '^  - ' "$FIX/.tickets/items/0280-fixture.md")" "$before_rest"
assert_eq "QUEUE.md is unchanged" "$(cat "$FIX/.tickets/QUEUE.md")" "$before_queue"
assert_eq "one new commit" "$(git -C "$FIX" log --oneline | wc -l | tr -d ' ')" "$((before_n + 1))"
assert_eq "it touches only the item file" "$(git -C "$FIX" show --name-only --format= HEAD)" '.tickets/items/0280-fixture.md'
assert_eq "the tree is clean" "$(git -C "$FIX" status --porcelain)" ''
assert_eq "the lock is released" "$([ -d "$FIX/.tickets/.lock" ] && echo held || echo free)" free
assert_contains "the report says the scope was re-set" "$out" 'touches: of 0280 is now these 2 paths'

echo "0269 AC1 — the holder may annotate an entry when widening"
out="$(cd "$FIX" && .tickets/claim 0280 t1 --touches a 'tests/b.test.sh  # mutated and restored, transient' 2>&1)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "touches: holds the annotated entry whole" "$(touches_block 0280)" 'touches:
  - a
  - tests/b.test.sh  # mutated and restored, transient'

echo "0269 AC1 — a holder whose item file is dirty is refused before anything is written"
printf '\nan uncommitted note\n' >> "$FIX/.tickets/items/0280-fixture.md"
before_item="$(cat "$FIX/.tickets/items/0280-fixture.md")"
before_n="$(git -C "$FIX" log --oneline | wc -l | tr -d ' ')"
out="$(cd "$FIX" && .tickets/claim 0280 t1 --touches c 2>&1)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the fix" "$out" 'commit them by pathspec first'
assert_eq "the item is unchanged" "$(cat "$FIX/.tickets/items/0280-fixture.md")" "$before_item"
assert_eq "no commit" "$(git -C "$FIX" log --oneline | wc -l | tr -d ' ')" "$before_n"
assert_eq "the lock is released" "$([ -d "$FIX/.tickets/.lock" ] && echo held || echo free)" free

echo "0269 AC2 — any other token is refused and nothing changes"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0281 | Build it | develop | ready | 0000 |' 0281 'expects:
  - src/alpha.ts'
(cd "$FIX" && .tickets/claim 0281 t1 >/dev/null 2>&1)
before_queue="$(cat "$FIX/.tickets/QUEUE.md")"
before_item="$(cat "$FIX/.tickets/items/0281-fixture.md")"
before_n="$(git -C "$FIX" log --oneline | wc -l | tr -d ' ')"
out="$(cd "$FIX" && .tickets/claim 0281 t2 --touches a 2>&1)" && rc=0 || rc=$?
assert_rc_nonzero "t2 exits non-zero" "$rc" "$out"
assert_eq "the item is unchanged" "$(cat "$FIX/.tickets/items/0281-fixture.md")" "$before_item"
assert_eq "QUEUE.md is unchanged" "$(cat "$FIX/.tickets/QUEUE.md")" "$before_queue"
assert_eq "no commit" "$(git -C "$FIX" log --oneline | wc -l | tr -d ' ')" "$before_n"
assert_eq "the lock is released" "$([ -d "$FIX/.tickets/.lock" ] && echo held || echo free)" free
out="$(cd "$FIX" && .tickets/claim 0281 --touches a 2>&1)" && rc=0 || rc=$?
assert_rc_nonzero "a minted token is refused too" "$rc" "$out"
assert_eq "the item is still unchanged" "$(cat "$FIX/.tickets/items/0281-fixture.md")" "$before_item"

echo "0269 AC3 — each --touches argument is one entry, its comment kept"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0282 | Build it | develop | ready | 0000 |' 0282
out="$(cd "$FIX" && .tickets/claim 0282 --touches 'src/x.js  # transient' src/y.js 2>&1)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_eq "touches: holds exactly two entries, the first with its comment" "$(touches_block 0282)" 'touches:
  - src/x.js  # transient
  - src/y.js'
assert_contains "the report counts two" "$out" 'touches: is set from --touches (2 paths)'

echo "0269 AC4 — an annotated touches: entry collides on its path, never on its comment"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0283 | Held for QA | verify | ready | 0000 |' 0283
(cd "$FIX" && .tickets/claim 0283 hh11 --touches 'src/x.js  # transient' >/dev/null 2>&1)
printf '| 0284 | Wants x | develop | ready | 0000 |\n' >> "$FIX/.tickets/QUEUE.md"
cat > "$FIX/.tickets/items/0284-fixture.md" <<'ITEM'
---
id: "0284"
title: Wants x
status: ready
expects:
  - src/x.js
  - transient
claimed_by:
claimed_at:
touches:
---

## Problem
ITEM
git -C "$FIX" add -A && git -C "$FIX" commit -q -m "second row"
out="$(run_claim 0284)" && rc=0 || rc=$?
assert_rc "exits 0 — a report, not a refusal" "$rc" 0 "$out"
assert_contains "the overlap names src/x.js and its holder" "$out" 'COLLIDES  0284 | src/x.js — held by 0283 [hh11]'
assert_not_contains "the comment's words are not read as a path" "$out" 'src/x.js transient'

echo "two or more paths reach awk on macOS: claim seeds them and re-scopes to them"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0290 | Two paths | develop | ready | 0000 |' 0290 'expects:
  - src/one.ts
  - src/two.ts'
out="$(run_claim 0290)" && rc=0 || rc=$?
assert_rc "claim exits 0" "$rc" 0 "$out"
assert_contains "touches: holds both expects: paths" "$(cat "$FIX/.tickets/items/0290-fixture.md")" 'touches:
  - src/one.ts
  - src/two.ts'
assert_not_contains "awk was never handed a line break" "$out" 'newline in string'
out="$(cd "$FIX" && .tickets/claim 0290 tok0 --touches src/three.ts src/four.ts 2>&1)" && rc=0 || rc=$?
assert_rc "the holder's re-scope exits 0" "$rc" 0 "$out"
assert_contains "touches: holds both new paths" "$(cat "$FIX/.tickets/items/0290-fixture.md")" 'touches:
  - src/three.ts
  - src/four.ts'

echo "a re-scope to the same paths is not a busy git (retro 2026-12-25)"
before="$(git -C "$FIX" rev-list --count HEAD)"
out="$(cd "$FIX" && .tickets/claim 0290 tok0 --touches src/three.ts src/four.ts 2>&1)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "says the paths are already these" "$out" 'already exactly these paths'
assert_not_contains "never says git is busy" "$out" 'git busy'
assert_contains "adds no commit" "$(git -C "$FIX" rev-list --count HEAD)" "$before"

echo "BACKLOG_COMMIT_TRAILER replaces the fixed trailer (retro 2026-12-25)"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0292 | Own trailer | develop | ready | 0000 |' 0292
out="$(cd "$FIX" && BACKLOG_COMMIT_TRAILER='Co-Authored-By: Fixture <fixture@example.com>' .tickets/claim 0292 2>&1)" || true
assert_contains "the commit carries it" "$(git -C "$FIX" log -1 --format=%B)" 'Co-Authored-By: Fixture <fixture@example.com>'

# --- 0277 AC2 — a waiting row's refusal names the scripted way back ----------------------------
echo "0277 AC2 — a waiting row is refused naming ./reopen --resume, and no other status is"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0277 | A waiting row | verify | waiting | 0000 |' 0277
sed -i.bak 's/^status: ready$/status: waiting/' "$FIX/.tickets/items/0277-fixture.md" && rm "$FIX/.tickets/items/0277-fixture.md.bak"
git -C "$FIX" commit -qam "0277 waits"
before="$(git -C "$FIX" rev-parse HEAD)"
out="$(run_claim 0277)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the resume with this row's id" "$out" './reopen 0277 --resume'
assert_contains "and how to record the answer" "$out" '--answer'
assert_eq "commits nothing and leaves the tree clean" "$(git -C "$FIX" rev-parse HEAD)$(git -C "$FIX" status --porcelain)" "$before"
for st in in-progress blocked; do
  scaffold "$FIVE_HEAD" "$FIVE_SEP" "| 0278 | A $st row | develop | $st | 0000 |" 0278
  out="$(run_claim 0278)" && rc=0 || rc=$?
  assert_rc_nonzero "a row at $st is still refused" "$rc" "$out"
  assert_not_contains "and is not offered --resume" "$out" '--resume'
done

echo "$PASS passed, $FAIL failed"
TALLIED=1
[ "$FAIL" -eq 0 ] || exit 1
