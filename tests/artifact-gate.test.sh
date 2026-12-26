#!/bin/sh
#
# Behavioural guard for artifact gates (0214): a gate `queue` cached in config.yml from a company
# profile, which every script that moves an item forward refuses to pass without the item's field.
#
# Each case scaffolds a throwaway git repo holding the real template scripts side by side, because
# the claim under test is about the set: `close`, `handoff`, `capture` and `reopen` must all refuse
# the same move, and `next` must say so without hiding the row. A refusal is asserted with its exit
# code, its message AND an unchanged tree, since a refusal that half-wrote is the worse failure.
#
# The gate names here are invented. No organization's gate belongs in this repo.
#
# Usage:  tests/artifact-gate.test.sh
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
TEMPLATES="$ROOT/skills/queue/templates"
BL=".tickets"

PASS=0
FAIL=0
FIX=""
cleanup() { [ -n "$FIX" ] && rm -rf "$FIX"; return 0; }
trap 'announce_abort cleanup' EXIT
trap cleanup INT TERM

ok()  { PASS=$((PASS + 1)); echo "  ok   — $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL — $1"; [ -z "${2:-}" ] || printf '%s\n' "$2" | sed 's/^/         | /'; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 — expected: $3" "$2" ;; esac; }
hasnt() { case "$2" in *"$3"*) bad "$1 — did not expect: $3" "$2" ;; *) ok "$1" ;; esac; }

# --- fixture ----------------------------------------------------------------------------------
# The gate block most cases use: field x_record, blocking the stage named in $1.
gate() {
  printf 'artifact_gates:\n  - name: x_gate\n    field: x_record\n    blocks: %s\n    question: "Does this change need a record?"\n' "$1"
}

# scaffold <config-tail>: a backlog with every script, and config.yml ending in the given text.
scaffold() {
  cleanup
  FIX="$(mktemp -d)"
  mkdir -p "$FIX/$BL/items"
  git -C "$FIX" init -q -b main
  git -C "$FIX" config user.email test@example.invalid
  git -C "$FIX" config user.name "artifact gate test"
  for s in next close handoff capture reopen; do cp "$TEMPLATES/$s" "$FIX/$BL/$s"; chmod +x "$FIX/$BL/$s"; done
  printf '# Backlog\n\n| ID | Title | Next | Status | Parent |\n|------|-------|------|--------|--------|\n' > "$FIX/$BL/QUEUE.md"
  printf '# Done\n\n| ID | Title | Type | QA | Closed | Item |\n|------|-------|------|----|--------|------|\n' > "$FIX/$BL/DONE.md"
  printf '# Ranking\n' > "$FIX/$BL/RANKING.md"
  { printf 'project: fixture\nnext_id: 2\n'; [ -z "$1" ] || printf '%s\n' "$1"; } > "$FIX/$BL/config.yml"
}

# ticket <id> <next> <status> <token> <field-line>: a row and its item. An empty <field-line> writes
# no line at all, which is the never-answered state.
ticket() {
  printf '| %s | Fixture %s | %s | %s |  |\n' "$1" "$1" "$2" "$3" >> "$FIX/$BL/QUEUE.md"
  {
    printf -- '---\nid: "%s"\ntitle: Fixture %s\ntype: chore\nnext: %s\nstatus: %s\nqa_level: verify\n' "$1" "$1" "$2" "$3"
    [ -z "${6:-}" ] || printf '%s\n' "$6"
    [ -z "$5" ] || printf '%s\n' "$5"
    printf 'blocked_by: []\nclaimed_by: %s\nclaimed_at:\ntouches:\n---\n\n## Acceptance criteria\n\n- [ ] AC1 — it holds (`tests/guard.test.sh`)\n\n## QA evidence\n\nConventions: ../conventions\n' "$4"
  } > "$FIX/$BL/items/$1-fixture.md"
}

seal() {
  mkdir -p "$FIX/tests"
  printf '#!/bin/sh\n' > "$FIX/tests/guard.test.sh"; chmod +x "$FIX/tests/guard.test.sh"
  git -C "$FIX" add -A && git -C "$FIX" commit -qm seed
}

# run <script> <args…>: sets RC and OUT (both streams).
run() { r_s="$1"; shift; OUT="$("$FIX/$BL/$r_s" "$@" 2>&1)" && RC=0 || RC=$?; }

# refused <label>: the last run exited non-zero and left no commit, no edit and no lock.
refused() {
  if [ "$RC" -ne 0 ]; then ok "$1 — refused"; else bad "$1 — expected a refusal, got exit 0" "$OUT"; fi
  if [ "$(git -C "$FIX" rev-list --count HEAD)" = 1 ] && [ -z "$(git -C "$FIX" status --porcelain)" ] && [ ! -d "$FIX/$BL/.lock" ]; then
    ok "$1 — the tree is unchanged and no lock remains"
  else bad "$1 — something was written" "$(git -C "$FIX" status --porcelain; git -C "$FIX" log --oneline)"; fi
}
accepted() { if [ "$RC" -eq 0 ]; then ok "$1"; else bad "$1 — exited $RC" "$OUT"; fi; }

# --- AC1–AC3: close -----------------------------------------------------------------------------
echo "AC1 — close refuses a triggered gate whose artifact is missing"
scaffold "$(gate verify)"
ticket 0001 verify in-progress tok0 'x_record:'
seal
run close 0001 tok0
refused "empty field"
has "names the gate" "$OUT" 'x_gate'
has "and the field to fill" "$OUT" 'x_record'
has "and says no lock was taken" "$OUT" 'no lock was taken'

echo "AC1 — a comment or empty quotes are still an empty field"
for line in 'x_record:   # the record, once it exists' 'x_record: ""'; do
  scaffold "$(gate verify)"; ticket 0001 verify in-progress tok0 "$line"; seal
  run close 0001 tok0
  refused "$line"
done

echo "AC2 — close accepts a named artifact, and a declined gate"
for line in 'x_record: docs/record.md' 'x_record: n/a'; do
  scaffold "$(gate verify)"; ticket 0001 verify in-progress tok0 "$line"; seal
  run close 0001 tok0
  accepted "$line closes"
  if grep -q '0001' "$FIX/$BL/DONE.md"; then ok "$line — the row reached DONE.md"; else bad "$line — no DONE.md row"; fi
done

echo "AC3 — an absent field was never answered, and is not a no"
scaffold "$(gate verify)"
ticket 0001 verify in-progress tok0 ''
seal
run close 0001 tok0
refused "absent field"
has "says it was never answered" "$OUT" 'never answered'
has "naming the gate" "$OUT" 'x_gate'

echo "FR4 — a field named only in the item's body does not answer the gate"
scaffold "$(gate verify)"; ticket 0001 verify in-progress tok0 ''
printf '\nx_record: docs/record.md\n' >> "$FIX/$BL/items/0001-fixture.md"; seal
run close 0001 tok0
refused "body line"

echo "FR4 — a close_by: develop close passes both develop and verify"
for stage in develop verify; do
  scaffold "$(gate "$stage")"
  ticket 0001 develop in-progress tok0 'x_record:' 'close_by: develop'
  seal
  run close 0001 tok0
  refused "light close over a gate blocking $stage"
  has "names the field" "$OUT" 'x_record'
done

echo "FR4 — a gate the item has already passed is not asked again"
scaffold "$(gate develop)"; ticket 0001 verify in-progress tok0 ''; seal
run close 0001 tok0
accepted "a close from verify over a gate blocking develop"

# --- AC4: handoff, capture, reopen ----------------------------------------------------------------
echo "AC4 — handoff refuses the forward move and allows the backward one"
scaffold "$(gate develop)"; ticket 0001 develop in-progress tok0 'x_record:'; seal
run handoff 0001 tok0 verify
refused "develop -> verify"
has "names the gate" "$OUT" 'x_gate'
has "and the field" "$OUT" 'x_record'
scaffold "$(gate develop)"; ticket 0001 verify in-progress tok0 'x_record:'; seal
run handoff 0001 tok0 develop
accepted "verify -> develop is not checked"
scaffold "$(gate develop)"; ticket 0001 develop in-progress tok0 'x_record:'; seal
run handoff 0001 tok0 develop
accepted "develop -> develop, within the stage, is not checked"
scaffold "$(gate develop)"; ticket 0001 develop in-progress tok0 'x_record: n/a'; seal
run handoff 0001 tok0 verify
accepted "develop -> verify with the gate declined"

echo "FR4 — a move that jumps over the blocking stage passes the gate too"
scaffold "$(gate design)"; ticket 0001 queue in-progress tok0 'x_record:'; seal
run handoff 0001 tok0 verify
refused "queue -> verify over a gate blocking design"

# draft <next> <field-line>
draft() {
  DRAFT="$FIX/draft.md"
  printf -- '---\nid: "NNNN"\ntitle: A drafted ticket\ntype: chore\nnext: %s\nstatus: ready\nqa_level: unit\nparent:\n%s\nblocked_by: []\nclaimed_by:\nac_digest:\n---\n\n## Acceptance criteria\n\n- [ ] AC1 — it holds\n' "$1" "$2" > "$DRAFT"
}
echo "AC4 — capture refuses a draft created past the blocking stage"
scaffold "$(gate develop)"; draft verify 'x_record:'; seal
run capture "$DRAFT" top
refused "a draft at verify"
has "names the field" "$OUT" 'x_record'
scaffold "$(gate develop)"; draft develop 'x_record:'; seal
run capture "$DRAFT" top
accepted "a draft at the blocking stage itself is created"
scaffold "$(gate queue)"; draft develop 'x_record:'; seal
run capture "$DRAFT" top
refused "a draft past a gate blocking queue"
scaffold "$(gate develop)"; draft verify 'x_record: n/a'; seal
run capture "$DRAFT" top
accepted "a draft at verify with the gate declined"

# sliced <field-line>: a single-file sliced item with S1 ticked, so its split makes a done child.
sliced() {
  ticket 0001 develop ready '' "$1"
  printf '\n## Progress\n\n- [x] S1 — the first — discharges AC1\n- [ ] S2 — the second — discharges none\n' >> "$FIX/$BL/items/0001-fixture.md"
  seal
  stamp="$("$FIX/$BL/next" --ac-digest 0001)"
  awk -v s="$stamp" '/^touches:/ { print; print s; next } { print }' "$FIX/$BL/items/0001-fixture.md" > "$FIX/i" && mv "$FIX/i" "$FIX/$BL/items/0001-fixture.md"
  git -C "$FIX" commit -q --amend -m seed -- "$BL/items/0001-fixture.md"
}
echo "FR4 — capture --split refuses a child created past the stage, and carries the answer to each child"
scaffold "$(gate develop)"; sliced 'x_record:'
run capture --split 0001
refused "a split whose ticked slice becomes a done child"
has "names the field" "$OUT" 'x_record'
scaffold "$(gate develop)"; sliced 'x_record: docs/record.md  # agreed'
run capture --split 0001
accepted "the split goes ahead once the item names the artifact"
kids="$(grep -l '^parent: "0001"' "$FIX/$BL"/items/*.md | wc -l | tr -d ' ')"
carried="$(grep -l '^parent: "0001"' "$FIX/$BL"/items/*.md | xargs grep -l '^x_record: docs/record.md' | wc -l | tr -d ' ')"
if [ "$kids" = 2 ] && [ "$carried" = 2 ]; then ok "both children carry the item's answer"; else bad "$carried of $kids children carry the answer"; fi

echo "FR4 — splitting a slice gives its new siblings the slice's answer"
scaffold "$(gate develop)"
printf '| 0001 | An outcome | develop | ready |  |\n' >> "$FIX/$BL/QUEUE.md"
printf -- '---\nid: "0001"\ntitle: An outcome\ntype: chore\nnext:\nstatus: active\nqa_level: verify\nparent:\nblocked_by: []\nclaimed_by:\ntouches:\nac_digest:\n---\n\n## Progress\n\n- [ ] S1 — 0002 — the slice\n' > "$FIX/$BL/items/0001-outcome.md"
printf -- '---\nid: "0002"\ntitle: The slice\ntype: chore\nnext: develop\nstatus: ready\nqa_level: verify\nparent: "0001"\nrelates: []\nx_record: n/a\nblocked_by: []\nclaimed_by:\ntouches:\nac_digest:\n---\n\n## Progress\n\n- [ ] S1 — one — discharges none\n- [ ] S2 — two — discharges none\n' > "$FIX/$BL/items/0002-slice.md"
seal
run capture --split 0002
accepted "the slice splits"
sib="$(grep -l '^id: "0003"' "$FIX/$BL"/items/*.md || true)"
if [ -n "$sib" ] && grep -q '^x_record: n/a' "$sib"; then ok "the new sibling carries the answer"; else bad "the new sibling carries no answer" "$OUT"; fi

echo "FR4 — reopen --resume is a forward move when it names a later stage"
scaffold "$(gate develop)"; ticket 0001 develop waiting '' 'x_record:'; seal
run reopen 0001 --resume verify
refused "waiting at develop, resumed at verify"
has "names the gate" "$OUT" 'x_gate'
scaffold "$(gate develop)"; ticket 0001 develop waiting '' 'x_record:'; seal
run reopen 0001 --resume
accepted "resumed at its own stage"

# --- AC5 / FR6: a block that cannot be read ---------------------------------------------------------
echo "AC5 — an unknown key, and a field that collides with an item key, stop close, handoff and next"
unknown="$(gate verify)
    owner: somebody"
collides="$(gate verify | sed 's/x_record/next/')"
for shape in unknown collides; do
  case "$shape" in unknown) block="$unknown"; line='owner: somebody' ;; *) block="$collides"; line='field: next' ;; esac
  scaffold "$block"; ticket 0001 verify in-progress tok0 'x_record: n/a'; seal
  run close 0001 tok0
  refused "$shape: close"
  has "$shape: close names the line" "$OUT" "$line"
  scaffold "$block"; ticket 0001 develop in-progress tok0 'x_record: n/a'; seal
  run handoff 0001 tok0 verify
  refused "$shape: handoff"
  has "$shape: handoff names the line" "$OUT" "$line"
  scaffold "$block"; ticket 0001 verify ready '' 'x_record: n/a'; seal
  for mode in verify '' --drive --waiting --drift; do
    # shellcheck disable=SC2086
    run next $mode
    if [ "$RC" -ne 0 ]; then ok "$shape: next $mode exits non-zero"; else bad "$shape: next $mode exited 0" "$OUT"; fi
    has "$shape: next $mode names the line" "$OUT" "$line"
  done
done

echo "FR6 — capture and reopen stop on it too, and a backward hand-off does not"
scaffold "$unknown"; draft verify 'x_record: n/a'; seal
run capture "$DRAFT" top
refused "capture under a malformed block"
scaffold "$unknown"; ticket 0001 develop waiting '' 'x_record: n/a'; seal
run reopen 0001 --resume verify
refused "reopen --resume forward under a malformed block"
scaffold "$unknown"; ticket 0001 verify in-progress tok0 'x_record: n/a'; seal
run handoff 0001 tok0 develop
accepted "verify -> develop under a malformed block"

# malformed <label> <line the refusal names> <block>
malformed() {
  scaffold "$3"; ticket 0001 verify in-progress tok0 'x_record: n/a'; seal
  run close 0001 tok0
  if [ "$RC" -ne 0 ] && [ ! -d "$FIX/$BL/.lock" ]; then ok "$1 — refused"; else bad "$1 — closed as if there were no gate" "$OUT"; fi
  has "$1 — names the line" "$OUT" "$2"
}
echo "FR6 — every other way out of the shape refuses"
G="$(gate verify)"
malformed "no question"           '- name: x_gate' "$(printf '%s\n' "$G" | grep -v question)"
malformed "a repeated key"        'blocks: develop' "$G
    blocks: develop"
malformed "a stage that is not one" 'blocks: release' "$(printf '%s\n' "$G" | sed 's/verify/release/')"
malformed "a capital in the name" 'name: X_gate' "$(printf '%s\n' "$G" | sed 's/x_gate/X_gate/')"
malformed "an empty field"        'field:' "$(printf '%s\n' "$G" | sed 's/ x_record//')"
malformed "an unquoted question"  'question: Does' "$(printf '%s\n' "$G" | tr -d '"')"
malformed "an empty question"     'question: ""' "$(printf '%s\n' "$G" | sed 's/question: .*/question: ""/')"
malformed "a tab indent"          'field: x_record' "$(printf '%s\n' "$G" | sed "s/^    field/$(printf '\t')field/")"
malformed "a key off its indent"  'field: x_record' "$(printf '%s\n' "$G" | sed 's/^    field/  field/')"
malformed "a line that is no key" 'just words' "$G
    just words"
malformed "no gate under the key" 'artifact_gates:' 'artifact_gates:'
malformed "an inline list"        'artifact_gates: []' 'artifact_gates: []'
malformed "a second block"        'artifact_gates:' "$G
$G"
malformed "an indented block key" 'stands at the margin' " $G"
malformed "an unindented list"    '- name: x_gate' "$(printf '%s\n' "$G" | sed 's/^  //')"
malformed "a bad second gate"     'colour: red' "$G
  - name: y_gate
    colour: red"

echo "FR1 — no item key can be a gate's field, read from the shipped item template"
keys="$(awk 'NR == 1 { next } /^---$/ { exit } /^[a-z_]+:/ { sub(/:.*/, ""); print }' "$TEMPLATES/item.md")"
n=0
for key in $keys; do
  scaffold "$(gate verify | sed "s/x_record/$key/")"; ticket 0001 verify in-progress tok0 ''; seal
  run close 0001 tok0
  case "$RC|$OUT" in 0\|*) bad "field: $key was accepted" "$OUT" ;; *"field: $key"*) n=$((n + 1)) ;; *) bad "field: $key refused without naming its line" "$OUT" ;; esac
done
if [ "$n" -gt 15 ] && [ "$n" = "$(printf '%s\n' $keys | wc -l | tr -d ' ')" ]; then ok "all $n template keys are refused"; else bad "$n template keys were refused by name"; fi

echo "FR1 — comments, single quotes, blank lines and a second gate all parse"
scaffold "$(printf 'artifact_gates:  # cached by queue\n\n  # why this one exists\n  - name: x_gate  # a comment\n    question: %s\n    blocks: develop\n    field: x_record\n  - name: y_gate\n    field: y_record\n    blocks: verify\n    question: "Is it #2: a \\"big\\" change?"  # asked on Add\nafter: 1' "'Does it?'")"
ticket 0001 verify in-progress tok0 'y_record:'
seal
run close 0001 tok0
refused "the second of two gates"
has "names the second gate" "$OUT" 'y_gate'
hasnt "and not the first, already passed" "$OUT" 'x_gate'

# --- AC6 / FR5: next ---------------------------------------------------------------------------
echo "AC6 — next lists the row and names the unmet gate"
scaffold "$(gate verify)"; ticket 0001 verify ready '' 'x_record:'; seal
for mode in verify '' --drive; do
  # shellcheck disable=SC2086
  run next $mode
  accepted "next $mode exits 0"
  has "next $mode still lists the row" "$OUT" '0001'
  lines="$(printf '%s\n' "$OUT" | grep 'x_gate' | grep -c 'x_record' || true)"
  if [ "$lines" = 1 ]; then ok "next $mode has one line naming the gate and its field"; else bad "next $mode has $lines such lines" "$OUT"; fi
done
run next verify
has "the row is offered, not skipped" "$OUT" 'TAKE      0001'
run next --drive
has "and dispatched" "$OUT" 'DISPATCH  verify 0001'

echo "FR5 — a waiting row, and the takeable row under an untakeable first, are annotated too"
scaffold "$(gate develop)"
ticket 0001 verify waiting '' 'x_record: n/a'
ticket 0002 develop waiting '' 'x_record:'
ticket 0003 develop ready '' 'x_record:'
printf '\n## Waiting on\n\nWho signs the record?\n' | tee -a "$FIX/$BL/items/0001-fixture.md" >> "$FIX/$BL/items/0002-fixture.md"
seal
run next --waiting
has "next --waiting names the gate on the waiting row" "$OUT" '0002 | artifact gate x_gate'
hasnt "and not on the one that answered it" "$OUT" '0001 | artifact gate'
run next
has "next names it on the TAKEABLE row" "$OUT" '0003 | artifact gate x_gate'

echo "FR5 — an absent field is named as unanswered; an answered or later gate prints nothing"
scaffold "$(gate verify)"; ticket 0001 verify ready '' ''; seal
run next verify
has "never answered" "$OUT" 'never answered'
scaffold "$(gate verify)"; ticket 0001 verify ready '' 'x_record: n/a'; seal
run next verify
hasnt "a declined gate" "$OUT" 'x_gate'
scaffold "$(gate verify)"; ticket 0001 develop ready '' 'x_record:'; seal
run next develop
hasnt "a gate at a later stage" "$OUT" 'x_gate'

echo "FR9 — with no block, nothing is asked"
scaffold ''; ticket 0001 verify in-progress tok0 ''; seal
run close 0001 tok0
accepted "a close with no gate declared"
scaffold '# artifact_gates: is documented in the reference'; ticket 0001 verify in-progress tok0 ''; seal
run close 0001 tok0
accepted "a commented-out mention declares nothing"

echo
echo "artifact-gate: $PASS passed, $FAIL failed"
TALLIED=1
[ "$FAIL" -eq 0 ] || exit 1
