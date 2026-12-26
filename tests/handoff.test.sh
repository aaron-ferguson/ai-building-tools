#!/bin/sh
#
# Behavioural guard for skills/queue/templates/handoff (0081).
#
# The hand-off is the third lifecycle transition and was the only one done by hand. Two defects
# put it here, both measured in AetherWorks and both invisible in the git record afterwards:
#
#   1. A hand-off commit set the token, the timestamp and `touches:` but NOT `next` and `status`,
#      because the edit was written against `status: ready` while the item read
#      `status: in-progress`. It no-oped, and the commit proceeded anyway — leaving a row reading
#      `verify | ready` over an item reading `develop | in-progress`, which is precisely the drift
#      `./next --drift` exists to catch, produced by the prescribed procedure (item 0087).
#   2. A stage released its claim BEFORE its last write, so for 29 seconds a row read takeable
#      while its holder was still committing to it (item 0051, commits 39b858b and 844d328).
#
# So the assertions here are about the RESULTING STATE, never about whether an edit ran: a no-op
# is the defect, and a no-op that reports success is indistinguishable from a real hand-off
# unless something reads the file back. Every refusal is asserted on its MESSAGE and on the
# fixture being byte-for-byte unchanged — `exits non-zero` is satisfied by the silent refusal the
# rule forbids (`testing-conventions.md`).
#
# Defect 2 has no runtime form: ordering is prose, so the last cases grep the skills and
# references/CONCURRENCY.md for the rule and its reason.
#
# Usage:  tests/handoff.test.sh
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
HANDOFF_SRC="$ROOT/skills/queue/templates/handoff"
NEXT_SRC="$ROOT/skills/queue/templates/next"
[ -f "$HANDOFF_SRC" ] || { echo "no handoff script at $HANDOFF_SRC" >&2; exit 2; }

PASS=0
FAIL=0
FIX=""

cleanup() { [ -n "$FIX" ] && rm -rf "$FIX" "$FIX.wt"; return 0; }
trap 'announce_abort cleanup' EXIT
trap cleanup INT TERM

# --- assertions -------------------------------------------------------------------------------
# The same pair many suites carry: every
# assertion reports what it matched against, always on FAIL and on a pass only under SHOW_MATCHED,
# so a green run stays one line per case. A suite here is self-contained and sources nothing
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

# Match the whole row rather than looking a cell up by index: a harness that reimplements the
# parser under test passes and fails with it (the defect tests/claim.test.sh records).
# Whole-string equality, for "this file is byte-identical to what it was". assert_contains would
# pass on a file that had merely GROWN, which is the direction a wrongly-carried row moves it.
assert_eq() {
  if [ "$2" = "$3" ]; then ok "$1"; saw_on_pass "$2"; else
    bad "$1"; echo "         expected exactly: $3"; saw "$2"; fi
}

assert_row() {
  table="$(sed -n '/^|/p' "$FIX/.tickets/QUEUE.md")"
  if grep -Fxq -- "$2" "$FIX/.tickets/QUEUE.md"; then
    ok "$1"; saw_on_pass "$table"
  else
    bad "$1"; echo "         expected row: $2"; saw "$table"
  fi
}

assert_item_line() {
  body="$(cat "$FIX/.tickets/items/$ID_UNDER_TEST-fixture.md")"
  if printf '%s\n' "$body" | grep -Fxq -- "$2"; then
    ok "$1"; saw_on_pass "$body"
  else
    bad "$1"; echo "         expected line: $2"; saw "$body"
  fi
}

assert_no_item_line() {
  body="$(cat "$FIX/.tickets/items/$ID_UNDER_TEST-fixture.md")"
  if printf '%s\n' "$body" | grep -Fxq -- "$2"; then
    bad "$1"; echo "         expected NO line: $2"; saw "$body"
  else
    ok "$1"; saw_on_pass "$body"
  fi
}

# A refusal that edits half a file and then exits non-zero satisfies "refuses"; it does not
# satisfy "changes nothing". Fingerprint every backlog file, not just the two the script writes.
fingerprint() { find "$FIX/.tickets" -type f ! -path '*/.lock/*' | LC_ALL=C sort | xargs cksum; }

assert_unchanged() {
  if [ "$2" = "$(fingerprint)" ]; then ok "$1"; else
    bad "$1"; saw "the backlog changed:
$(cd "$FIX" && git status --porcelain)"; fi
}

# --- fixture ----------------------------------------------------------------------------------
# $1 header, $2 separator, $3 the data row, $4 id, $5 item `next:`, $6 item `status:`,
# $7 item `claimed_by:` (bare, unquoted, empty for none).
scaffold() {
  cleanup
  FIX="$(mktemp -d)"
  ID_UNDER_TEST="$4"
  mkdir -p "$FIX/.tickets/items"
  git -C "$FIX" init -q -b main
  git -C "$FIX" config user.email test@example.invalid
  git -C "$FIX" config user.name "handoff test"

  {
    printf '# Backlog\n\n'
    printf '%s\n%s\n%s\n' "$1" "$2" "$3"
  } > "$FIX/.tickets/QUEUE.md"

  by=""
  [ -z "$7" ] || by="\"$7\""

  cat > "$FIX/.tickets/items/$4-fixture.md" <<ITEM
---
id: "$4"
title: Fixture
type: feature
next: $5
status: $6
qa_level: unit
blocked_by: []
expects:
  - src/one.ts
claimed_by: $by
claimed_at: 2026-09-01T00:00:00Z
touches:
  - src/one.ts
  - src/two.ts
---

## Problem

A fixture.
ITEM

  cp "$HANDOFF_SRC" "$FIX/.tickets/handoff"
  chmod +x "$FIX/.tickets/handoff"
  [ ! -f "$NEXT_SRC" ] || { cp "$NEXT_SRC" "$FIX/.tickets/next"; chmod +x "$FIX/.tickets/next"; }
  git -C "$FIX" add -A
  git -C "$FIX" commit -q -m "fixture"
}

run_handoff() { (cd "$FIX" && .tickets/handoff "$@" 2>&1); }

FIVE_HEAD='| ID | Title | Next | Status | Parent |'
FIVE_SEP='|------|-------|------|--------|--------|'

# --- AC1 — a row and its item move between stages, committed, in one invocation ---------------
echo "AC1 — develop -> verify moves both files and commits inside the lock"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0001 | A held row | develop | in-progress | 0000 |' 0001 develop in-progress tok0
out="$(run_handoff 0001 tok0 verify)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "the row reads verify | ready" '| 0001 | A held row | verify | ready | 0000 |'
assert_item_line "the item's next: is the new stage" 'next: verify'
assert_item_line "the item's status: is ready" 'status: ready'
assert_item_line "claimed_by: is cleared" 'claimed_by:'
assert_item_line "claimed_at: is cleared" 'claimed_at:'
assert_item_line "touches: is cleared" 'touches:'
assert_no_item_line "the touches: list entries are gone" '  - src/two.ts'
assert_item_line "expects: is left alone" '  - src/one.ts'
assert_contains "the hand-off is committed" "$(git -C "$FIX" log -1 --format=%s)" 'Hand off 0001 to verify [tok0]'
assert_contains "nothing is left uncommitted" "clean$(git -C "$FIX" status --porcelain)" 'clean'
assert_not_contains "the lock is released" "$(ls -a "$FIX/.tickets")" '.lock'

# --- NFR (Git) — the commit carries the Co-Authored-By trailer ---------------------------------
# `git-conventions.md` *Co-authorship* asks for the trailer on **all** AI-assisted commits, and a
# lifecycle commit this script makes on a session's behalf is one — `develop` Step 1 says so in as
# many words: "A lifecycle commit is not exempt from it." Read through git's own trailer parser
# rather than grepping the body, so a line that merely looks like a trailer cannot satisfy it: the
# rule is that the commit CARRIES a trailer, not that the word appears somewhere in the message.
echo "NFR Git — the hand-off commit carries the Co-Authored-By trailer"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0003 | A held row | develop | in-progress | 0000 |' 0003 develop in-progress tok0
out="$(run_handoff 0003 tok0 verify)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "git parses a Co-Authored-By trailer on the hand-off commit" \
  "$(git -C "$FIX" log -1 --format='%(trailers:key=Co-Authored-By,valueonly)')" \
  'Claude <noreply@anthropic.com>'
assert_contains "the subject still names the hand-off" "$(git -C "$FIX" log -1 --format=%s)" 'Hand off 0003 to verify [tok0]'

# --- FR2 — the fourth positional is the status; waiting is a legal destination -----------------
echo "FR2 — an explicit status is honoured, so verify's waiting branch has a command"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0002 | Needs a person | verify | in-progress | 0000 |' 0002 verify in-progress tok0
out="$(run_handoff 0002 tok0 develop waiting)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "the row reads develop | waiting" '| 0002 | Needs a person | develop | waiting | 0000 |'
assert_item_line "the item's status: is waiting" 'status: waiting'

# --- FR2 — a status this script must never author ----------------------------------------------
# `blocked` is derived from `blocked_by` and never typed; `done` belongs to `./close`; nothing
# hands a ticket off INTO `in-progress`. Each would produce a row that lies about takeability.
echo "FR2 — blocked, done and in-progress are refused as destinations"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0003 | A held row | develop | in-progress | 0000 |' 0003 develop in-progress tok0
before="$(fingerprint)"
for s in blocked done in-progress; do
  out="$(run_handoff 0003 tok0 verify "$s")" && rc=0 || rc=$?
  assert_rc_nonzero "refuses status '$s'" "$rc" "$out"
  assert_contains "names the status it refused ('$s')" "$out" "$s"
done
assert_contains "says why blocked in particular is not writable" "$(run_handoff 0003 tok0 verify blocked 2>&1 || true)" 'derived'
assert_unchanged "nothing changed across the three refusals" "$before"

# --- FR3/AC3 — a stage this script does not recognise ------------------------------------------
echo "FR3 — an unrecognised destination stage is refused, not written"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0004 | A held row | develop | in-progress | 0000 |' 0004 develop in-progress tok0
before="$(fingerprint)"
out="$(run_handoff 0004 tok0 retro)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the stage it was given" "$out" 'retro'
assert_contains "lists the stages it knows" "$out" 'verify'
assert_unchanged "the backlog is untouched" "$before"

# --- AC2 — the 0087 case: the item's status is not what the edit expects ------------------------
echo "AC2 — an item whose status: is not in-progress is refused, naming the mismatch"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0005 | Half applied | develop | in-progress | 0000 |' 0005 develop ready tok0
before="$(fingerprint)"
out="$(run_handoff 0005 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the status the item actually reads" "$out" 'ready'
assert_contains "names the status it required" "$out" 'in-progress'
assert_unchanged "the backlog is untouched" "$before"

# The same mismatch from the other side — the row half-applied, the item intact. 0087 produced
# exactly this pair, so a guard that catches only one direction catches half the defect.
echo "AC2 — the mismatch is caught from the row's side too"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0006 | Half applied | develop | ready | 0000 |' 0006 develop in-progress tok0
before="$(fingerprint)"
out="$(run_handoff 0006 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the row's status" "$out" 'ready'
assert_unchanged "the backlog is untouched" "$before"

# --- AC3 — a token that does not hold the claim ------------------------------------------------
echo "AC3 — a token that is not the one holding the claim is refused"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0007 | Someone else has it | develop | in-progress | 0000 |' 0007 develop in-progress f0c3
before="$(fingerprint)"
out="$(run_handoff 0007 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the token that does hold it" "$out" 'f0c3'
assert_contains "names the token it was given" "$out" 'tok0'
assert_not_contains "does not confuse this with a status mismatch" "$out" 'in-progress, not'
assert_unchanged "the backlog is untouched" "$before"

echo "AC3 — an item nothing holds is refused rather than handed off"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0008 | Unclaimed | develop | in-progress | 0000 |' 0008 develop in-progress ''
before="$(fingerprint)"
out="$(run_handoff 0008 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "says nothing holds it" "$out" 'claimed_by'
assert_unchanged "the backlog is untouched" "$before"

# An annotated token — `develop` Step 1 invites an inline note, and the naive reader returns
# `tok0" # mine`, refusing the holder's own hand-off. `close` carries the same decommenter.
echo "AC3 — a YAML comment on claimed_by: does not refuse the holder"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0009 | Annotated | develop | in-progress | 0000 |' 0009 develop in-progress tok0
sed 's/^claimed_by: "tok0"$/claimed_by: "tok0" # mine/' "$FIX/.tickets/items/0009-fixture.md" > "$FIX/x" && mv "$FIX/x" "$FIX/.tickets/items/0009-fixture.md"
git -C "$FIX" commit -q -m annotate -- .tickets/items/0009-fixture.md
out="$(run_handoff 0009 tok0 verify)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "the row moved" '| 0009 | Annotated | verify | ready | 0000 |'

# --- AC3 — the row's stage and the item's stage disagree ---------------------------------------
echo "AC3 — a row not at the stage the item says is refused, with its own message"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0010 | Stage drift | verify | in-progress | 0000 |' 0010 develop in-progress tok0
before="$(fingerprint)"
out="$(run_handoff 0010 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the row's stage" "$out" 'verify'
assert_contains "names the item's stage" "$out" 'develop'
assert_unchanged "the backlog is untouched" "$before"

# --- AC3 — a table shape it cannot read --------------------------------------------------------
echo "AC3 — a table with no Next column is an explicit error, never a refusal"
scaffold '| ID | Title | Status | Parent |' '|------|-------|--------|--------|' '| 0011 | No next column | in-progress | 0000 |' 0011 develop in-progress tok0
before="$(fingerprint)"
out="$(run_handoff 0011 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "says which column is missing" "$out" 'Next'
assert_contains "quotes the header it found" "$out" 'ID | Title | Status | Parent'
assert_unchanged "the backlog is untouched" "$before"

echo "AC3 — a row that is not in the table at all"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0012 | Present | develop | in-progress | 0000 |' 0012 develop in-progress tok0
before="$(fingerprint)"
out="$(run_handoff 0099 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the id it could not find" "$out" '0099'
assert_unchanged "the backlog is untouched" "$before"

# --- FR2 — all five fields land, or nothing does -----------------------------------------------
# The 0087 defect exactly: an edit that does not apply, and a commit that proceeds regardless. An
# item with no `next:` key has nothing for the edit to replace, so the script must read the result
# back and fail rather than commit a half-applied hand-off.
echo "FR2 — an item missing one of the five keys fails and commits nothing"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0013 | No next key | develop | in-progress | 0000 |' 0013 develop in-progress tok0
grep -v '^next: develop$' "$FIX/.tickets/items/0013-fixture.md" > "$FIX/x" && mv "$FIX/x" "$FIX/.tickets/items/0013-fixture.md"
git -C "$FIX" commit -q -m "drop next:" -- .tickets/items/0013-fixture.md
before="$(fingerprint)"
out="$(run_handoff 0013 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the field that did not apply" "$out" 'next'
assert_unchanged "neither file was written" "$before"
assert_contains "no commit was made" "$(git -C "$FIX" log -1 --format=%s)" 'drop next:'

# --- FR2 — touches: entries at column 0 ---------------------------------------------------------
# YAML allows a block sequence at the SAME indentation as its key, so this is a legal `touches:`.
# A skiplist requiring leading whitespace leaves the entries behind: the ticket reads handed off
# and still reserves two files, which `CONCURRENCY.md` says the other window must read as held.
echo "FR2 — touches: entries written at column 0 are cleared too"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0018 | Flat list | develop | in-progress | 0000 |' 0018 develop in-progress tok0
sed 's/^  - src\/two.ts$/- src\/two.ts/' "$FIX/.tickets/items/0018-fixture.md" > "$FIX/x" && mv "$FIX/x" "$FIX/.tickets/items/0018-fixture.md"
git -C "$FIX" commit -q -m flatten -- .tickets/items/0018-fixture.md
out="$(run_handoff 0018 tok0 verify)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_no_item_line "the column-0 entry is gone" '- src/two.ts'

# --- FR2 — the read-back is what catches an edit that does not apply ----------------------------
# The only mutation that reaches it. Every refusal above has already established that the five keys
# are present and that the row and the item agree, so a well-formed input cannot get here — which
# is what makes this case, rather than a fixture, the proof the guard is wired to something. Break
# the editor's `status` line in a COPY of the script and assert the read-back's own message: the
# 0087 defect was an edit written against the wrong value, and nothing but reading the result back
# can see it (`testing-conventions.md`, prove a new guard fails).
echo "FR2 — an editor that silently skips a field is caught by the read-back, not committed"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0019 | Read back | develop | in-progress | 0000 |' 0019 develop in-progress tok0
sed 's|if ($0 ~ /\^status:/)     { print "status: " st;  next }|if (0) { next }|' \
  "$FIX/.tickets/handoff" > "$FIX/broken" && mv "$FIX/broken" "$FIX/.tickets/handoff"
chmod +x "$FIX/.tickets/handoff"
if grep -q 'if (0) { next }' "$FIX/.tickets/handoff"; then
  ok "the mutation landed in the copy the harness runs"
else
  bad "the mutation did not apply — the case below proves nothing"
fi
git -C "$FIX" commit -q -m "break the editor" -- .tickets/handoff
before="$(fingerprint)"
out="$(run_handoff 0019 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "the read-back names the field that did not apply" "$out" 'did not apply to: status'
assert_unchanged "neither file was written" "$before"
assert_contains "no hand-off was committed" "$(git -C "$FIX" log -1 --format=%s)" 'break the editor'

# --- FR2 — a body line is not a frontmatter key -------------------------------------------------
# `grep -q "^touches:"` is satisfied by a *Notes & decisions* line that happens to start that way,
# and the key the edit needs is still absent. Both readings refuse; only one of them says which
# field is missing, and the other blames the script.
echo "FR2 — a key that exists only in the body is reported as missing from the frontmatter"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0021 | Body key | develop | in-progress | 0000 |' 0021 develop in-progress tok0
ITEM21="$FIX/.tickets/items/0021-fixture.md"
grep -v '^touches:$' "$ITEM21" | grep -v '^  - src/two.ts$' | sed 's|^  - src/one.ts$||' > "$FIX/x"
printf '\ntouches: mentioned in prose, not a key\n' >> "$FIX/x"
mv "$FIX/x" "$ITEM21"
git -C "$FIX" commit -q -m "body key" -- .tickets/items/0021-fixture.md
before="$(fingerprint)"
out="$(run_handoff 0021 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the field missing from the frontmatter" "$out" "frontmatter has no: touches"
assert_unchanged "the backlog is untouched" "$before"

# --- FR2 — the read-back sees a surviving touches: list ------------------------------------------
# The second mutation that reaches the read-back. An emptied `touches:` key over a list that
# survived still reserves files, and `fm_value` cannot tell the two apart — the value it reads is
# the empty string either way. Break the editor's skiplist in the copy the harness runs.
echo "FR2 — an editor that empties touches: but leaves its entries is caught"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0022 | Stale scope | develop | in-progress | 0000 |' 0022 develop in-progress tok0
sed 's|if (skiplist && $0 ~ /\^\[ .t\]\*- /) { next }|if (0) { next }|' \
  "$FIX/.tickets/handoff" > "$FIX/broken" && mv "$FIX/broken" "$FIX/.tickets/handoff"
chmod +x "$FIX/.tickets/handoff"
if grep -q 'if (0) { next }' "$FIX/.tickets/handoff"; then
  ok "the mutation landed in the copy the harness runs"
else
  bad "the mutation did not apply — the case below proves nothing"
fi
git -C "$FIX" commit -q -m "break the skiplist" -- .tickets/handoff
before="$(fingerprint)"
out="$(run_handoff 0022 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "the read-back names the surviving list" "$out" 'touches.entries'
assert_unchanged "neither file was written" "$before"

# --- FR1 — the lock is held THROUGH the commit, not merely around the edit -----------------------
# `CONCURRENCY.md`, *Lock every write to `QUEUE.md`*: hold it for the read, the write AND the
# commit. Releasing after the edit and before the commit passes every other assertion here — the
# files are right and the commit lands — so nothing but observing the lock at commit time can tell
# the two apart. A pre-commit hook is that observation.
echo "FR1 — the lock is still held at the moment the commit runs"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0020 | Locked through | develop | in-progress | 0000 |' 0020 develop in-progress tok0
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
out="$(run_handoff 0020 tok0 verify)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "the lock was held when the commit ran" "$(cat "$FIX/.lock-witness" 2>/dev/null || echo MISSING)" 'held'
assert_not_contains "the lock does not survive the run" "$(ls -a "$FIX/.tickets")" '.lock'

# --- FR1 — column order is not a contract ------------------------------------------------------
echo "FR1 — a reordered table hands off by column name, not by index"
scaffold '| Status | ID | Next | Title | Parent |' '|--------|------|------|-------|--------|' '| in-progress | 0014 | develop | Reordered | 0000 |' 0014 develop in-progress tok0
out="$(run_handoff 0014 tok0 verify)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "the Next and Status cells are the ones that changed" '| ready | 0014 | verify | Reordered | 0000 |'

# --- FR1 — the lock ----------------------------------------------------------------------------
echo "FR1 — a busy lock is reported as the script's stderr, not stepped over"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0015 | Locked out | develop | in-progress | 0000 |' 0015 develop in-progress tok0
mkdir "$FIX/.tickets/.lock"
echo "close 0099 by ffff" > "$FIX/.tickets/.lock/held-by"
before="$(fingerprint)"
out="$(run_handoff 0015 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "says who holds the lock" "$out" 'ffff'
assert_unchanged "the backlog is untouched" "$before"
rm -rf "$FIX/.tickets/.lock"

# --- usage -------------------------------------------------------------------------------------
echo "FR1 — a missing argument is a usage error, not a guess"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0016 | Usage | develop | in-progress | 0000 |' 0016 develop in-progress tok0
before="$(fingerprint)"
out="$(run_handoff 0016 tok0)" && rc=0 || rc=$?
assert_rc "a missing stage exits 2" "$rc" 2 "$out"
assert_contains "prints the usage line" "$out" 'usage: handoff <id> <token> <stage>'
assert_unchanged "the backlog is untouched" "$before"

# --- AC4 — ./next --drift reads zero for the row that moved -------------------------------------
# Live only since 0115. Until `--drift` compared a row against its own item, both assertions below
# held against a `handoff` with its `mv "$queue_tmp" "$QUEUE"` mutated away — the mode read the
# Status column against `blocked_by` and nothing else, so the half-applied hand-off this suite is
# about was the one state it could not see. Under that same mutation the pair now reds.
echo "AC4 — ./next --drift exits zero for the row after a hand-off"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0017 | Drift free | develop | in-progress | 0000 |' 0017 develop in-progress tok0
if [ -f "$FIX/.tickets/next" ]; then
  out="$(run_handoff 0017 tok0 verify)" && rc=0 || rc=$?
  assert_rc "the hand-off succeeds" "$rc" 0 "$out"
  # The fixture's `expects:` names src/one.ts, which --drift now requires to exist or be marked
  # `# new` (0242 FR64); the fixture creates it, after the hand-off, so the hand-off sees no change.
  mkdir -p "$FIX/src" && : > "$FIX/src/one.ts"
  drift="$( (cd "$FIX" && .tickets/next --drift 2>&1) )" && drc=0 || drc=$?
  assert_rc "--drift exits zero" "$drc" 0 "$drift"
  assert_not_contains "no DRIFT line names the row" "$drift" '0017'
else
  bad "AC4 — no next template to check drift with"
fi

# --- AC5 — the script parses, and the installed copy matches ------------------------------------
echo "AC5 — the template parses under /bin/sh"
if sh -n "$HANDOFF_SRC" 2>/dev/null; then ok "sh -n passes on the template"; else
  bad "sh -n failed on $HANDOFF_SRC"; fi
if [ "$(head -n 1 "$HANDOFF_SRC")" = "#!/bin/sh" ]; then ok "declares #!/bin/sh"; else
  bad "does not declare #!/bin/sh"; fi
# The byte-identical install is tests/backlog-scripts-installed.test.sh's gate, which checks every
# executable template (0089); assert here only that this one is executable, so the gate sees it.
if [ -x "$HANDOFF_SRC" ]; then ok "the template is executable, so the install guard covers it"; else
  bad "the template is not executable, so the install guard does not check it"; fi

# --- AC6 — develop and verify name the script ------------------------------------------------
# The by-hand fallback this case also asserted was removed by 0242 FR11 (S14): a backlog missing the
# script is re-synced by queue Step 0, never handed off by hand.
echo "AC6 — both stages name ./handoff as the supported path"
DEV="$(cat "$ROOT/skills/develop/SKILL.md")"
VER="$(cat "$ROOT/skills/verify/SKILL.md")"
assert_contains "develop names the command" "$DEV" '.tickets/handoff'
assert_contains "verify names the command" "$VER" '.tickets/handoff'

# --- AC7 / FR4 — the release is the stage's final act -------------------------------------------
# Defect 2 is an ORDERING, so it has no runtime assertion. The rule and the incident that produced
# it are asserted where a session reads them.
echo "AC7 — CONCURRENCY.md states that the release is a stage's final act, with its reason"
CON="$(cat "$ROOT/references/CONCURRENCY.md")"
assert_contains "the rule is named" "$CON" 'The release is the final act'
assert_contains "the 29-second window is the reason given" "$CON" '29 seconds'
assert_contains "it says a lock cannot see this" "$CON" 'No lock can see this'
assert_contains "develop states the ordering" "$DEV" 'release is the final act'
assert_contains "verify states the ordering" "$VER" 'release is the final act'

echo "AC7 — the section that enumerates the scripts counts five"
assert_contains "CONCURRENCY.md heads it 'The five scripts'" "$CON" '## The five scripts'
assert_contains "and describes handoff there" "$CON" './handoff <id> <token> <stage>'

# --- 0106 FR3 — the hand-off reports declared scope against what the commits changed -----------
# `handoff` clears `touches:` exactly as `close` does, so it is the other stage that can compare
# the field before it disappears — and for a `develop` ticket it is the ONLY one that sees the build
# commits under the token that declared the scope. A note, never a gate.
echo "0106 FR3 — the hand-off names both directions of declared-vs-actual"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0060 | Scope reported | develop | in-progress | 0000 |' 0060 develop in-progress tok0
mkdir -p "$FIX/src"
printf 'declared and edited\n' > "$FIX/src/one.ts"
git -C "$FIX" add -A && git -C "$FIX" commit -q -m "baseline"
git -C "$FIX" commit -q --allow-empty -m "Claim 0060 [tok0]"
printf 'never declared\n' > "$FIX/src/three.ts"
printf 'edited\n' >> "$FIX/src/one.ts"
git -C "$FIX" add -A && git -C "$FIX" commit -q -m "Build 0060 [tok0]"
out="$(run_handoff 0060 tok0 verify)" && rc=0 || rc=$?
assert_rc "the hand-off still succeeds — this is a note, not a gate" "$rc" 0 "$out"
assert_item_line "touches: is still cleared" 'touches:'
assert_contains "names the undeclared path" "$out" 'touched but undeclared: src/three.ts'
assert_contains "names the declared path no commit changed" "$out" 'declared but untouched: src/two.ts'
assert_not_contains "does not report the path that was edited" "$out" 'untouched: src/one.ts'

echo "0106 FR3 — no claim commit for this token means no report rather than an invented one"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0061 | No claim commit | develop | in-progress | 0000 |' 0061 develop in-progress tok0
out="$(run_handoff 0061 tok0 verify)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_not_contains "no declared-vs-actual line" "$out" 'declared but untouched'
assert_not_contains "and no agreeing line either" "$out" 'commits since the claim agree'

# --- 0145 — the hand-off reads an empty touches: and "*" the way close does ------------------
# The same block, so the same four cases; asserted here too because the byte-for-byte comparison in
# tests/close.test.sh proves only that the two copies match. Fixture ids are 94xx.
set_touches() {
  f="$FIX/.tickets/items/$1-fixture.md"
  awk -v repl="$2" '/^touches:/ { print repl; skip = 1; next } skip && /^  - / { next } { skip = 0; print }' "$f" > "$f.tmp"
  mv "$f.tmp" "$f"
  git -C "$FIX" add -A && git -C "$FIX" commit -q -m "fixture touches"
}

echo "0145 AC1 — an empty touches: names every path the pass changed as undeclared"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 9461 | Empty scope | develop | in-progress | 0000 |' 9461 develop in-progress tok0
set_touches 9461 'touches:'
git -C "$FIX" commit -q --allow-empty -m "Claim 9461 [tok0]"
mkdir -p "$FIX/src"
printf 'never declared\n' > "$FIX/src/undeclared.ts"
git -C "$FIX" add -A && git -C "$FIX" commit -q -m "Fix 9461 [tok0]"
out="$(run_handoff 9461 tok0 verify)" && rc=0 || rc=$?
assert_rc "the hand-off still succeeds" "$rc" 0 "$out"
assert_contains "names the path as undeclared" "$out" 'scope: touched but undeclared: src/undeclared.ts'

echo "0145 AC2 — an empty touches: over bookkeeping-only commits says so"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 9462 | Bookkeeping only | develop | in-progress | 0000 |' 9462 develop in-progress tok0
set_touches 9462 'touches:'
git -C "$FIX" commit -q --allow-empty -m "Claim 9462 [tok0]"
printf -- '- a note\n' >> "$FIX/.tickets/items/9462-fixture.md"
printf '\n' >> "$FIX/.tickets/QUEUE.md"
git -C "$FIX" add -A && git -C "$FIX" commit -q -m "Note 9462 [tok0]"
out="$(run_handoff 9462 tok0 verify)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "says only bookkeeping changed" "$out" 'scope: nothing declared, and the commits since the claim changed only backlog bookkeeping'
assert_not_contains "and names nothing as undeclared" "$out" 'touched but undeclared'

echo "0145 AC3 — touches: \"*\", inline or as a list entry, covers every path"
for shape in inline list; do
  scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 9463 | Exclusive | develop | in-progress | 0000 |' 9463 develop in-progress tok0
  case "$shape" in
    inline) set_touches 9463 'touches: "*"' ;;
    list)   set_touches 9463 'touches:\n  - "*"' ;;
  esac
  git -C "$FIX" commit -q --allow-empty -m "Claim 9463 [tok0]"
  mkdir -p "$FIX/src"
  printf 'a\n' > "$FIX/src/a.ts"
  git -C "$FIX" add -A && git -C "$FIX" commit -q -m "Rename everything (9463)"
  out="$(run_handoff 9463 tok0 verify)" && rc=0 || rc=$?
  assert_rc "$shape: exits 0" "$rc" 0 "$out"
  assert_contains "$shape: says the exclusive claim covers every path" "$out" 'scope: exclusive claim — touches: "*" covers every path'
  assert_not_contains "$shape: names nothing undeclared" "$out" 'undeclared'
  assert_not_contains "$shape: names nothing untouched" "$out" 'untouched'
  assert_item_line "$shape: touches: is cleared" 'touches:'
done

echo "0145 AC8 — only commits naming the ticket or its token are counted"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 9465 | Shared branch | develop | in-progress | 0000 |' 9465 develop in-progress tok0
set_touches 9465 'touches:'
git -C "$FIX" commit -q --allow-empty -m "Claim 9465 [tok0]"
mkdir -p "$FIX/src"
printf 'mine\n' > "$FIX/src/mine.ts"
git -C "$FIX" add -A && git -C "$FIX" commit -q -m "Fix it (9465)"
printf 'another session\n' > "$FIX/.tickets/items/9876-other.md"
git -C "$FIX" add -A && git -C "$FIX" commit -q -m "Claim 9876 [abcd]"
out="$(run_handoff 9465 tok0 verify)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "names this ticket's path as undeclared" "$out" 'touched but undeclared: src/mine.ts'
assert_not_contains "does not name another session's item" "$out" '9876-other.md'
assert_contains "counts the commit it left out" "$out" '1 commits since the claim name neither'

# --- 0272 — a gate's second claim commit is not the first ticket's undeclared scope ------------
# A develop gate claims row B under row A's token before A hands off, so `Claim 9722 [tok0]` carries
# this pass's token and is counted — and B's item file is not A's bookkeeping. A backlog script's
# commit changes the backlog on every ticket and is declared by none, so its backlog paths are
# excluded; a source path in a hand-written commit in the same window is still named.
gate_fixture() {
  scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 9721 | Gate row A | develop | in-progress | 0000 |' 9721 develop in-progress tok0
  set_touches 9721 'touches:\n  - src/a.js'
  mkdir -p "$FIX/src"
  printf 'a\n' > "$FIX/src/a.js"
  git -C "$FIX" add -A && git -C "$FIX" commit -q -m "baseline"
  git -C "$FIX" commit -q --allow-empty -m "Claim 9721 [tok0]"
  printf -- '---\nid: "9722"\n---\n' > "$FIX/.tickets/items/9722-gate-row-b.md"
  printf '| 9722 | Gate row B | develop | in-progress | 0000 |\n' >> "$FIX/.tickets/QUEUE.md"
  git -C "$FIX" add -A && git -C "$FIX" commit -q -m "Claim 9722 [tok0]"
  printf 'edited\n' >> "$FIX/src/a.js"
}

echo "0272 AC1 — the gate's other claim commit is not named as undeclared"
gate_fixture
git -C "$FIX" add -A && git -C "$FIX" commit -q -m "Build 9721 [tok0]"
out="$(run_handoff 9721 tok0 verify)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "touches: and the commits agree" "$out" 'scope: touches: and the commits since the claim agree'
assert_not_contains "B's item file is not named" "$out" '9722-gate-row-b.md'

echo "0272 AC2 — an undeclared source path in the same window is still named"
gate_fixture
printf 'z\n' > "$FIX/src/z.js"
git -C "$FIX" add -A && git -C "$FIX" commit -q -m "Build 9721 [tok0]"
out="$(run_handoff 9721 tok0 verify)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_contains "names src/z.js as undeclared" "$out" 'scope: touched but undeclared: src/z.js'
assert_not_contains "and still not B's item file" "$out" '9722-gate-row-b.md'

# --- 0090 AC4 — handoff refuses a foreign uncommitted row rather than carrying it ---------------
# `handoff` detected that its commit would carry another session's uncommitted rows, printed a
# WARNING, and committed anyway. A pathspec limits a commit to paths and never to authorship
# (`CONCURRENCY.md`, *A pathspec is necessary but not sufficient*), so the warning was the only
# thing between a foreign row and someone else's message — and a script holding the lock can refuse
# where a person under load cannot (0082 FR3, now the same in all three scripts).
#
# Asserted on the message and on the backlog being byte-identical, never on the exit status alone:
# `exits non-zero` is satisfied by the silent refusal the rule exists to forbid
# (`testing-conventions.md`).
echo "0090 AC4 — a foreign uncommitted QUEUE.md row is refused, not warned about"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0090 | Built it | develop | in-progress | 0000 |' 0090 develop in-progress ab12
printf '| 0091 | Another session mid-edit | develop | in-progress | 0000 |\n' >> "$FIX/.tickets/QUEUE.md"
before_head="$(git -C "$FIX" rev-parse HEAD)"
before_queue="$(cat "$FIX/.tickets/QUEUE.md")"
out="$(run_handoff 0090 ab12 verify)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "says it is refusing, not warning"  "$out" 'refusing to hand off'
assert_contains "names the cause"                   "$out" 'uncommitted'
assert_contains "names the row it would have carried" "$out" '0091 | Another session mid-edit'
assert_contains "says nothing was changed"          "$out" 'nothing was changed'
assert_not_contains "does not warn and carry on"    "$out" 'WARNING'
assert_eq "QUEUE.md is byte-identical"     "$(cat "$FIX/.tickets/QUEUE.md")" "$before_queue"
assert_eq "nothing was committed"          "$(git -C "$FIX" rev-parse HEAD)" "$before_head"
assert_item_line "the item still holds its claim" 'claimed_by: "ab12"'
assert_item_line "and is still at develop"        'next: develop'
if [ -d "$FIX/.tickets/.lock" ]; then bad "the lock does not exist afterwards"; else ok "the lock does not exist afterwards"; fi

# --- 0144 AC2 — handoff's anchor narrows with close's ------------------------------------------
# The same bare token grep, in the copy of the block `close` carries verbatim. Asserted here as well
# as in tests/close.test.sh because fixing one and not the other is the shape the shared-block
# comment warns about, and the byte-for-byte comparison in tests/close.test.sh proves only that the
# two blocks MATCH — two identically wrong blocks satisfy it.
echo "0144 AC2 — a token reused across tickets does not widen the hand-off's range"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0700 | Token reused | develop | in-progress | 0000 |' 0700 develop in-progress ab12
mkdir -p "$FIX/src"
printf 'declared\n' > "$FIX/src/one.ts"
git -C "$FIX" add -A && git -C "$FIX" commit -q -m "baseline"
# An ancient claim for a DIFFERENT ticket, carrying the same four characters.
git -C "$FIX" commit -q --allow-empty -m "Claim 0001 [ab12]"
mkdir -p "$FIX/ancient"
printf 'a\n' > "$FIX/ancient/unrelated-a.ts"
git -C "$FIX" add -A && git -C "$FIX" commit -q -m "Build 0001 [ab12]"
# This ticket's own claim, and the one edit it actually made.
git -C "$FIX" commit -q --allow-empty -m "Claim 0700 [ab12]"
printf 'edited\n' >> "$FIX/src/one.ts"
git -C "$FIX" add -A && git -C "$FIX" commit -q -m "Build 0700 [ab12]"
out="$(run_handoff 0700 ab12 verify)" && rc=0 || rc=$?
assert_rc "the hand-off still succeeds — this is a note, not a gate" "$rc" 0 "$out"
assert_not_contains "the older ticket's file is not charged to this one" "$out" 'ancient/unrelated-a.ts'
assert_contains "and the declared path no commit changed is still named" "$out" 'declared but untouched: src/two.ts'

# --- 0083 AC2 — a linked worktree is refused before the lock -----------------------------------
# A real `git worktree add` of a row the primary holds. Without the refusal this hand-off succeeds
# in the worktree, commits onto its detached HEAD, and the primary still reads the row as held.
echo "0083 AC2 — a hand-off from a linked worktree is refused and changes nothing"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0036 | Worktree row | develop | in-progress | 0000 |' 0036 develop in-progress tok0
WT="$FIX.wt"
git -C "$FIX" worktree add -q --detach "$WT"
before_head="$(git -C "$WT" rev-parse HEAD)"
before_sums="$(find "$WT/.tickets" -type f | LC_ALL=C sort | xargs cksum)"
out="$( (cd "$WT" && .tickets/handoff 0036 tok0 verify) 2>&1 )" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names a linked worktree" "$out" 'linked worktree'
assert_contains "cites CONCURRENCY.md" "$out" 'CONCURRENCY.md'
assert_contains "names the primary checkout to run from" "$out" "$(git -C "$FIX" rev-parse --show-toplevel)"
assert_eq "no commit lands on the worktree's HEAD" "$(git -C "$WT" rev-parse HEAD)" "$before_head"
assert_eq "the worktree's backlog is byte-identical" \
  "$(find "$WT/.tickets" -type f | LC_ALL=C sort | xargs cksum)" "$before_sums"

# --- 0231 S1 — a sliced ticket ends a leg with --slice ---------------------------------------
# A ticket carrying `## Progress` is worked in legs, each one or more consecutive slices; the leg
# runs from the slice after the last ticked one up to the slice `--slice` names. Every assertion is
# on the resulting file, never on whether an edit ran, for the reason this suite's header gives.
#
# sliced <id> <stage> <token> <slice:> <progress lines…> — the scaffold's item, plus a `slice:`
# key and a `## Progress` section, with the two `touches:` paths real tracked files and one
# tracked file the item does not declare.
sliced() {
  sl_id="$1"; sl_stage="$2"; sl_tok="$3"; sl_slice="$4"; shift 4
  scaffold "$FIVE_HEAD" "$FIVE_SEP" "| $sl_id | Sliced row | $sl_stage | in-progress | 0000 |" "$sl_id" "$sl_stage" in-progress "$sl_tok"
  f="$FIX/.tickets/items/$sl_id-fixture.md"
  awk -v sl="$sl_slice" 'NR > 1 && /^---$/ && !done { print "slice: " sl; done = 1 } { print }' "$f" > "$f.tmp"
  mv "$f.tmp" "$f"
  { printf '\n## Progress\n\n'; for l in "$@"; do printf '%s\n' "$l"; done
    printf '\n## Acceptance criteria\n\n- [ ] AC1 — first\n- [ ] AC2 — second\n'; } >> "$f"
  mkdir -p "$FIX/src"
  printf 'one\n' > "$FIX/src/one.ts"; printf 'two\n' > "$FIX/src/two.ts"; printf 'other\n' > "$FIX/src/other.ts"
  git -C "$FIX" add -A && git -C "$FIX" commit -q -m "sliced fixture"
}

# The state a QA session leaves by claiming the row: what ./claim writes, done by hand in a fixture.
claim_fixture() {
  f="$FIX/.tickets/items/$ID_UNDER_TEST-fixture.md"
  awk -v t="$1" '
    NR > 1 && /^---$/ && !done { done = 1 }
    !done && /^status:/     { print "status: in-progress"; next }
    !done && /^claimed_by:/ { print "claimed_by: \"" t "\""; next }
    { print }' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  q="$FIX/.tickets/QUEUE.md"
  sed "s/^\(| $ID_UNDER_TEST |.*| [a-z]* | \)ready\( |.*\)$/\1in-progress\2/" "$q" > "$q.tmp" && mv "$q.tmp" "$q"
  git -C "$FIX" commit -q -am "Claim $ID_UNDER_TEST [$1]"
}

S_NONE='- [ ] S1 — the scaffolding — discharges none'
S_AC1='- [ ] S2 — the first behaviour — discharges AC1'
S_AC2='- [ ] S3 — the second behaviour — discharges AC2'

echo "0231 AC1 — develop -> develop --slice ticks the leg, sets slice: and releases the claim"
sliced 0901 develop tok0 '' "$S_NONE" "$S_AC1" "$S_AC2"
out="$(run_handoff 0901 tok0 develop --slice S1)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_item_line "S1 is ticked" '- [x] S1 — the scaffolding — discharges none'
assert_item_line "S2 is not ticked" "$S_AC1"
assert_item_line "slice: names S1" 'slice: S1'
assert_item_line "claimed_by: is cleared" 'claimed_by:'
assert_item_line "next: is develop" 'next: develop'
assert_item_line "status: is ready" 'status: ready'
assert_row "the row reads develop | ready" '| 0901 | Sliced row | develop | ready | 0000 |'
assert_contains "the leg lands in the hand-off commit" "$(git -C "$FIX" log -1 --format=%s)" 'Hand off 0901 to develop [tok0]'
assert_contains "nothing is left uncommitted" "clean$(git -C "$FIX" status --porcelain)" 'clean'

echo "0231 AC2 — a dirty touches: path refuses --slice and changes nothing; a foreign dirty path does not"
sliced 0902 develop tok0 '' "$S_NONE" "$S_AC1" "$S_AC2"
printf 'half-written\n' >> "$FIX/src/one.ts"
before="$(fingerprint)"; before_head="$(git -C "$FIX" rev-parse HEAD)"
out="$(run_handoff 0902 tok0 develop --slice S1)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the dirty touches: path" "$out" 'src/one.ts'
assert_unchanged "the item and the row are byte-identical" "$before"
assert_eq "git log is unchanged" "$(git -C "$FIX" rev-parse HEAD)" "$before_head"
assert_not_contains "the lock is released" "$(ls -a "$FIX/.tickets")" '.lock'
git -C "$FIX" checkout -q -- src/one.ts
printf 'another session\n' >> "$FIX/src/other.ts"
out="$(run_handoff 0902 tok0 develop --slice S1)" && rc=0 || rc=$?
assert_rc "a dirty path outside touches: does not refuse" "$rc" 0 "$out"
assert_item_line "and the leg is ticked" '- [x] S1 — the scaffolding — discharges none'

echo "0231 AC3 — a leg discharging an AC goes to verify, and only a verify pass ticks it"
sliced 0903 develop tok0 '' "$S_NONE" "$S_AC1" "$S_AC2"
before="$(fingerprint)"
out="$(run_handoff 0903 tok0 develop --slice S2)" && rc=0 || rc=$?
assert_rc_nonzero "develop -> develop over an AC-discharging slice exits non-zero" "$rc" "$out"
assert_contains "names verify" "$out" 'verify'
assert_contains "names the slice that discharges an AC" "$out" 'S2'
assert_unchanged "and changes nothing" "$before"
out="$(run_handoff 0903 tok0 verify --slice S2)" && rc=0 || rc=$?
assert_rc "develop -> verify --slice S2 exits 0" "$rc" 0 "$out"
assert_item_line "slice: names S2" 'slice: S2'
assert_item_line "S1 is not ticked" "$S_NONE"
assert_item_line "S2 is not ticked" "$S_AC1"
assert_item_line "next: is verify" 'next: verify'
claim_fixture tok1
out="$(run_handoff 0903 tok1 develop --slice S2)" && rc=0 || rc=$?
assert_rc "verify -> develop --slice S2 (the leg passed) exits 0" "$rc" 0 "$out"
assert_item_line "S1 is ticked" '- [x] S1 — the scaffolding — discharges none'
assert_item_line "S2 is ticked" '- [x] S2 — the first behaviour — discharges AC1'
assert_item_line "S3 is not ticked" "$S_AC2"
assert_item_line "slice: still names S2" 'slice: S2'
# The fail bounce: the same verify state, handed back with no --slice.
sliced 0904 verify tok1 S2 "$S_NONE" "$S_AC1" "$S_AC2"
out="$(run_handoff 0904 tok1 develop)" && rc=0 || rc=$?
assert_rc "verify -> develop with no --slice (the fail bounce) exits 0" "$rc" 0 "$out"
assert_item_line "S1 is not ticked" "$S_NONE"
assert_item_line "S2 is not ticked" "$S_AC1"
assert_item_line "slice: still names S2" 'slice: S2'
# A verify pass names the leg verify was handed, never another.
sliced 0905 verify tok1 S2 "$S_NONE" "$S_AC1" "$S_AC2"
before="$(fingerprint)"
out="$(run_handoff 0905 tok1 develop --slice S3)" && rc=0 || rc=$?
assert_rc_nonzero "verify -> develop --slice naming a slice other than slice: exits non-zero" "$rc" "$out"
assert_contains "names the slice verify was handed" "$out" 'slice: S2'
assert_unchanged "and changes nothing" "$before"

echo "0231 AC4 — a leg holding an unspecified slice refuses naming design"
sliced 0906 develop tok0 '' "$S_NONE" '- [ ] S2 — not yet sharp enough — unspecified' "$S_AC2"
before="$(fingerprint)"
for dest in develop verify; do
  out="$(run_handoff 0906 tok0 "$dest" --slice S2)" && rc=0 || rc=$?
  assert_rc_nonzero "develop -> $dest --slice S2 exits non-zero" "$rc" "$out"
  assert_contains "names design ($dest)" "$out" 'design'
  assert_contains "names the unspecified slice ($dest)" "$out" 'S2'
  assert_unchanged "and changes nothing ($dest)" "$before"
done

echo "0231 FR4 — an unknown slice, and a slice already ticked, are refused"
sliced 0907 develop tok0 S1 '- [x] S1 — the scaffolding — discharges none' "$S_AC1" "$S_AC2"
before="$(fingerprint)"
out="$(run_handoff 0907 tok0 verify --slice S9)" && rc=0 || rc=$?
assert_rc_nonzero "an unknown slice exits non-zero" "$rc" "$out"
assert_contains "names the unknown slice" "$out" 'S9'
assert_unchanged "and changes nothing" "$before"
out="$(run_handoff 0907 tok0 develop --slice S1)" && rc=0 || rc=$?
assert_rc_nonzero "a slice already ticked exits non-zero" "$rc" "$out"
assert_contains "says it is ticked" "$out" 'ticked'
assert_unchanged "and changes nothing" "$before"
out="$(run_handoff 0907 tok0 verify --slice)" && rc=0 || rc=$?
assert_rc_nonzero "--slice with no value exits non-zero" "$rc" "$out"
assert_unchanged "and changes nothing" "$before"

echo "0231 FR1 — a ticket with no ## Progress refuses --slice and hands off as before without it"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0908 | Unsliced | develop | in-progress | 0000 |' 0908 develop in-progress tok0
before="$(fingerprint)"
out="$(run_handoff 0908 tok0 verify --slice S1)" && rc=0 || rc=$?
assert_rc_nonzero "--slice on an unsliced ticket exits non-zero" "$rc" "$out"
assert_contains "names the missing section" "$out" '## Progress'
assert_unchanged "and changes nothing" "$before"

# --- 0281 — a sliced ticket cannot leave develop for verify without saying where the leg ended --
# Without it `slice:` stays as it was, and `close` refuses the closing verify one stage too late.
S_ONE='- [ ] S1 — the only slice — discharges AC1, AC2'

echo "0281 AC1 — develop -> verify with no --slice on a sliced ticket refuses, naming the command"
sliced 0914 develop tok0 '' "$S_ONE"
before="$(fingerprint)"; before_head="$(git -C "$FIX" rev-parse HEAD)"
# Not run_handoff, which folds the two streams together: this asserts stderr alone.
out="$( (cd "$FIX" && .tickets/handoff 0914 tok0 verify) 2>&1 >/dev/null )" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "stderr names --slice S1, in the exact command" "$out" './handoff 0914 tok0 verify --slice S1'
assert_unchanged "the item and QUEUE.md are byte-identical" "$before"
assert_eq "git log is unchanged" "$(git -C "$FIX" rev-parse HEAD)" "$before_head"
assert_not_contains "the lock is released" "$(ls -a "$FIX/.tickets")" '.lock'
out="$(run_handoff 0914 tok0 verify --slice S1)" && rc=0 || rc=$?
assert_rc "the command it names is accepted" "$rc" 0 "$out"

echo "0281 FR1 — the refusal lists every slice the leg could end at, and only those"
sliced 0915 develop tok0 S1 '- [x] S1 — the scaffolding — discharges none' "$S_AC1" "$S_AC2"
before="$(fingerprint)"
out="$(run_handoff 0915 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "a part-built ticket exits non-zero" "$rc" "$out"
assert_contains "lists the unticked slices, not the ticked one" "$out" 'could end at: S2 S3'
assert_contains "names the last unticked slice in the command" "$out" './handoff 0915 tok0 verify --slice S3'
assert_unchanged "and changes nothing" "$before"
# A leg cannot run through an unspecified slice, so naming one past it would name a refused command.
sliced 0916 develop tok0 '' "$S_ONE" '- [ ] S2 — not yet sharp enough — unspecified' "$S_AC2"
out="$(run_handoff 0916 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "a ticket with an unspecified slice exits non-zero" "$rc" "$out"
assert_contains "stops the command short of the unspecified slice" "$out" './handoff 0916 tok0 verify --slice S1'
sliced 0917 develop tok0 '' '- [ ] S1 — not yet sharp enough — unspecified' "$S_AC1"
before="$(fingerprint)"
out="$(run_handoff 0917 tok0 verify)" && rc=0 || rc=$?
assert_rc_nonzero "a ticket whose next slice is unspecified exits non-zero" "$rc" "$out"
assert_contains "and names design instead" "$out" './handoff 0917 tok0 design'
assert_unchanged "and changes nothing" "$before"

echo "0281 AC2 — an unsliced ticket, and the fail bounce, hand off with no --slice as before"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0918 | Unsliced | develop | in-progress | 0000 |' 0918 develop in-progress tok0
out="$(run_handoff 0918 tok0 verify)" && rc=0 || rc=$?
assert_rc "develop -> verify without ## Progress exits 0" "$rc" 0 "$out"
assert_item_line "the item is at verify" 'next: verify'
sliced 0919 verify tok1 S1 "$S_ONE"
out="$(run_handoff 0919 tok1 develop)" && rc=0 || rc=$?
assert_rc "verify -> develop on the sliced ticket exits 0" "$rc" 0 "$out"
assert_item_line "the item is at develop" 'next: develop'
sliced 0920 develop tok0 S1 '- [x] S1 — the only slice — discharges AC1, AC2'
out="$(run_handoff 0920 tok0 verify)" && rc=0 || rc=$?
assert_rc "develop -> verify with every slice ticked exits 0" "$rc" 0 "$out"

# --- 0282 — a passed leg whose later slice's criteria are wrong goes to queue ------------------
# drive_after <stage> — what `--drive` dispatches once that stage finished the fixture's ticket.
drive_after() { (cd "$FIX" && .tickets/next --drive --completed "$1:$ID_UNDER_TEST" --scope "$ID_UNDER_TEST" 2>&1) || true; }

echo "0282 AC1 — verify -> queue --slice ticks the passed leg, and --drive dispatches queue"
sliced 0909 verify tok1 S2 "$S_NONE" "$S_AC1" "$S_AC2"
out="$(run_handoff 0909 tok1 queue --slice S2)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_item_line "S1 is ticked" '- [x] S1 — the scaffolding — discharges none'
assert_item_line "S2 is ticked" '- [x] S2 — the first behaviour — discharges AC1'
assert_item_line "S3 is not ticked" "$S_AC2"
assert_item_line "slice: names S2" 'slice: S2'
assert_item_line "claimed_by: is cleared" 'claimed_by:'
assert_item_line "claimed_at: is cleared" 'claimed_at:'
assert_item_line "touches: is cleared" 'touches:'
assert_no_item_line "the touches: list entries are gone" '  - src/two.ts'
assert_item_line "next: is queue" 'next: queue'
assert_item_line "status: is ready" 'status: ready'
assert_row "the row reads queue | ready" '| 0909 | Sliced row | queue | ready | 0000 |'
assert_contains "nothing is left uncommitted" "clean$(git -C "$FIX" status --porcelain)" 'clean'
out="$(drive_after verify)"
assert_contains "--drive dispatches queue" "$out" 'DISPATCH  queue 0909'
assert_not_contains "--drive does not dispatch develop" "$out" 'DISPATCH  develop'

echo "0282 AC4 — after the repair, --drive dispatches the next leg and the passed leg stays ticked"
claim_fixture tok2
out="$(run_handoff 0909 tok2 develop)" && rc=0 || rc=$?
assert_rc "queue -> develop exits 0" "$rc" 0 "$out"
assert_item_line "S1 is still ticked" '- [x] S1 — the scaffolding — discharges none'
assert_item_line "S2 is still ticked" '- [x] S2 — the first behaviour — discharges AC1'
assert_item_line "S3 is still not ticked" "$S_AC2"
assert_contains "--drive dispatches develop" "$(drive_after queue)" 'DISPATCH  develop 0909'

echo "0282 AC2 — the closing leg refuses, naming the hand-off with no --slice"
sliced 0910 verify tok1 S3 "$S_NONE" "$S_AC1" "$S_AC2"
before="$(fingerprint)"; before_head="$(git -C "$FIX" rev-parse HEAD)"
out="$(run_handoff 0910 tok1 queue --slice S3)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "says S3 is the last slice" "$out" 'S3 is the last slice'
# The command ends its line, so a `--slice` after it would not match.
assert_eq "names ./handoff 0910 tok1 queue with no --slice" \
  "$(printf '%s\n' "$out" | grep -c '\./handoff 0910 tok1 queue$')" 1
assert_unchanged "the item and the row are byte-identical" "$before"
assert_eq "git log is unchanged" "$(git -C "$FIX" rev-parse HEAD)" "$before_head"

echo "0282 AC3 — another slice, or a dirty touches: path, refuses and changes nothing"
sliced 0911 verify tok1 S2 "$S_NONE" "$S_AC1" "$S_AC2"
before="$(fingerprint)"
for other in S1 S3; do
  out="$(run_handoff 0911 tok1 queue --slice "$other")" && rc=0 || rc=$?
  assert_rc_nonzero "--slice $other exits non-zero" "$rc" "$out"
  assert_contains "names the slice verify was handed (not $other)" "$out" 'slice: S2'
  assert_unchanged "and changes nothing ($other)" "$before"
done
printf 'half-written\n' >> "$FIX/src/one.ts"
out="$(run_handoff 0911 tok1 queue --slice S2)" && rc=0 || rc=$?
assert_rc_nonzero "a dirty touches: path exits non-zero" "$rc" "$out"
assert_contains "names the dirty path" "$out" 'src/one.ts'
assert_unchanged "and changes nothing (dirty)" "$before"

echo "0282 FR1 — an unspecified slice in the leg refuses naming design"
sliced 0912 verify tok1 S2 "$S_NONE" '- [ ] S2 — not yet sharp enough — unspecified' "$S_AC2"
before="$(fingerprint)"
out="$(run_handoff 0912 tok1 queue --slice S2)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the unspecified slice" "$out" 'unspecified slice(s): S2'
assert_unchanged "and changes nothing" "$before"

echo "0282 FR1 — only verify may take --slice to queue, and the refusal names the route"
sliced 0913 develop tok0 '' "$S_NONE" "$S_AC1" "$S_AC2"
before="$(fingerprint)"
out="$(run_handoff 0913 tok0 queue --slice S1)" && rc=0 || rc=$?
assert_rc_nonzero "develop -> queue --slice exits non-zero" "$rc" "$out"
assert_contains "the refusal names verify -> queue" "$out" 'verify -> queue'
assert_unchanged "and changes nothing" "$before"

# --- 0231 FR14 — a waiting hand-off carries a whole decision brief ------------------------------
# The brief's seven subsections, and at least two `#### Option` entries under `### Options`. Checked
# on a `waiting` hand-off only, and only where the item has a `## Waiting on` section: a waiting
# hand-off with no section at all is FR2's case above, which AC16 forbids editing to pass.
BRIEF_PARTS='### Outcome|### Where it stands|### What needs you|### Options|### Recommendation|### What to do|### If no answer'

# brief_text [omit-heading] [options] — a brief with every subsection but <omit-heading>, and
# <options> (default 2) `#### Option` entries under `### Options`.
brief_text() {
  omit="${1:-}"; nopt="${2:-2}"
  printf '## Waiting on\n\n'
  for part in '### Outcome' '### Where it stands' '### What needs you' '### Options' \
              '### Recommendation' '### What to do' '### If no answer'; do
    [ "$part" = "$omit" ] && continue
    printf '%s\n' "$part"
    if [ "$part" = '### Options' ]; then
      k=0
      while [ "$k" -lt "$nopt" ]; do
        k=$((k + 1))
        printf '#### Option %s\nPros, cons, and what would have to be true.\n' "$k"
      done
    else
      printf 'Text for %s.\n' "$part"
    fi
  done
}

# brief_fixture <id> <section text> — a design row held by tok0 whose item carries the section.
brief_fixture() {
  scaffold "$FIVE_HEAD" "$FIVE_SEP" "| $1 | Needs a decision | design | in-progress | 0000 |" "$1" design in-progress tok0
  printf '\n%s\n' "$2" >> "$FIX/.tickets/items/$1-fixture.md"
  git -C "$FIX" commit -q -am "brief"
}

echo "0231 AC13 — a brief lacking ### If no answer refuses naming it and changes nothing"
brief_fixture 0911 "$(brief_text '### If no answer')"
before="$(fingerprint)"
out="$(run_handoff 0911 tok0 design waiting)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the missing subsection" "$out" '### If no answer'
assert_unchanged "and changes nothing" "$before"
assert_eq "and commits nothing" "$(git -C "$FIX" log -1 --format=%s)" 'brief'

echo "0231 AC13 — a brief with one #### Option refuses naming the options and changes nothing"
brief_fixture 0912 "$(brief_text '' 1)"
before="$(fingerprint)"
out="$(run_handoff 0912 tok0 design waiting)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "names the options it wants" "$out" '#### Option'
assert_contains "and how many it found" "$out" 'found 1'
assert_unchanged "and changes nothing" "$before"
assert_eq "and commits nothing" "$(git -C "$FIX" log -1 --format=%s)" 'brief'

echo "0231 AC13 — every subsection with two options hands off waiting"
brief_fixture 0913 "$(brief_text)"
out="$(run_handoff 0913 tok0 design waiting)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "the row reads design | waiting" '| 0913 | Needs a decision | design | waiting | 0000 |'
assert_item_line "the item's status: is waiting" 'status: waiting'
assert_contains "the hand-off is committed" "$(git -C "$FIX" log -1 --format=%s)" 'Hand off 0913 to design [tok0]'

# "Missing any subsection" is a quantifier, so every one of the seven is swept, not one named.
echo "0231 FR14 — each of the seven subsections, missing alone, is refused by name"
old_ifs="$IFS"; IFS='|'
for part in $BRIEF_PARTS; do
  IFS="$old_ifs"
  brief_fixture 0914 "$(brief_text "$part")"
  before="$(fingerprint)"
  out="$(run_handoff 0914 tok0 design waiting)" && rc=0 || rc=$?
  assert_rc_nonzero "without '$part' exits non-zero" "$rc" "$out"
  assert_contains "names '$part'" "$out" "$part"
  assert_unchanged "and changes nothing (without '$part')" "$before"
  IFS='|'
done
IFS="$old_ifs"

echo "0231 FR14 — an option outside ### Options, and a heading outside ## Waiting on, do not count"
brief_fixture 0915 "$(brief_text '### If no answer' 1)
#### Option stray, under What to do's neighbour

## Notes & decisions

### If no answer
Not the brief's."
before="$(fingerprint)"
out="$(run_handoff 0915 tok0 design waiting)" && rc=0 || rc=$?
assert_rc_nonzero "exits non-zero" "$rc" "$out"
assert_contains "the heading after the section is not the brief's" "$out" '### If no answer'
assert_contains "the option outside ### Options is not counted" "$out" 'found 1'
assert_unchanged "and changes nothing" "$before"

echo "0231 FR14 — the brief is checked on a waiting hand-off, any stage, and never on a ready one"
brief_fixture 0916 "$(brief_text '### Recommendation')"
out="$(run_handoff 0916 tok0 develop waiting)" && rc=0 || rc=$?
assert_rc_nonzero "a develop waiting hand-off is checked too" "$rc" "$out"
assert_contains "naming the missing subsection" "$out" '### Recommendation'
out="$(run_handoff 0916 tok0 develop)" && rc=0 || rc=$?
assert_rc "a ready hand-off over the same partial brief exits 0" "$rc" 0 "$out"
assert_row "and the row reads develop | ready" '| 0916 | Needs a decision | develop | ready | 0000 |'

# --- 0242 FR41 (was 0156) — a hand-off over an open blocker writes the derived cache -------------
# A develop stage that cannot go green records the blocker in blocked_by and hands back to develop.
# `blocked` is still never AUTHORED (FR2's refusal above stands): the script derives it, by the rule
# `next` derives it by, so the row it leaves is one `--drift` agrees with and `--drive` does not
# escalate on. $1 the held id, $2 the blocker's status (no item file when empty), $3 the stage.
blocked_fixture() {
  scaffold "$FIVE_HEAD" "$FIVE_SEP" "| $1 | Held with a blocker | $3 | in-progress | 0000 |" "$1" "$3" in-progress tok0
  f="$FIX/.tickets/items/$1-fixture.md"
  sed 's/^blocked_by: \[\]$/blocked_by: ["0999"]/' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  printf '| 0999 | The blocker | develop | %s | 0000 |\n' "${2:-ready}" >> "$FIX/.tickets/QUEUE.md"
  if [ -n "$2" ]; then
    cat > "$FIX/.tickets/items/0999-blocker.md" <<ITEM
---
id: "0999"
title: The blocker
next: develop
status: $2
blocked_by: []
claimed_by:
claimed_at:
touches:
---
ITEM
  fi
  git -C "$FIX" add -A && git -C "$FIX" commit -q -m "blocked fixture"
}
run_next() { (cd "$FIX" && .tickets/next "$@" 2>&1); }

echo "0242 AC52 — develop -> develop over an open blocker leaves blocked, which --drift and --drive accept"
blocked_fixture 0920 ready develop
out="$(run_handoff 0920 tok0 develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "the row reads develop | blocked" '| 0920 | Held with a blocker | develop | blocked | 0000 |'
assert_item_line "the item reads status: blocked" 'status: blocked'
assert_item_line "and the claim is released" 'claimed_by:'
assert_contains "the output says the status was derived, naming the blocker" "$out" 'blocked_by still open: 0999'
assert_contains "it lands in the hand-off commit" "$(git -C "$FIX" log -1 --format=%s)" 'Hand off 0920 to develop [tok0]'
# The fixture's `expects:` names src/one.ts, which --drift now requires to exist or be marked
# `# new` (0242 FR64); the fixture creates it, after the hand-off, so the hand-off sees no change.
mkdir -p "$FIX/src" && : > "$FIX/src/one.ts"
dout="$(run_next --drift)" && drc=0 || drc=$?
assert_rc "--drift exits 0 afterwards" "$drc" 0 "$dout"
assert_not_contains "--drift reports nothing for the row" "$dout" 'DRIFT     0920'
vout="$(run_next --drive)" || true
assert_not_contains "--drive does not escalate on drift" "$vout" 'drift'
assert_contains "--drive steps over the row as blocked" "$vout" '0920'

echo "0242 FR41 — a blocker with no item file is open, as next reads it"
blocked_fixture 0921 '' develop
out="$(run_handoff 0921 tok0 develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "the row reads develop | blocked" '| 0921 | Held with a blocker | develop | blocked | 0000 |'
# The fixture's `expects:` names src/one.ts, which --drift now requires to exist or be marked
# `# new` (0242 FR64); the fixture creates it, after the hand-off, so the hand-off sees no change.
mkdir -p "$FIX/src" && : > "$FIX/src/one.ts"
dout="$(run_next --drift)" && drc=0 || drc=$?
assert_not_contains "--drift reports nothing for the row" "$dout" 'DRIFT     0921'

echo "0242 FR41 — a done blocker is not open: the hand-off writes ready, as asked"
blocked_fixture 0922 done develop
out="$(run_handoff 0922 tok0 develop)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "the row reads develop | ready" '| 0922 | Held with a blocker | develop | ready | 0000 |'
assert_not_contains "and says nothing about a blocker" "$out" 'blocked_by still open'

echo "0242 FR41 — a waiting hand-off is authored by a person and is left as written"
blocked_fixture 0923 ready verify
out="$(run_handoff 0923 tok0 develop waiting)" && rc=0 || rc=$?
assert_rc "exits 0" "$rc" 0 "$out"
assert_row "the row reads develop | waiting" '| 0923 | Held with a blocker | develop | waiting | 0000 |'

# --- result -------------------------------------------------------------------------------------
# --- 0242 AC67 (0235) — a hand-off off the shared branch refuses up front -----------------------
# 0257: one backlog commit on main that <branch> lacks, then back on <branch>
diverge_main() { # diverge_main <repo> <backlog dir, repo-relative> <branch>
  git -C "$1" switch -q main; echo x >> "$1/$2/from-main.md"
  git -C "$1" add -- "$2/from-main.md"; git -C "$1" commit -q -m from-main -- "$2/from-main.md"
  git -C "$1" switch -q "$3"; }
branch_list() { git -C "$1" branch --list --format='%(refname:short)' | LC_ALL=C sort | tr '\n' ' '; }
echo "0242 AC67, 0257 AC5 — a hand-off on 'feature' behind main's backlog refuses, keeps the claim, adds no commit"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0280 | Off branch | develop | in-progress | 0000 |' 0280 develop in-progress tok0
git -C "$FIX" switch -q -c feature
diverge_main "$FIX" .tickets feature
before_n="$(git -C "$FIX" rev-list --count HEAD)"
out="$(run_handoff 0280 tok0 develop)" && rc=0 || rc=$?
assert_rc "exits 1" "$rc" 1 "$out"
assert_contains "FR42's first line names feature and main" "$out" \
  "refusing to hand off 0280: 'main' has 1 backlog commit(s) this checkout's HEAD lacks"
assert_contains "names git merge main" "$out" "git merge main"
assert_not_contains "never suggests a switch" "$out" "git switch"
assert_contains "the item still carries the claim" "$(cat "$FIX"/.tickets/items/0280-*.md)" 'claimed_by: "tok0"'
assert_eq "no commit is added" "$(git -C "$FIX" rev-list --count HEAD)" "$before_n"
assert_eq "no lock remains" "$([ -e "$FIX/.tickets/.lock" ] && echo held || echo free)" free
branches_before="$(branch_list "$FIX")"
git -C "$FIX" merge -q --no-edit main
out="$(run_handoff 0280 tok0 develop)" && rc=0 || rc=$?
assert_rc "0257 AC4/AC5: after git merge main it exits 0" "$rc" 0 "$out"
assert_eq "0257 AC4: HEAD is still feature" "$(git -C "$FIX" symbolic-ref --short HEAD)" feature
assert_eq "0257 AC4: the branch list is unchanged" "$(branch_list "$FIX")" "$branches_before"

# --- 0242 AC78/AC79 (0237) — queue sends an open verify row back to design: ./claim, ./handoff ---
# The real claim template, not claim_fixture: the guarantee is that the two scripts compose. AC78 is
# a regression guard, green at baseline (FR59) — neither script changed for it.
CLAIM_SRC="$ROOT/skills/queue/templates/claim"
with_claim() { cp "$CLAIM_SRC" "$FIX/.tickets/claim"; chmod +x "$FIX/.tickets/claim"
  git -C "$FIX" add -A && git -C "$FIX" commit -q -m "install claim"; }
run_claim() { (cd "$FIX" && .tickets/claim "$@" 2>&1); }

echo "0242 AC78 — ./claim then ./handoff <id> <token> design moves an unheld verify row to design"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0290 | Overturned | verify | ready | 0000 |' 0290 verify ready ''
with_claim
out="$(run_claim 0290 tok0)" && rc=0 || rc=$?
assert_rc "./claim exits 0" "$rc" 0 "$out"
out="$(run_handoff 0290 tok0 design)" && rc=0 || rc=$?
assert_rc "./handoff … design exits 0" "$rc" 0 "$out"
assert_item_line "the item reads next: design" 'next: design'
assert_item_line "the item reads status: ready" 'status: ready'
assert_item_line "claimed_by: is empty" 'claimed_by:'
assert_row "the row reads design | ready" '| 0290 | Overturned | design | ready | 0000 |'
assert_eq "the last two commits are the claim and the hand-off" \
  "$(git -C "$FIX" log -2 --format=%s | tr '\n' '|')" 'Hand off 0290 to design [tok0]|Claim 0290 [tok0]|'
assert_eq "the tree is clean" "$(git -C "$FIX" status --porcelain)" ''

echo "0242 AC79 — ./claim on a verify row another token holds refuses and changes nothing"
scaffold "$FIVE_HEAD" "$FIVE_SEP" '| 0291 | Held by verify | verify | in-progress | 0000 |' 0291 verify in-progress ab12
with_claim
before="$(fingerprint)"; before_log="$(git -C "$FIX" log --format=%H)"
out="$(run_claim 0291 tok0)" && rc=0 || rc=$?
assert_rc_nonzero "./claim exits non-zero" "$rc" "$out"
assert_unchanged "the item and the row are unchanged" "$before"
assert_eq "git log is unchanged" "$(git -C "$FIX" log --format=%H)" "$before_log"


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

echo "0243 FR18 — a slice hands off by its own id, writing its epic's row while it is the first open child"
sl_fixture develop design
sl_run claim 0011; sl_a="$(sl_tok 0011)"
sl_run claim 0012; sl_b="$(sl_tok 0012)"
sl_n="$(sl_commits)"
sl_run handoff 0012 "$sl_b" queue && sl_rc=0 || sl_rc=$?
sl_is "a later slice hands off" "$sl_rc" "0"
sl_is "to the stage given" "$(sl_fm 0012 next)|$(sl_fm 0012 status)|$(sl_fm 0012 claimed_by)" "queue|ready|"
sl_is "and leaves the epic's row, which shows its sibling" "$(sl_cell 0010 4)|$(sl_cell 0010 5)" "develop|in-progress"
sl_is "in one commit" "$(sl_commits)" "$((sl_n + 1))"
sl_run handoff 0011 "$sl_a" verify --slice S1 && sl_rc=0 || sl_rc=$?
sl_is "--slice on a slice is refused (FR25)" "$sl_rc" "1"
case "$(sl_out)" in *"a slice of 0010, a ticket of its own"*) ok "naming it a slice, a ticket of its own" ;; *) bad "naming it a slice, a ticket of its own"; sl_out | sed 's/^/         /' ;; esac
sl_run handoff 0011 "$sl_a" verify && sl_rc=0 || sl_rc=$?
sl_is "the first open slice hands off" "$sl_rc" "0"
sl_is "and the epic's row shows it at its new stage" "$(sl_cell 0010 4)|$(sl_cell 0010 5)" "verify|ready"
sl_is "the hand-off commit carries the row and the slice" "$(git -C "$FIX" show --name-only --format= HEAD | LC_ALL=C sort | tr '\n' ' ')" ".tickets/QUEUE.md .tickets/items/0011-slice.md "

echo "0281 FR2 — an epic's slice hands to verify with no --slice, even holding slice lines of its own"
# --slice is refused on an epic's slice, so requiring it there would leave no hand-off to verify.
sl_fixture develop design
printf '\n## Progress\n\n- [ ] S1 — a part — discharges AC1\n' >> "$FIX/.tickets/items/0011-slice.md"
git -C "$FIX" commit -q -am "0011 lists slices of its own"
sl_run claim 0011; sl_a="$(sl_tok 0011)"
sl_run handoff 0011 "$sl_a" verify && sl_rc=0 || sl_rc=$?
sl_is "it hands off" "$sl_rc|$(sl_fm 0011 next)" "0|verify"

echo "0243 FR19 — an epic's hand-off releases queue's claim, restoring active"
sl_fixture develop design
sl_run claim 0010; sl_e="$(sl_tok 0010)"
sl_q="$(cat "$FIX/.tickets/QUEUE.md")"
sl_run handoff 0010 "$sl_e" develop && sl_rc=0 || sl_rc=$?
sl_is "an epic handed to a build stage is refused" "$sl_rc" "1"
sl_run handoff 0010 "$sl_e" queue && sl_rc=0 || sl_rc=$?
sl_is "./handoff <epic> <token> queue succeeds" "$sl_rc" "0"
sl_is "the epic reads active, with an empty next: and no claim" "$(sl_fm 0010 status)|$(sl_fm 0010 next)|$(sl_fm 0010 claimed_by)" "active||"
sl_is "and its row is untouched" "$(cat "$FIX/.tickets/QUEUE.md")" "$sl_q"

echo
echo "$PASS passed, $FAIL failed"
TALLIED=1
[ "$FAIL" -eq 0 ] || exit 1
