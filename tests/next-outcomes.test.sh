#!/bin/sh
#
# Behavioural guard for skills/queue/templates/next: re-entries after a stage finishes, rows held by
# file or claim, `expects:` drift, an outcome's child slices, double gates and parked ideas. Split
# from tests/next.test.sh so the two can run at once; fixtures and assertions are in
# tests/next-fixture.sh.
#
# Usage:  tests/next-outcomes.test.sh
#
# Requires: git, sh, awk.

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
PASS=0
FAIL=0
WORK="$(mktemp -d)"
trap 'announce_abort rm -rf "$WORK"' EXIT
trap 'rm -rf "$WORK"' INT TERM
. "$ROOT/tests/next-fixture.sh"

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

# --- 0279 — a tools buffer no retro could drain is left out of the gate, and named ---------------
# Two local entries and two in a tools checkout with a real upstream, against a threshold of 4: the
# count crosses exactly when the tools buffer is in it. $T is the checkout.
T="$WORK/toolsco"
tools_fixture() { # tools_fixture [git] — `git` gives the checkout a repo and an upstream level with it
  scaffold
  rm -rf "$T" "$T.git"
  printf 'project: Fixture\nfindings_threshold: 4\ntools:\n  path: ../toolsco\n' > "$FIX/.tickets/config.yml"
  add_findings "$(printf -- '- 2026-09-05 — a local entry.\n- 2026-09-06 — a second local entry.')"
  mkdir -p "$T/.tickets"
  printf '# Findings\n\n---\n\n- 2026-09-01 — a tools entry.\n- 2026-09-07 — a second tools entry.\n' > "$T/.tickets/FINDINGS.md"
  echo code > "$T/code.txt"
  add_row 0101 'A ready ticket' develop ready ''
  add_ticket 0101 develop ready '[]' '' a/one.md
  seal
  [ "${1:-}" = git ] || return 0
  git -C "$T" init -q -b main
  git -C "$T" config user.email test@example.invalid
  git -C "$T" config user.name "next test"
  git -C "$T" add -A; git -C "$T" commit -q -m tools
  git clone -q --bare "$T" "$T.git"
  git -C "$T" remote add origin "$T.git"
  git -C "$T" fetch -q origin
  git -C "$T" branch -q --set-upstream-to=origin/main main
}
tools_commit() { # tools_commit <path> — one commit in the checkout, unpushed
  echo x >> "$T/$1"; git -C "$T" add -- "$1"; git -C "$T" commit -q -m "touch $1" -- "$1"
}
tools_behind() { # tools_behind <path> — one pushed commit touching <path> that the checkout then lacks
  tools_commit "$1"; git -C "$T" push -q origin main; git -C "$T" reset -q --hard HEAD~1
}
# Files, index bytes, refs and commits: what a read may not change. A tracked file is given a new
# mtime first, so a `git status` that refreshes the index would rewrite it and show here.
tools_state() {
  (cd "$T" && find . -type f ! -path './.git/*' | LC_ALL=C sort | xargs cksum; cksum .git/index
   git for-each-ref; git rev-list --all HEAD)
}

echo "0279 AC5 — a tools checkout behind its upstream that cannot fast-forward is left out, and named"
for why in ahead dirty outside; do
  tools_fixture git
  case "$why" in
    ahead)   tools_behind .tickets/more.md; tools_commit .tickets/mine.md; counts='1 behind and 1 ahead' ;;
    dirty)   tools_behind .tickets/more.md; echo edit > "$T/scratch.txt"; counts='1 behind and 0 ahead' ;;
    outside) tools_behind code.txt; counts='1 behind and 0 ahead' ;;
  esac
  touch -t 203001010000 "$T/code.txt"
  state="$(tools_state)"
  out="$(run_next --findings)" && rc=0 || rc=$?
  assert_rc       "$why: --findings exits 0"             "$rc" 0 "$out"
  assert_contains "$why: counts the local two"           "$out" 'FINDINGS  2 entries'
  assert_contains "$why: names the two left out"         "$out" '2 tools entries left out'
  assert_contains "$why: the checkout and both counts"   "$out" "toolsco is $counts of origin/main"
  assert_contains "$why: and that a person has to act"   "$out" 'a person has to bring it up to date'
  list="$(run_next --findings-list)" && rc=0 || rc=$?
  assert_eq       "$why: the listing is the local two"   "$rc $(printf '%s\n' "$list" | grep -c .) $(printf '%s\n' "$list" | grep -c 'local entry')" '0 2 2'
  out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
  assert_rc       "$why: --drive does not dispatch retro" "$rc" 3 "$out"
  assert_not_contains "$why: nor name it"                "$out" 'DISPATCH  retro'
  note="$(printf '%s\n' "$out" | grep '^NOTE .*left out' || true)"
  assert_contains "$why: --drive carries it as a NOTE"   "$note" "2 tools entries left out"
  assert_contains "$why: with the checkout and counts"   "$note" "toolsco is $counts of origin/main"
  assert_eq       "$why: the tools checkout is unchanged" "$(tools_state)" "$state"
done

echo "0279 FR4 — a rename out of code into the backlog directory is an incoming path outside it"
tools_fixture git
git -C "$T" mv code.txt .tickets/code.txt; git -C "$T" commit -q -m move
git -C "$T" push -q origin main; git -C "$T" reset -q --hard HEAD~1
assert_contains "left out" "$(run_next --findings)" '2 tools entries left out'

echo "0279 AC6 — a tools checkout a retro can reach is counted as before"
for why in level backlog-only no-upstream not-git; do
  case "$why" in
    level)        tools_fixture git ;;
    backlog-only) tools_fixture git; tools_behind .tickets/more.md ;;
    no-upstream)  tools_fixture git; git -C "$T" branch -q --unset-upstream ;;
    not-git)      tools_fixture ;;
  esac
  out="$(run_next --findings)" && rc=0 || rc=$?
  assert_rc           "$why: exits 0"           "$rc" 0 "$out"
  assert_contains     "$why: counts all four"   "$out" 'FINDINGS  4 entries'
  assert_not_contains "$why: leaves nothing out" "$out" 'left out'
  assert_not_contains "$why: and nothing is unpushed" "$out" 'unpushed'
  out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
  assert_rc           "$why: --drive exits 5"   "$rc" 5 "$out"
done

echo "0279 AC7 — an entry left out has no clock, and the omission needs no local buffer to be printed"
tools_fixture git; tools_behind code.txt
printf 'findings_max_sprints: 1\n' >> "$FIX/.tickets/config.yml"
mkdir -p "$FIX/.tickets/runs"
printf '{"event": "sprint_ended", "run": "r", "at": "2026-09-03T00:00:00Z"}\n' > "$FIX/.tickets/runs/r.jsonl"
out="$(run_next --findings)" && rc=0 || rc=$?
assert_contains     "dates the local entry"           "$out" 'oldest entry 2026-09-05 has survived 0 completed'
assert_not_contains "and not the older tools one"     "$out" '2026-09-01'
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc           "so the age limit is not crossed" "$rc" 3 "$out"
rm "$FIX/.tickets/FINDINGS.md"
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "no local buffer: exits 0"            "$rc" 0 "$out"
assert_contains "counts nothing"                      "$out" 'FINDINGS  0 entries'
assert_contains "and still prints the omission"       "$out" '2 tools entries left out'
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_contains "and so does --drive"                 "$(printf '%s\n' "$out" | grep '^NOTE' || true)" '2 tools entries left out'

echo "0279 AC8 — unpushed commits in the tools checkout are named, and its entries still counted"
tools_fixture git
out="$(run_next --findings)" && rc=0 || rc=$?
assert_not_contains "level: no such line"             "$out" 'unpushed'
tools_commit code.txt; tools_commit .tickets/a.md; tools_commit .tickets/b.md
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "three ahead: exits 0"                "$rc" 0 "$out"
assert_contains "names the count and the branch"      "$out" '3 unpushed commits on main'
assert_contains "and the entries are still counted"   "$out" 'FINDINGS  4 entries'
# other.txt, not code.txt: a commit identical to the pushed one, made in the same second, is that commit.
tools_fixture git; tools_behind code.txt
tools_commit other.txt; tools_commit .tickets/a.md; tools_commit .tickets/b.md
out="$(run_next --findings)" && rc=0 || rc=$?
assert_contains "ahead and behind: the line is there too" "$out" '3 unpushed commits on main'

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
