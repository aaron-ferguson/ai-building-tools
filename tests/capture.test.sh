#!/bin/sh
#
# Behavioural guard for skills/queue/templates/capture (0242 S8: FR1–FR5, FR9, FR56).
#
# queue Step 2's Add was the largest by-hand backlog write left: mint an id, bump next_id, write the
# item, insert the row, stamp ac_digest, append to RANKING.md, commit by pathspec, release the lock.
# `capture` is that composition as one call, and `capture --restamp` is the Re-specify path's stamp.
#
# As in tests/reopen.test.sh, assertions are about the RESULTING STATE, and every refusal is
# asserted on its message AND on the fixture being byte-for-byte unchanged — `exits non-zero` alone
# is satisfied by a refusal that half-edited a file first (`testing-conventions.md`).
#
# Usage:  tests/capture.test.sh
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
# copy-begin: saw-prefix
# A declared copy: tests/declared-copies.test.sh reds unless every copy of this block is identical.
saw()         { printf '%s\n' "$1" | sed '1s/^/         saw: /; 1!s/^/              /'; }
# copy-end: saw-prefix
# copy-begin: saw-on-pass
# A declared copy: tests/declared-copies.test.sh reds unless every copy of this block is identical.
saw_on_pass() { [ -n "${SHOW_MATCHED:-}" ] && saw "$1"; return 0; }
# copy-end: saw-on-pass

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
# The TEMPLATE copies run here, never .tickets/capture: a mutation applied to the installed copy
# lands a real diff and reddens nothing.
CAPTURE_SRC="$ROOT/skills/queue/templates/capture"
NEXT_SRC="$ROOT/skills/queue/templates/next"
[ -f "$CAPTURE_SRC" ] || { echo "no capture script at $CAPTURE_SRC" >&2; exit 2; }

PASS=0
FAIL=0
FIX=""

cleanup() { [ -n "$FIX" ] && rm -rf "$FIX"; return 0; }
trap 'announce_abort cleanup' EXIT
trap cleanup INT TERM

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
assert_nonzero() {
  if [ "$2" -ne 0 ]; then ok "$1"; else bad "$1"; saw "wanted any exit but 0
$3"; fi
}

BL() { printf '%s' "$FIX/repo/.tickets"; }
# Every file under the backlog, the lock directory included: a refusal that half-wrote one, or left
# a .lock, changes this.
fingerprint() { (cd "$(BL)" && find . -path ./.lock -prune -o -type f -print | LC_ALL=C sort | xargs cksum; ls -d .lock 2>/dev/null || true); }
commits() { git -C "$FIX/repo" rev-list --count HEAD; }
data_ids() { awk -F'|' '/^\|/ { n++; if (n > 2) { v = $2; gsub(/ /, "", v); printf "%s ", v } }' "$(BL)/QUEUE.md"; }

run() { # run <args...> — the capture under test, from the repo root; sets RC, OUT, ERR
  if (cd "$FIX/repo" && ./.tickets/capture "$@" >"$FIX/out" 2>"$FIX/err"); then RC=0; else RC=$?; fi
  OUT="$(cat "$FIX/out")"; ERR="$(cat "$FIX/err")"
}

item_md() { # item_md <id> <title> <next> <status> [claimed_by]
  printf -- '---\nid: "%s"\ntitle: %s\ntype: bug\nnext: %s\nstatus: %s\nparent:\nblocked_by: []\nclaimed_by: %s\n---\n\n## Acceptance criteria\n\n- [ ] AC1 — %s first\n- [ ] AC2 — %s second\n\n## Notes & decisions\n' \
    "$1" "$2" "$3" "$4" "${5:-}" "$2" "$2"
}

# A fixture whose next_id (5) LAGS the disk (0007 is on it), which is the drift AC1 is about.
fresh() {
  [ -z "$FIX" ] || rm -rf "$FIX"
  FIX="$(mktemp -d)"
  mkdir -p "$(BL)/items"
  git -C "$FIX/repo" init -q -b main
  git -C "$FIX/repo" config user.email fixture@example.com
  git -C "$FIX/repo" config user.name fixture
  cp "$CAPTURE_SRC" "$NEXT_SRC" "$(BL)/"
  chmod +x "$(BL)/capture" "$(BL)/next"
  printf '# config\nnext_id: 5\nfindings_threshold: 20\n' > "$(BL)/config.yml"
  printf '# Backlog\n\n| ID | Title | Next | Status | Parent |\n|------|-------|------|--------|--------|\n| 0001 | One | develop | ready |  |\n| 0003 | Three | develop | ready |  |\n' > "$(BL)/QUEUE.md"
  printf '# Ranking\n\nstanding text\n' > "$(BL)/RANKING.md"
  item_md 0001 One develop ready > "$(BL)/items/0001-one.md"
  item_md 0003 Three develop ready > "$(BL)/items/0003-three.md"
  printf -- '---\nid: "0007"\ntitle: Old\nnext:\nstatus: done\n---\n' > "$(BL)/items/0007-old.md"
  for i in 0001 0003; do
    d="$("$(BL)/next" --ac-digest "$i")"
    f="$(ls "$(BL)/items/$i-"*.md)"
    awk -v l="$d" 'NR > 1 && /^---$/ && !s { print l; s = 1 } { print }' "$f" > "$FIX/t" && cat "$FIX/t" > "$f"
  done
  git -C "$FIX/repo" add -A
  git -C "$FIX/repo" commit -q -m fixture
  item_md NNNN 'Make the thing work, properly' develop ready > "$FIX/draft.md"
}

# --- AC1 ----------------------------------------------------------------------------------------
echo "0242 AC1 — mint from the disk, correct next_id, insert above the anchor, one commit"
fresh
before="$(commits)"
run "$FIX/draft.md" above:0003
assert_eq "exits 0" "$RC" 0
written="$(ls "$(BL)/items" | grep '^0008-' || true)"
assert_eq "writes items/0008-<slug>.md" "$written" "0008-make-the-thing-work-properly.md"
assert_contains "the item carries id 0008" "$(cat "$(BL)/items/0008-"*.md 2>/dev/null)" 'id: "0008"'
assert_eq "sets next_id: 9" "$(grep '^next_id:' "$(BL)/config.yml")" "next_id: 9"
assert_eq "inserts the row directly above 0003" "$(data_ids)" "0001 0008 0003 "
assert_eq "makes exactly one commit" "$(commits)" "$((before + 1))"
assert_eq "the commit names only QUEUE.md, config.yml and the item" \
  "$(git -C "$FIX/repo" show --name-only --format= HEAD | LC_ALL=C sort | tr '\n' ' ')" \
  ".tickets/QUEUE.md .tickets/config.yml .tickets/items/0008-make-the-thing-work-properly.md "
assert_eq "prints the new id last" "$(printf '%s\n' "$OUT" | tail -1)" "0008"
assert_contains "the commit carries the trailer" "$(git -C "$FIX/repo" log -1 --format=%B)" "Co-Authored-By: "
assert_eq "no .lock is left" "$(ls -d "$(BL)/.lock" 2>/dev/null || true)" ""

# --- AC2 ----------------------------------------------------------------------------------------
echo "0242 AC2 — the stamp equals ./next --ac-digest over the written item"
stamped="$(grep '^ac_digest:' "$(BL)/items/0008-"*.md || true)"
computed="$("$(BL)/next" --ac-digest 0008)"
assert_eq "the item's ac_digest: line is ./next --ac-digest 0008's output" "$stamped" "$computed"
assert_contains "and it stamps both criteria" "$stamped" "AC1="
assert_contains "and it stamps both criteria (AC2)" "$stamped" "AC2="

# --- the other positions, and --ranking --------------------------------------------------------
echo "0242 FR5 — top, below:, and --ranking's text appended to RANKING.md"
fresh
run "$FIX/draft.md" top
assert_eq "top puts the row first" "$(data_ids)" "0008 0001 0003 "
item_md NNNN 'Second' design ready > "$FIX/draft2.md"
printf 'why 0009 sits below 0001\n' > "$FIX/rank.txt"
run "$FIX/draft2.md" below:0001 --ranking "$FIX/rank.txt"
assert_eq "exits 0" "$RC" 0
assert_eq "below:0001 puts the row directly under 0001, and the id climbs to 0009" "$(data_ids)" "0008 0001 0009 0003 "
assert_eq "next_id follows to 10" "$(grep '^next_id:' "$(BL)/config.yml")" "next_id: 10"
assert_eq "the row carries the draft's next: and status:" \
  "$(grep '^| 0009 ' "$(BL)/QUEUE.md")" "| 0009 | Second | design | ready |  |"
assert_eq "RANKING.md ends with the --ranking text" "$(tail -1 "$(BL)/RANKING.md")" "why 0009 sits below 0001"
assert_contains "and the commit carries RANKING.md" "$(git -C "$FIX/repo" show --name-only --format= HEAD)" ".tickets/RANKING.md"

# --- AC3 ----------------------------------------------------------------------------------------
echo "0242 AC3 — a draft with no AC1 line is refused and changes nothing"
fresh
grep -v 'AC1 —' "$FIX/draft.md" > "$FIX/noac.md"
fp="$(fingerprint)"; before="$(commits)"
run "$FIX/noac.md" above:0003
assert_nonzero "exits non-zero" "$RC" "$ERR"
assert_contains "names what is wrong" "$ERR" "no '- [ ] AC1 —' line"
assert_eq "writes no file, leaves QUEUE.md and config.yml byte-identical, leaves no .lock" "$(fingerprint)" "$fp"
assert_eq "makes no commit" "$(commits)" "$before"
for bad_case in 'title' 'next' 'status'; do
  case "$bad_case" in
    title)  sed 's/^title: .*/title:/' "$FIX/draft.md" > "$FIX/bad.md"; want="no title:" ;;
    next)   sed 's/^next: .*/next: build/' "$FIX/draft.md" > "$FIX/bad.md"; want="next: is 'build'" ;;
    status) sed 's/^status: .*/status: in-progress/' "$FIX/draft.md" > "$FIX/bad.md"; want="status: is 'in-progress'" ;;
  esac
  run "$FIX/bad.md" top
  assert_contains "a draft with a bad $bad_case is refused by name" "$ERR" "$want"
  assert_eq "and changes nothing" "$(fingerprint)" "$fp"
done

# --- AC4 ----------------------------------------------------------------------------------------
echo "0242 AC4 — another session's staged path stays staged and out of the capture commit"
fresh
printf 'theirs\n' > "$FIX/repo/other.txt"
git -C "$FIX/repo" add other.txt
run "$FIX/draft.md" top
assert_eq "exits 0" "$RC" 0
assert_not_contains "other.txt is absent from the capture commit" \
  "$(git -C "$FIX/repo" show --name-only --format= HEAD)" "other.txt"
assert_eq "and is still staged afterwards" "$(git -C "$FIX/repo" diff --cached --name-only)" "other.txt"

# --- AC5 ----------------------------------------------------------------------------------------
echo "0242 AC5 — an anchor that is no row is refused before minting"
fresh
fp="$(fingerprint)"; before="$(commits)"
run "$FIX/draft.md" above:9999
assert_nonzero "exits non-zero" "$RC" "$ERR"
assert_contains "names the anchor" "$ERR" "above:9999 names no row in QUEUE.md"
assert_eq "changes no file and leaves no .lock" "$(fingerprint)" "$fp"
assert_eq "makes no commit" "$(commits)" "$before"
assert_eq "and leaves nothing staged" "$(git -C "$FIX/repo" diff --cached --name-only)" ""
run "$FIX/draft.md" sideways
assert_contains "a position it cannot parse is refused by name" "$ERR" "'sideways' is not a position"

# --- FR1 / FR2 / FR56 -------------------------------------------------------------------------
echo "0242 FR1 — a busy lock is retried, then refused, and never broken"
fresh
mkdir "$(BL)/.lock" && printf 'claim 0001 by cd34\n' > "$(BL)/.lock/held-by"
BACKLOG_LOCK_TRIES=1; export BACKLOG_LOCK_TRIES
run "$FIX/draft.md" top
unset BACKLOG_LOCK_TRIES
assert_nonzero "exits non-zero" "$RC" "$ERR"
assert_contains "names the holder" "$ERR" "backlog is locked by: claim 0001 by cd34"
assert_eq "the other session's lock is still there" "$(cat "$(BL)/.lock/held-by")" "claim 0001 by cd34"
assert_eq "and no item was written" "$(ls "$(BL)/items" | grep -c '^0008-' || true)" "0"
rm -rf "$(BL)/.lock"
( sleep 1; rm -rf "$(BL)/.lock" ) &
mkdir "$(BL)/.lock"
BACKLOG_LOCK_TRIES=5; export BACKLOG_LOCK_TRIES
run "$FIX/draft.md" top
unset BACKLOG_LOCK_TRIES
wait
assert_eq "a lock released while it waits is taken, and the capture lands" "$RC" 0

echo "0242 FR2 — uncommitted changes to a file the commit names are refused, not carried"
fresh
printf '\nsomeone else\n' >> "$(BL)/QUEUE.md"
fp="$(fingerprint)"
run "$FIX/draft.md" top
assert_nonzero "exits non-zero" "$RC" "$ERR"
assert_contains "names the file" "$ERR" "QUEUE.md"
assert_eq "and changes nothing" "$(fingerprint)" "$fp"

# 0257: one backlog commit on main that <branch> lacks, then back on <branch>
diverge_main() { # diverge_main <repo> <backlog dir, repo-relative> <branch>
  git -C "$1" switch -q main; echo x >> "$1/$2/from-main.md"
  git -C "$1" add -- "$2/from-main.md"; git -C "$1" commit -q -m from-main -- "$2/from-main.md"
  git -C "$1" switch -q "$3"; }
branch_list() { git -C "$1" branch --list --format='%(refname:short)' | LC_ALL=C sort | tr '\n' ' '; }
echo "0242 FR56, 0257 AC5 — refused up front on a branch behind main's backlog"
fresh
git -C "$FIX/repo" switch -q -c feature
diverge_main "$FIX/repo" .tickets feature
fp="$(fingerprint)"
run "$FIX/draft.md" top
assert_nonzero "exits non-zero" "$RC" "$ERR"
assert_contains "names main and the count" "$ERR" "'main' has 1 backlog commit(s) this checkout's HEAD lacks"
assert_contains "names git merge main" "$ERR" "git merge main"
assert_not_contains "never suggests a switch" "$ERR" "git switch"
assert_eq "and changes nothing" "$(fingerprint)" "$fp"
branches_before="$(branch_list "$FIX/repo")"
git -C "$FIX/repo" merge -q --no-edit main
run "$FIX/draft.md" top
assert_eq "0257 AC4/AC5: after git merge main it exits 0" "$RC" 0
assert_eq "0257 AC4: HEAD is still feature" "$(git -C "$FIX/repo" symbolic-ref --short HEAD)" feature
assert_eq "0257 AC4: the branch list is unchanged" "$(branch_list "$FIX/repo")" "$branches_before"

echo "0242 FR4 — --help prints usage and exits zero"
run --help
assert_eq "exits 0" "$RC" 0
assert_contains "documents the capture form" "$OUT" "capture <draft> <top|above:<row-id>|below:<row-id>> [--ranking <file>]"
assert_contains "documents the restamp form" "$OUT" "capture --restamp <id>"

# --- AC12 ---------------------------------------------------------------------------------------
echo "0242 AC12 — --restamp re-stamps an edited, unclaimed item so --drift reports no mismatch"
fresh
sed 's/AC2 — Three second/AC2 — Three second, sharpened/' "$(BL)/items/0003-three.md" > "$FIX/t"
cat "$FIX/t" > "$(BL)/items/0003-three.md"
drift_before="$("$(BL)/next" --drift 2>&1 || true)"
assert_contains "control: before the restamp --drift reports 0003's AC2 changed" "$drift_before" "0003"
assert_contains "control: and names the digest" "$drift_before" "AC2"
before="$(commits)"
run --restamp 0003
assert_eq "exits 0" "$RC" 0
drift_after="$("$(BL)/next" --drift 2>&1 || true)"
assert_not_contains "after it, --drift reports no digest mismatch for 0003" "$drift_after" "0003"
assert_eq "--check agrees" "$("$(BL)/next" --ac-digest 0003 --check)" "0003: ac_digest matches"
assert_eq "one commit" "$(commits)" "$((before + 1))"
assert_eq "naming only the item, its edit included" \
  "$(git -C "$FIX/repo" show --name-only --format= HEAD)" ".tickets/items/0003-three.md"
assert_eq "the tree is clean after it" "$(git -C "$FIX/repo" status --porcelain)" ""

echo "retro 2026-12-26 — an AC citing a commit older than an expects: path's last change gets a note"
fresh
old="$(git -C "$FIX/repo" rev-parse --short=8 HEAD)"
printf 'x\n' > "$FIX/repo/app.js"; git -C "$FIX/repo" add app.js; git -C "$FIX/repo" commit -q -m app
new="$(git -C "$FIX/repo" rev-parse --short=8 HEAD)"
f="$(BL)/items/0003-three.md"
awk -v o="$old" -v n="$new" '/^blocked_by:/ { print; print "expects:"; print "  - app.js # new"; print "  - README.md"; next }
  /AC1 —/ { print $0 " as at `" o "`"; next } /AC2 —/ { print $0 " as at " n " and deadbeef"; next } { print }' "$f" > "$FIX/t"
cat "$FIX/t" > "$f"
run --restamp 0003
assert_eq "exits 0: a note, never a refusal" "$RC" 0
assert_eq "names the AC, the commit, how far behind and the path, and nothing else" "$ERR" \
  "NOTE AC1 cites $old, which is 1 commit(s) behind HEAD on app.js"
assert_eq "still prints the id last" "$(printf '%s\n' "$OUT" | tail -1)" "0003"

echo "0242 FR9 — --restamp refuses a claimed item"
fresh
item_md 0003 Three develop in-progress ab12 > "$(BL)/items/0003-three.md"
git -C "$FIX/repo" commit -q -m hold -- .tickets/items/0003-three.md
fp="$(fingerprint)"; before="$(commits)"
run --restamp 0003
assert_nonzero "exits non-zero" "$RC" "$ERR"
assert_contains "names the holder" "$ERR" "claimed by [ab12]"
assert_eq "and changes nothing" "$(fingerprint)" "$fp"
assert_eq "and commits nothing" "$(commits)" "$before"

echo "0243 AC9 — a slice draft takes no rank, joins its outcome's ## Progress, and two levels is the cap"
epic_fresh() {
  fresh
  printf '| 0010 | Outcome | develop | ready |  |\n' >> "$(BL)/QUEUE.md"
  printf -- '---\nid: "0010"\ntitle: Outcome\nnext:\nstatus: active\nparent:\nblocked_by: []\nclaimed_by:\n---\n\n## Outcome\n\nAll of it.\n\n## Progress\n\n- [ ] S1 — 0011 — first\n- [ ] S2 — 0012 — second\n\n## Notes & decisions\n' > "$(BL)/items/0010-outcome.md"
  item_md 0011 "Slice one" develop ready | sed 's/^parent:$/parent: "0010"/' > "$(BL)/items/0011-slice-one.md"
  item_md 0012 "Slice two" design ready | sed 's/^parent:$/parent: "0010"/' > "$(BL)/items/0012-slice-two.md"
  git -C "$FIX/repo" add -A && git -C "$FIX/repo" commit -q -m epic
}
epic_fresh
item_md NNNN "Grandchild" develop ready | sed 's/^parent:$/parent: "0011"/' > "$FIX/draft"
fp="$(fingerprint)"; before="$(commits)"
run "$FIX/draft"
assert_nonzero "a draft whose parent has a parent exits non-zero" "$RC" "$ERR"
assert_contains "names the two-level cap" "$ERR" "the hierarchy is two levels"
assert_eq "mints no id and changes nothing" "$(fingerprint)" "$fp"
assert_eq "and commits nothing" "$(commits)" "$before"
item_md NNNN "Third slice" develop ready | sed 's/^parent:$/parent: "0010"/' > "$FIX/draft"
run "$FIX/draft" top
assert_nonzero "a slice draft given a rank position exits non-zero" "$RC" "$ERR"
assert_contains "and says a slice takes none" "$ERR" "takes no rank position"
assert_eq "and changes nothing" "$(fingerprint)" "$fp"
run "$FIX/draft"
assert_eq "a slice draft with no position captures" "$RC" 0
assert_eq "minted after the disk's highest id" "$(printf '%s\n' "$OUT" | tail -1)" 0013
assert_contains "its S3 line is appended to the outcome's ## Progress" "$(cat "$(BL)/items/0010-outcome.md")" '- [ ] S2 — 0012 — second
- [ ] S3 — 0013 — Third slice'
assert_eq "and no QUEUE.md row is added" "$(data_ids)" "0001 0003 0010 "
assert_eq "all in one commit" "$(commits)" "$((before + 1))"
assert_eq "which carries the item, the outcome and config.yml (the row is unchanged: 0011 is still first open)" \
  "$(git -C "$FIX/repo" show --name-only --format= HEAD | LC_ALL=C sort | tr '\n' ' ')" \
  ".tickets/config.yml .tickets/items/0010-outcome.md .tickets/items/0013-third-slice.md "
assert_eq "and leaves the tree clean" "$(git -C "$FIX/repo" status --porcelain)" ""
assert_contains "and the item keeps its parent:" "$(cat "$(BL)/items/0013-third-slice.md")" 'parent: "0010"'

echo "0243 FR15/FR29 — the first open slice sets its outcome's row; a single-file parent is refused"
fresh
printf '| 0010 | Outcome | develop | ready |  |\n' >> "$(BL)/QUEUE.md"
printf -- '---\nid: "0010"\ntitle: Outcome\nnext:\nstatus: active\nparent:\nclaimed_by:\n---\n\n## Progress\n\n- [x] S1 — 0011 — done one\n' > "$(BL)/items/0010-outcome.md"
item_md 0011 "Done one" develop done | sed 's/^parent:$/parent: "0010"/' > "$(BL)/items/0011-done-one.md"
git -C "$FIX/repo" add -A && git -C "$FIX/repo" commit -q -m epic
item_md NNNN "Next one" design ready | sed 's/^parent:$/parent: "0010"/' > "$FIX/draft"
run "$FIX/draft"
assert_eq "captures" "$RC" 0
assert_contains "the outcome's row now shows the new first open slice" "$(cat "$(BL)/QUEUE.md")" '| 0010 | Outcome | design | ready |  |'
fresh
printf -- '---\nid: "0003"\ntitle: Three\nnext: develop\nstatus: ready\nparent:\nclaimed_by:\n---\n\n## Progress\n\n- [ ] S1 — a legacy slice — discharges AC1\n' > "$(BL)/items/0003-three.md"
git -C "$FIX/repo" add -A && git -C "$FIX/repo" commit -q -m legacy
item_md NNNN "Child of legacy" develop ready | sed 's/^parent:$/parent: "0003"/' > "$FIX/draft"
fp="$(fingerprint)"
run "$FIX/draft"
assert_nonzero "a parent in the single-file sliced shape is refused" "$RC" "$ERR"
assert_contains "and names the split" "$ERR" "./capture --split 0003"
assert_eq "changing nothing" "$(fingerprint)" "$fp"
fresh
item_md NNNN "Unranked" develop ready > "$FIX/draft"
fp="$(fingerprint)"
run "$FIX/draft"
assert_nonzero "an outcome draft with no position is still refused" "$RC" "$ERR"
assert_eq "changing nothing" "$(fingerprint)" "$fp"

# --- 0243 S4: --split ---------------------------------------------------------------------------
# AC4/AC14. A single-file sliced item, 0003, with three slices — S1 ticked, S2 specified, S3
# `unspecified` — and a matching stamp. FR1 is cited by AC1 alone, so it moves to S1's child; FR2
# is cited by AC1 and AC2, which land in different children, and FR3 by nothing, so both stay.
split_fresh() {
  fresh
  printf '# Done\n\n| ID | Title | Type | QA | Closed | Item |\n|------|-------|------|----|--------|------|\n' > "$(BL)/DONE.md"
  printf -- '---\nid: "0003"\ntitle: Three\ntype: feature\nnext: develop\nstatus: ready\nqa_level: unit\nclose_by: verify\nparent:\nblocked_by: []\nclaimed_by:\nslice: S1\n---\n\n## Outcome\n\nThe outcome.\n\n## Functional requirements\n\n- FR1 — the first\n  thing\n- FR2 — the shared thing\n- FR3 — the uncited thing\n\n## Acceptance criteria\n\n- [x] AC1 — first holds, per FR1 and FR2\n- [ ] AC2 — second holds, per FR2\n\n  Red: second fails.\n- [ ] AC3 — third holds\nA column-0 note under the criteria.\n\n## Progress\n\n- [x] S1 — the first lands — discharges AC1\n- [ ] S2 — the second lands — discharges AC2, AC3\n- [ ] S3 — the third, not yet designed — unspecified\n\n## Notes & decisions\n\n- an old note\n\n## QA evidence\n\nold evidence\n' > "$(BL)/items/0003-three.md"
  d="$("$(BL)/next" --ac-digest 0003)"
  awk -v l="$d" 'NR > 1 && /^---$/ && !s { print l; s = 1 } { print }' "$(BL)/items/0003-three.md" > "$FIX/t" && cat "$FIX/t" > "$(BL)/items/0003-three.md"
  git -C "$FIX/repo" add -A
  git -C "$FIX/repo" commit -q -m "sliced fixture"
}
entries() { "$(BL)/next" --ac-digest "$1" | sed 's/^ac_digest: *//'; }
pick() { printf '%s\n' $1 | awk -F= -v want=" $2 " 'index(want, " " $1 " ")' | tr '\n' ' '; }
# /dev/null when absent: an awk given no file name reads stdin, and a refused split mints no child.
child() { c="$(ls "$(BL)/items/$1-"*.md 2>/dev/null | head -1)"; printf '%s' "${c:-/dev/null}"; }

echo
echo "0243 AC4 — capture --split mints one child per slice, each AC in one child with its digest, in one commit"
split_fresh
pre="$(entries 0003)"
before="$(commits)"
run --split 0003
assert_eq "exits 0" "$RC" 0
assert_eq "makes exactly one commit" "$(commits)" "$((before + 1))"
assert_eq "children 0008, 0009 and 0010 are on disk" "$(ls "$(BL)/items" | sed -n 's/^\(00[01][0-9]\)-.*/\1/p' | LC_ALL=C sort | tr '\n' ' ')" "0001 0003 0007 0008 0009 0010 "
assert_eq "the commit carries the three children, the outcome, config.yml and DONE.md (the row already read develop/ready)" \
  "$(git -C "$FIX/repo" show --name-only --format= HEAD | sed 's|^.tickets/||; s|^\(items/[0-9]*\)-.*|\1|' | LC_ALL=C sort | tr '\n' ' ')" \
  "DONE.md config.yml items/0003 items/0008 items/0009 items/0010 "
assert_eq "S1's child carries AC1 with its pre-split digest" "$(entries 0008) " "$(pick "$pre" AC1)"
assert_eq "S2's child carries AC2 and AC3 with their pre-split digests" "$(entries 0009) " "$(pick "$pre" 'AC2 AC3')"
assert_eq "the unspecified slice's child carries no AC" "$(entries 0010)" ""
for c in 0008 0009 0010; do
  st="$("$(BL)/next" --ac-digest "$c" --check 2>&1 || true)"
  case "$c" in 0010) want="absent" ;; *) want="matches" ;; esac
  assert_contains "$c's stamp checks ($want)" "$st" "$want"
done
n1="$(cat "$(BL)/items/0003-"*.md "$(BL)/items/00"[01][0-9]-*.md 2>/dev/null | grep -c '^- \[[ xX]\] AC1 — first holds' || true)"
n2="$(cat "$(BL)/items/0003-"*.md "$(BL)/items/00"[01][0-9]-*.md 2>/dev/null | grep -c '^- \[ \] AC2 — second holds' || true)"
assert_eq "AC1 sits in exactly one item file" "$n1" 1
assert_eq "AC2 sits in exactly one item file" "$n2" 1
assert_contains "AC2's indented Red: line moved with it" "$(cat "$(child 0009)")" "  Red: second fails."
assert_eq "the children are done, at develop ready, and at design ready, in that order" \
  "$(for c in 0008 0009 0010; do printf '%s/%s ' "$(awk '/^next:/{sub(/^next: */,"");print;exit}' "$(child $c)")" "$(awk '/^status:/{print $2;exit}' "$(child $c)")"; done)" \
  "/done develop/ready design/ready "
assert_eq "the outcome's Progress lists them in FR13's form" \
  "$(awk '/^## Progress/{p=1;next} /^## /{p=0} p && /^- \[/' "$(BL)/items/0003-three.md")" \
  "- [x] S1 — 0008 — the first lands
- [ ] S2 — 0009 — the second lands
- [ ] S3 — 0010 — the third, not yet designed"
e="$(cat "$(BL)/items/0003-three.md")"
assert_contains "the outcome is active" "$e" "status: active"
assert_contains "with an empty next:" "$e" "
next:
"
assert_contains "and an empty ac_digest:" "$e" "
ac_digest:
"
assert_not_contains "and holds no criterion" "$e" "- [ ] AC"
assert_contains "FR2 (cited by two children) stays in the outcome" "$e" "- FR2 — the shared thing"
assert_contains "FR3 (cited by none) stays in the outcome" "$e" "- FR3 — the uncited thing"
assert_not_contains "FR1 left the outcome" "$e" "- FR1 — the first"
assert_contains "FR1 moved to the child whose AC cites it" "$(cat "$(child 0008)")" "- FR1 — the first
  thing"
assert_contains "the outcome keeps its notes" "$e" "- an old note"
assert_contains "and its QA evidence" "$e" "old evidence"
assert_contains "each child names its parent" "$(cat "$(child 0010)")" 'parent: "0003"'
assert_contains "and its notes open with the split" "$(cat "$(child 0009)")" "## Notes & decisions

- Split from 0003 on "
assert_contains "the ticked slice's child has a DONE.md row" "$(cat "$(BL)/DONE.md")" "| 0008 | the first lands |"
assert_contains "the outcome's row shows its first open child" "$(cat "$(BL)/QUEUE.md")" "| 0003 | Three | develop | ready |"
assert_eq "next_id follows the minted children" "$(grep '^next_id:' "$(BL)/config.yml")" "next_id: 11"
assert_eq "QUEUE.md gains no row for a child" "$(data_ids)" "0001 0003 "
tk="$(cd "$FIX/repo" && ./.tickets/next design 2>&1 || true)"
assert_contains "./next design now takes the outcome through its child 0010" "$tk" "TAKE      0010"
dr="$(cd "$FIX/repo" && ./.tickets/next --drift 2>&1 || true)"
assert_not_contains "--drift reports nothing about the split family" "$dr" "000"
assert_eq "prints the outcome's id last" "$(printf '%s\n' "$OUT" | tail -1)" "0003"
fp="$(fingerprint)"; before="$(commits)"
run --split 0003
assert_nonzero "a second split is refused" "$RC" "$ERR"
assert_contains "naming that it is split" "$ERR" "already name child ids"
assert_eq "changing nothing" "$(fingerprint)" "$fp"

split_fresh
sed -i.bak 's/^- \[ \] S2 — /- [x] S2 — /' "$(BL)/items/0003-three.md" && rm -f "$(BL)/items/0003-three.md.bak"; git -C "$FIX/repo" commit -q -am "S2 ticked"
run --split 0003
assert_eq "with S1 and S2 ticked, the split exits 0" "$RC" 0
assert_contains "and the outcome's row takes its first open child's design/ready (FR15)" "$(cat "$(BL)/QUEUE.md")" "| 0003 | Three | design | ready |"
assert_contains "in the same commit" "$(git -C "$FIX/repo" show --name-only --format= HEAD)" ".tickets/QUEUE.md"
assert_eq "and both ticked slices have DONE.md rows" "$(grep -c '^| 000[89] |' "$(BL)/DONE.md")" 2

split_fresh
printf -- '---\nid: "0019"\ntitle: Nineteen\nnext:\nstatus: done\n---\n' > "$(BL)/items/0019-nineteen.md"
git -C "$FIX/repo" add -A; git -C "$FIX/repo" commit -q -m "0019 on disk"
run --split 0003
assert_eq "with 0019 the highest id on disk (no octal reading), the split exits 0" "$RC" 0
assert_eq "and mints 0020, 0021 and 0022" "$(ls "$(BL)/items" | sed -n 's/^\(002[0-9]\)-.*/\1/p' | tr '\n' ' ')" "0020 0021 0022 "

split_fresh
awk '/^## Progress/{print; print ""; print "- [ ] S1 — a decision — unspecified"; print "- [ ] S2 — another — unspecified"; skip=1; next} /^## /{skip=0} !skip' "$(BL)/items/0003-three.md" |
  awk '/^## Acceptance criteria/{print; print ""; print "None yet."; skip=1; next} /^## /{skip=0} !skip' | sed 's/^ac_digest:.*/ac_digest:/' > "$FIX/t" && cat "$FIX/t" > "$(BL)/items/0003-three.md"
git -C "$FIX/repo" commit -q -am "no criteria yet"
run --split 0003
assert_eq "an item with no criteria and only unspecified slices splits (exit 0)" "$RC" 0
assert_eq "into two children at design" "$(grep -l '^next: design' "$(BL)/items/000"[89]-*.md 2>/dev/null | wc -l | tr -d ' ')" 2

echo
echo "0243 AC14 — capture --split refuses, names the cause, and leaves tree and history unchanged"
split_refuses() { # split_refuses <label> <needle> [env...] — run the split on the committed fixture
  label="$1"; needle="$2"; shift 2
  fp="$(fingerprint)"; head_before="$(git -C "$FIX/repo" rev-parse HEAD)"
  if (cd "$FIX/repo" && env "$@" ./.tickets/capture --split 0003 >"$FIX/out" 2>"$FIX/err"); then RC=0; else RC=$?; fi
  ERR="$(cat "$FIX/err")"
  assert_nonzero "$label: exits non-zero" "$RC" "$ERR"
  assert_contains "$label: names the cause" "$ERR" "$needle"
  assert_eq "$label: the tree is unchanged" "$(fingerprint)" "$fp"
  assert_eq "$label: the history is unchanged" "$(git -C "$FIX/repo" rev-parse HEAD)" "$head_before"
}
recommit() { git -C "$FIX/repo" commit -q -am "$1"; }
split_fresh
sed -i.bak 's/^claimed_by:$/claimed_by: ab12/' "$(BL)/items/0003-three.md" && rm -f "$(BL)/items/0003-three.md.bak"; recommit held
split_refuses "the item claimed" "claimed by [ab12]"
split_fresh
sed -i.bak 's/second holds, per FR2/second holds, edited/' "$(BL)/items/0003-three.md" && rm -f "$(BL)/items/0003-three.md.bak"; recommit edited
split_refuses "ac_digest not matching" "./next --ac-digest 0003 --check fails"
split_fresh
sed -i.bak 's/discharges AC2, AC3$/discharges AC2/' "$(BL)/items/0003-three.md" && rm -f "$(BL)/items/0003-three.md.bak"; recommit unplaced
split_refuses "a stamped AC on no slice line" "AC3 is on no slice line"
split_fresh
sed -i.bak 's/discharges AC1$/discharges AC1, AC3/' "$(BL)/items/0003-three.md" && rm -f "$(BL)/items/0003-three.md.bak"; recommit twice
split_refuses "a stamped AC on two slice lines" "AC3 is on S1 S2"
split_fresh
mkdir "$(BL)/.lock"; printf 'claim 0001\n' > "$(BL)/.lock/held-by"
split_refuses "the backlog lock held" "backlog is locked by" BACKLOG_LOCK_TRIES=1
rm -rf "$(BL)/.lock"
split_fresh
sed -i.bak 's/^status: ready$/status: done/' "$(BL)/items/0003-three.md" && rm -f "$(BL)/items/0003-three.md.bak"; recommit closed
split_refuses "a closed sliced item" "never split"
split_fresh
sed -i.bak 's/^parent:$/parent: "0001"/' "$(BL)/items/0003-three.md" && rm -f "$(BL)/items/0003-three.md.bak"; recommit child
split_refuses "an item that is itself a slice" "two levels"

# --- 0256 S1: --split on a child yields siblings under the same parent ---------------------------
# Epic 0010 (ranked) lists children 0011 and 0012; 0011 holds two slice lines, S1 (AC1, citing FR1)
# and S2 (AC2, citing FR2), a stamp, and a relates: it already had.
child_fresh() {
  epic_fresh
  printf -- '---\nid: "0011"\ntitle: Slice one\ntype: feature\nnext: develop\nstatus: ready\nqa_level: unit\nclose_by: verify\nparent: "0010"\nblocked_by: []\nrelates: ["0099"]\nclaimed_by:\n---\n\n## Functional requirements\n\n- FR1 — the first, kept\n- FR2 — the second, moved\n\n## Acceptance criteria\n\n- [ ] AC1 — first holds, per FR1\n- [ ] AC2 — second holds, per FR2\n\n  Red: second fails.\n\n## Progress\n\n- [ ] S1 — the first piece — discharges AC1\n- [ ] S2 — the second piece — discharges AC2\n\n## Notes & decisions\n\n- an old note\n' > "$(BL)/items/0011-slice-one.md"
  d="$("$(BL)/next" --ac-digest 0011)"
  awk -v l="$d" 'NR > 1 && /^---$/ && !s { print l; s = 1 } { print }' "$(BL)/items/0011-slice-one.md" > "$FIX/t" && cat "$FIX/t" > "$(BL)/items/0011-slice-one.md"
  git -C "$FIX/repo" add -A && git -C "$FIX/repo" commit -q -m "sliced child"
}
child_refuses() { # child_refuses <label> <needle> — --split 0011 on the committed fixture
  fp="$(fingerprint)"; head_before="$(git -C "$FIX/repo" rev-parse HEAD)"
  run --split 0011
  assert_nonzero "$1: exits non-zero" "$RC" "$ERR"
  assert_contains "$1: names the cause" "$ERR" "$2"
  assert_eq "$1: the tree is unchanged" "$(fingerprint)" "$fp"
  assert_eq "$1: git status --porcelain is empty" "$(git -C "$FIX/repo" status --porcelain)" ""
  assert_eq "$1: the history is unchanged" "$(git -C "$FIX/repo" rev-parse HEAD)" "$head_before"
}

echo
echo "0256 AC1 — --split on a child keeps it and mints a sibling under the same parent"
child_fresh
pre="$(entries 0011)"
before="$(commits)"
run --split 0011
assert_eq "exits 0" "$RC" 0
assert_eq "makes exactly one commit" "$(commits)" "$((before + 1))"
c="$(cat "$(child 0011)")"; s="$(cat "$(child 0013)")"
assert_contains "0011 still exists with parent: \"0010\"" "$c" 'parent: "0010"'
assert_contains "0011 holds AC1" "$c" "- [ ] AC1 — first holds"
assert_not_contains "0011 no longer holds AC2" "$c" "AC2 —"
assert_contains "the new item 0013 holds AC2" "$s" "- [ ] AC2 — second holds, per FR2"
assert_contains "with its indented Red: line" "$s" "  Red: second fails."
assert_contains "the new item's parent is 0010" "$s" 'parent: "0010"'
assert_not_contains "and not 0011" "$s" 'parent: "0011"'
assert_contains "FR2 (cited only by the sibling's AC) moved to it" "$s" "- FR2 — the second, moved"
assert_contains "FR1 stays in the child" "$c" "- FR1 — the first, kept"
assert_not_contains "and FR2 left it" "$c" "- FR2 —"
assert_eq "the commit carries the child, the sibling, the parent and config.yml" \
  "$(git -C "$FIX/repo" show --name-only --format= HEAD | sed 's|^.tickets/||; s|^\(items/[0-9]*\)-.*|\1|' | LC_ALL=C sort | tr '\n' ' ')" \
  "config.yml items/0010 items/0011 items/0013 "
assert_eq "next_id follows the minted sibling" "$(grep '^next_id:' "$(BL)/config.yml")" "next_id: 14"
assert_eq "QUEUE.md gains no row" "$(data_ids)" "0001 0003 0010 "
assert_eq "and the tree is clean" "$(git -C "$FIX/repo" status --porcelain)" ""

echo
echo "0256 AC2 — the sibling's line goes directly after the child's, and later unticked lines renumber"
assert_eq "0010's Progress reads S1 — 0011, S2 — 0013, S3 — 0012" \
  "$(awk '/^## Progress/{p=1;next} /^## /{p=0} p && /^- \[/' "$(BL)/items/0010-outcome.md")" \
  "- [ ] S1 — 0011 — first
- [ ] S2 — 0013 — the second piece
- [ ] S3 — 0012 — second"

echo
echo "0256 AC3 — every AC keeps its number and its pre-split digest"
assert_eq "0011 prints the AC1 it printed before" "$(entries 0011) " "$(pick "$pre" AC1)"
assert_eq "0013 prints the AC2 0011 printed before" "$(entries 0013) " "$(pick "$pre" AC2)"
for i in 0011 0013; do
  assert_contains "$i's --check passes" "$("$(BL)/next" --ac-digest "$i" --check 2>&1 || true)" "matches"
done

echo
echo "0256 AC4 (FR3, FR4) — the pieces name each other, the child drops Progress, both note the split"
assert_contains "0011's relates: keeps 0099 and names 0013" "$c" 'relates: ["0099", "0013"]'
assert_contains "0013's relates: names 0011" "$s" 'relates: ["0011"]'
assert_not_contains "0011 has no ## Progress section" "$c" "## Progress"
assert_contains "0011 keeps its old notes" "$c" "- an old note"
assert_contains "0011's notes name the split" "$c" "S1 stayed in 0011, S2 became 0013. The notes above are from before the split"
assert_contains "0013's notes name the split" "$s" "split from 0011 (\`./capture --split 0011\`): S1 stayed in 0011, S2 became 0013"
dr="$(cd "$FIX/repo" && ./.tickets/next --drift 2>&1 || true)"
assert_not_contains "--drift reports nothing about the family" "$dr" "001"

echo
echo "0256 AC5 — a claimed child is refused, changing nothing"
child_fresh
sed -i.bak 's/^claimed_by:$/claimed_by: ab12/' "$(BL)/items/0011-slice-one.md" && rm -f "$(BL)/items/0011-slice-one.md.bak"; recommit held
child_refuses "the child claimed" "claimed by [ab12]"
child_fresh
sed -i.bak 's/^claimed_by:$/claimed_by: cd34/' "$(BL)/items/0010-outcome.md" && rm -f "$(BL)/items/0010-outcome.md.bak"; recommit "parent held"
child_refuses "the parent claimed" "its parent 0010 is claimed by [cd34]"

echo
echo "0256 AC6 — a child with a single unticked slice line is refused, naming the count"
child_fresh
sed -i.bak 's/^- \[ \] S1 — the first piece/- [x] S1 — the first piece/' "$(BL)/items/0011-slice-one.md" && rm -f "$(BL)/items/0011-slice-one.md.bak"; recommit "S1 ticked"
child_refuses "one unticked slice" "it has 1 unticked slice line"
child_fresh
awk '!/^\| 0010 /' "$(BL)/QUEUE.md" > "$FIX/t" && cat "$FIX/t" > "$(BL)/QUEUE.md"; recommit "rowless parent"
child_refuses "a parent with no QUEUE.md row" "its parent 0010 has no QUEUE.md row"

# --- 0256 S2: a rowless legacy parent is converted, not left unreachable ----------------------------
# 0128's shape on 2026-11-29: legacy parent 0020 with no row and no Progress, closed child 0021,
# withdrawn child 0022, and open child 0023 ranked between 0001 and 0003 with two slice lines.
legacy_fresh() {
  fresh
  awk '{ print } /^\| 0001 /{ print "| 0023 | Ranked child | develop | ready | 0020 |" }' "$(BL)/QUEUE.md" > "$FIX/t" && cat "$FIX/t" > "$(BL)/QUEUE.md"
  printf -- '---\nid: "0020"\ntitle: Legacy parent\ntype: feature\nnext:\nstatus: active\nparent:\nblocked_by: []\nclaimed_by:\n---\n\n## Outcome\n\nThe old shape.\n\n## Notes & decisions\n\n- legacy\n' > "$(BL)/items/0020-legacy-parent.md"
  item_md 0021 "Closed child" "" done | sed 's/^parent:$/parent: "0020"/' > "$(BL)/items/0021-closed-child.md"
  item_md 0022 "Withdrawn child" "" withdrawn | sed 's/^parent:$/parent: "0020"/' > "$(BL)/items/0022-withdrawn-child.md"
  printf -- '---\nid: "0023"\ntitle: Ranked child\ntype: feature\nnext: develop\nstatus: ready\nqa_level: unit\nclose_by: verify\nparent: "0020"\nblocked_by: []\nclaimed_by:\n---\n\n## Acceptance criteria\n\n- [ ] AC1 — one\n- [ ] AC2 — two\n\n## Progress\n\n- [ ] S1 — piece one — discharges AC1\n- [ ] S2 — piece two — discharges AC2\n\n## Notes & decisions\n' > "$(BL)/items/0023-ranked-child.md"
  d="$("$(BL)/next" --ac-digest 0023)"
  awk -v l="$d" 'NR > 1 && /^---$/ && !s { print l; s = 1 } { print }' "$(BL)/items/0023-ranked-child.md" > "$FIX/t" && cat "$FIX/t" > "$(BL)/items/0023-ranked-child.md"
  git -C "$FIX/repo" add -A && git -C "$FIX/repo" commit -q -m "legacy parent"
}

echo
echo "0256 AC7 — --split on a ranked child of a rowless legacy parent converts the parent in the same commit"
legacy_fresh
closed_before="$(cksum "$(BL)/items/0021-closed-child.md" "$(BL)/items/0022-withdrawn-child.md")"
before="$(commits)"
run --split 0023
assert_eq "exits 0" "$RC" 0
assert_eq "in one commit" "$(commits)" "$((before + 1))"
assert_eq "QUEUE.md holds 0020 where 0023's row was, and no 0023 row" "$(data_ids)" "0001 0020 0003 "
assert_contains "the parent's row shows its first open slice's stage" "$(cat "$(BL)/QUEUE.md")" "| 0020 | Legacy parent | develop | ready |"
assert_eq "0020's Progress lists 0021 and 0022 ticked, then 0023 and its new sibling" \
  "$(awk '/^## Progress/{p=1;next} /^## /{p=0} p && /^- \[/' "$(BL)/items/0020-legacy-parent.md")" \
  "- [x] S1 — 0021 — Closed child
- [x] S2 — 0022 — Withdrawn child
- [ ] S3 — 0023 — Ranked child
- [ ] S4 — 0024 — piece two"
assert_contains "the commit carries QUEUE.md" "$(git -C "$FIX/repo" show --name-only --format= HEAD)" ".tickets/QUEUE.md"
dr="$(cd "$FIX/repo" && ./.tickets/next --drift 2>&1 || true)"
assert_not_contains "./next --drift prints no 'does not list it' line" "$dr" "does not list it"
assert_eq "the tree is clean" "$(git -C "$FIX/repo" status --porcelain)" ""
awk '!/^\| 0001 /' "$(BL)/QUEUE.md" > "$FIX/t" && cat "$FIX/t" > "$(BL)/QUEUE.md"
tk="$(cd "$FIX/repo" && ./.tickets/next develop 2>&1 || true)"
assert_contains "with the row above it gone, ./next develop reaches 0023 through its parent's row" "$tk" "TAKE      0023"
git -C "$FIX/repo" checkout -q -- .tickets/QUEUE.md

echo
echo "0256 AC8 — the closed children's files are byte-identical"
assert_eq "0021 and 0022 unchanged" "$(cksum "$(BL)/items/0021-closed-child.md" "$(BL)/items/0022-withdrawn-child.md")" "$closed_before"

echo
echo "0256 AC9 (FR7) — a second open child with its own row makes the conversion refuse"
legacy_fresh
item_md 0024 "Other ranked child" develop ready | sed 's/^parent:$/parent: "0020"/' > "$(BL)/items/0024-other-ranked-child.md"
printf '| 0024 | Other ranked child | develop | ready | 0020 |\n' >> "$(BL)/QUEUE.md"
git -C "$FIX/repo" add -A && git -C "$FIX/repo" commit -q -m "second ranked child"
fp="$(fingerprint)"; head_before="$(git -C "$FIX/repo" rev-parse HEAD)"
run --split 0023
assert_nonzero "exits non-zero" "$RC" "$ERR"
assert_contains "naming 0024" "$ERR" "open child(ren) 0024 hold QUEUE.md rows"
assert_eq "changing nothing" "$(fingerprint)" "$fp"
assert_eq "and committing nothing" "$(git -C "$FIX/repo" rev-parse HEAD)" "$head_before"

echo
echo "0256 AC10 — a slice draft naming a rowless parent no child of which has a row asks for a position"
fresh
printf -- '---\nid: "0030"\ntitle: Unranked parent\nnext:\nstatus: active\nparent:\nclaimed_by:\n---\n\n## Outcome\n\nOld.\n' > "$(BL)/items/0030-unranked-parent.md"
item_md 0031 "Closed under it" "" done | sed 's/^parent:$/parent: "0030"/' > "$(BL)/items/0031-closed-under-it.md"
git -C "$FIX/repo" add -A && git -C "$FIX/repo" commit -q -m "unranked parent"
item_md NNNN "New slice" develop ready | sed 's/^parent:$/parent: "0030"/' > "$FIX/draft"
fp="$(fingerprint)"; before="$(commits)"
run "$FIX/draft"
assert_nonzero "exits non-zero" "$RC" "$ERR"
assert_contains "asking for a position" "$ERR" "give 0030 a position"
assert_not_contains "no Progress line is written" "$(cat "$(BL)/items/0030-unranked-parent.md")" "## Progress"
assert_eq "changing nothing" "$(fingerprint)" "$fp"
assert_eq "and committing nothing" "$(commits)" "$before"

echo
echo "0256 FR6 — a slice draft naming a rowless parent whose closed child holds a row converts it"
fresh
printf -- '---\nid: "0030"\ntitle: Unranked parent\nnext:\nstatus: active\nparent:\nclaimed_by:\n---\n\n## Outcome\n\nOld.\n' > "$(BL)/items/0030-unranked-parent.md"
item_md 0031 "Closed under it" "" done | sed 's/^parent:$/parent: "0030"/' > "$(BL)/items/0031-closed-under-it.md"
printf '| 0031 | Closed under it |  | done | 0030 |\n' >> "$(BL)/QUEUE.md"
git -C "$FIX/repo" add -A && git -C "$FIX/repo" commit -q -m "unranked parent, stale row"
item_md NNNN "New slice" develop ready | sed 's/^parent:$/parent: "0030"/' > "$FIX/draft"
run "$FIX/draft"
assert_eq "captures" "$RC" 0
assert_eq "0030 takes 0031's row" "$(data_ids)" "0001 0003 0030 "
assert_contains "showing the new slice's stage" "$(cat "$(BL)/QUEUE.md")" "| 0030 | Unranked parent | develop | ready |"
assert_eq "its Progress lists the closed child ticked, then the new slice" \
  "$(awk '/^## Progress/{p=1;next} /^## /{p=0} p && /^- \[/' "$(BL)/items/0030-unranked-parent.md")" \
  "- [x] S1 — 0031 — Closed under it
- [ ] S2 — 0032 — New slice"

# --- 0138: --park and --promote -------------------------------------------------------------------
# idea [<sed expression>]: a parkable draft at $FIX/idea.md, as copied from the item template with its
# unwritten fields blanked, comments and all, then altered by the expression.
idea() {
  printf -- '---\nid: "NNNN"\ntitle: Sort the list by colour\ntype:\nnext: queue  # unspecified\nstatus: ready\nqa_level:\nclose_by:\nqa_manual:\nsize:\ncreated: 2026-12-01\nsource: user\nparent:\nblocked_by: []\nrelates: []\n# the files it is predicted to reach\nexpects:\nclaimed_by:\nclaimed_at:\ntouches:\nac_digest:\n---\n\n## Problem\n\nThe list is hard to scan.\n\n## Notes & decisions\n' |
    sed "${1:-}" > "$FIX/idea.md"
}
# fm_of <file> <key>: the raw text after the key, comment stripped.
fm_of() { awk -v k="$2" 'NR > 1 && /^---$/ { exit } index($0, k ":") == 1 { v = substr($0, length(k) + 2); sub(/[ \t]+#.*$/, "", v); sub(/^[ \t]+/, "", v); print v; exit }' "$1"; }

echo
echo "0138 AC1 — --park writes a rowless item and nothing else"
fresh
idea
q_before="$(cksum < "$(BL)/QUEUE.md")"; r_before="$(cksum < "$(BL)/RANKING.md")"; before="$(commits)"
run --park "$FIX/idea.md"
assert_eq "exits 0" "$RC" 0
assert_eq "writes items/0008-<slug>.md" "$(ls "$(BL)/items" | grep '^0008-' || true)" "0008-sort-the-list-by-colour.md"
parked="$(BL)/items/0008-sort-the-list-by-colour.md"
[ -f "$parked" ] || parked=/dev/null
for want in 'id="0008"' 'title=Sort the list by colour' 'next=queue' 'status=ready' 'created=2026-12-01' 'source=user'; do
  assert_eq "sets ${want%%=*}:" "$(fm_of "$parked" "${want%%=*}")" "${want#*=}"
done
for key in type qa_level close_by qa_manual size parent blocked_by relates expects claimed_by claimed_at touches; do
  assert_eq "leaves $key: blank, and present for the stages that fill it" \
    "$(grep -c "^$key:" "$parked")$(fm_of "$parked" "$key" | tr -d '[] ')" "1"
done
assert_not_contains "writes no ac_digest:" "$(cat "$parked")" "ac_digest:"
assert_contains "keeps the Problem as written" "$(cat "$parked")" "The list is hard to scan."
assert_eq "corrects next_id" "$(grep '^next_id:' "$(BL)/config.yml")" "next_id: 9"
assert_eq "QUEUE.md is byte-identical" "$(cksum < "$(BL)/QUEUE.md")" "$q_before"
assert_eq "RANKING.md is byte-identical" "$(cksum < "$(BL)/RANKING.md")" "$r_before"
assert_eq "one commit" "$(commits)" "$((before + 1))"
assert_eq "naming only config.yml and the item" \
  "$(git -C "$FIX/repo" show --name-only --format= HEAD | LC_ALL=C sort | tr '\n' ' ')" \
  ".tickets/config.yml .tickets/items/0008-sort-the-list-by-colour.md "
assert_eq "the tree is clean and no lock is left" "$(git -C "$FIX/repo" status --porcelain)$(ls -d "$(BL)/.lock" 2>/dev/null || true)" ""
assert_eq "prints the id last" "$(printf '%s\n' "$OUT" | tail -1)" "0008"
assert_eq "and --drift finds nothing wrong with it" "$("$(BL)/next" --drift 2>&1 | grep -c 0008 || true)" 0

echo "0138 FR6 — a draft holding only the subset parks too, its date and source supplied"
fresh
printf -- '---\ntitle: A thought\nnext: queue\nstatus: ready\n---\n\n## Problem\n\nSomething is off.\n' > "$FIX/idea.md"
run --park "$FIX/idea.md"
assert_eq "exits 0" "$RC" 0
parked="$(ls "$(BL)"/items/0008-*.md 2>/dev/null || echo /dev/null)"
assert_eq "created: is today" "$(fm_of "$parked" created)" "$(date -u +%Y-%m-%d)"
assert_eq "source: is the reporter" "$(fm_of "$parked" source)" "user"
assert_eq "and the claim fields a later stage needs are there" "$(grep -cE '^(claimed_by|claimed_at|touches):$' "$parked")" 3

echo "0138 AC2 — --park refuses, by cause, and changes nothing"
fresh
fp="$(fingerprint)"; before="$(commits)"
# park_refused <label> <what stderr names> <sed expression>
park_refused() {
  idea "$3"
  run --park "$FIX/idea.md"
  assert_nonzero "$1: exits non-zero" "$RC" "$OUT"
  assert_contains "$1: names the cause" "$ERR" "$2"
  assert_eq "$1: the backlog is byte-identical and unlocked" "$(fingerprint)|$(commits)" "$fp|$before"
}
park_refused "an AC line" "an acceptance criterion" 's/^## Notes.*/## Acceptance criteria\
\
- [ ] AC1 — it sorts/'
park_refused "a ticked AC line" "an acceptance criterion" 's/^## Notes.*/- [x] AC1 — it sorts/'
park_refused "a parent" "a slice of an outcome is captured, not parked" 's/^parent:/parent: "0001"/'
park_refused "next: develop" "next: is 'develop'" 's/^next: .*/next: develop/'
park_refused "no next:" "next: is ''" 's/^next: .*/next:/'
park_refused "status: waiting" "status: is 'waiting'" 's/^status: .*/status: waiting/'
park_refused "a size" "size:" 's/^size:/size: m/'
park_refused "a key the template lacks" "x_record:" 's/^size:/x_record: n\/a/'
park_refused "an inline list" "relates:" 's/^relates: .*/relates: ["0001"]/'
park_refused "a block list" "expects:" 's/^expects:/expects:\
  - a\/file.md/'
park_refused "an empty Problem" "## Problem" 's/^The list is hard.*//'
park_refused "no Problem section" "## Problem" 's/^## Problem/## Background/'
park_refused "no title" "title:" 's/^title: .*/title:/'
run --park
assert_eq "--park with no draft is a usage error" "$RC" 2
idea; run --park "$FIX/idea.md" top
assert_eq "and so is a position: a parked idea has no rank" "$RC" 2
assert_eq "neither changes anything" "$(fingerprint)|$(commits)" "$fp|$before"

echo "0138 FR6 — --park carries nobody else's uncommitted next_id, and waits for no other file"
fresh; idea
printf 'theirs\n' >> "$(BL)/config.yml"
fp="$(fingerprint)"
run --park "$FIX/idea.md"
assert_nonzero "config.yml uncommitted: refused" "$RC" "$OUT"
assert_contains "by name" "$ERR" "config.yml"
assert_eq "and changes nothing" "$(fingerprint)" "$fp"

# specified: 0008 parked, then given criteria and a stage's fields by a queue session, uncommitted.
specified() {
  fresh; idea
  run --park "$FIX/idea.md"
  parked="$(ls "$(BL)"/items/0008-*.md 2>/dev/null || echo "$FIX/none")"
  [ -f "$parked" ] || idea
  sed 's/^size:.*/size: s/; s/^## Notes.*/## Acceptance criteria\
\
- [ ] AC1 — it sorts\
- [ ] AC2 — it stays sorted\
\
&/' "$parked" > "$FIX/t" 2>/dev/null && cat "$FIX/t" > "$parked"
  printf 'above 0001 because it is quick\n' > "$FIX/rank.txt"
}

echo
echo "0138 AC3 — --promote gives a specified parked item its row, stamp and reasoning in one commit"
specified
before="$(commits)"
run --promote 0008 top --ranking "$FIX/rank.txt"
assert_eq "exits 0" "$RC" 0
assert_eq "its row is first" "$(data_ids)" "0008 0001 0003 "
assert_eq "showing the item's own stage and status" "$(grep '^| 0008 ' "$(BL)/QUEUE.md" || true)" "| 0008 | Sort the list by colour | queue | ready |  |"
assert_eq "ac_digest: is ./next --ac-digest's" "$(grep '^ac_digest:' "$parked" || true)" "$("$(BL)/next" --ac-digest 0008)"
assert_contains "over both criteria" "$(grep '^ac_digest:' "$parked" || true)" "AC2="
assert_eq "RANKING.md ends with the reasoning" "$(tail -1 "$(BL)/RANKING.md")" "above 0001 because it is quick"
assert_eq "one commit" "$(commits)" "$((before + 1))"
assert_eq "holding the item, the queue and the ranking" \
  "$(git -C "$FIX/repo" show --name-only --format= HEAD | LC_ALL=C sort | tr '\n' ' ')" \
  ".tickets/QUEUE.md .tickets/RANKING.md .tickets/items/0008-sort-the-list-by-colour.md "
assert_eq "the session's edits to the item went with it" "$(git -C "$FIX/repo" status --porcelain)" ""
assert_eq "next_id is untouched" "$(grep '^next_id:' "$(BL)/config.yml")" "next_id: 9"
assert_eq "and --drift is clean" "$("$(BL)/next" --drift 2>&1)" "no drift: every row agrees with its blocked_by and with its item"
specified
run --promote 0008 below:0001
assert_eq "below:0001, without --ranking, lands under 0001" "$RC $(data_ids)" "0 0001 0008 0003 "

echo "0138 AC4 — --promote refuses, by cause, and changes nothing"
# promote_refused <label> <what stderr names> <id> <position>, over the fixture as it stands
promote_refused() {
  fp="$(fingerprint)"; before="$(commits)"
  run --promote "$3" "$4"
  assert_nonzero "$1: exits non-zero" "$RC" "$OUT"
  assert_contains "$1: names the cause" "$ERR" "$2"
  assert_eq "$1: the backlog is byte-identical and unlocked" "$(fingerprint)|$(commits)" "$fp|$before"
}
# alter <sed expression>: over the parked item
alter() { sed "$1" "$parked" > "$FIX/t" && cat "$FIX/t" > "$parked"; }
specified; promote_refused "an id with a row" "already has a row" 0001 top
specified; alter 's/^parent:.*/parent: "0001"/'; promote_refused "a parent" "parent:" 0008 top
specified; alter '/^- \[ \] AC/d'; promote_refused "no AC1" "no '- [ ] AC1 —' line" 0008 top
specified; alter 's/^claimed_by:.*/claimed_by: ab12/'; promote_refused "a claimed item" "claimed by [ab12]" 0008 top
specified; alter 's/^next:.*/next: develop/'; promote_refused "next: develop" "next: is 'develop'" 0008 top
specified; promote_refused "an id with no item" "no item file" 0099 top
specified; promote_refused "an anchor that is no row" "names no row" 0008 above:0099
specified; promote_refused "a position it cannot parse" "is not a position" 0008 middle
specified; printf '| 0099 | theirs | develop | ready |  |\n' >> "$(BL)/QUEUE.md"
promote_refused "QUEUE.md uncommitted" "QUEUE.md" 0008 top
run --promote 0008
assert_eq "no position is a usage error, never a default" "$RC" 2
run --help
assert_contains "--help documents --park" "$OUT" "capture --park <draft>"
assert_contains "and --promote" "$OUT" "capture --promote <id> <top|above:<row-id>|below:<row-id>> [--ranking <file>]"

echo
echo "capture: $PASS passed, $FAIL failed"
TALLIED=1
[ "$FAIL" -eq 0 ]
