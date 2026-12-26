#!/bin/sh
# Behaviour test for skills/queue/sync-scripts and tools/superseded-scripts (0276): a re-sync copies
# only where every differing backlog script is a version this install is known to have replaced, and
# otherwise copies nothing. An older install once read a newer backlog as drift and downgraded it.
#
# Each case builds a scratch install (sync-scripts, its own templates/ and list) and a scratch
# project, so nothing depends on this repo's current template bytes. AC11 alone reads this repo.
#
# Usage:  tests/sync-scripts.test.sh
# Requires: sh, git.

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
SYNC="$ROOT/skills/queue/sync-scripts"
LISTER="$ROOT/tools/superseded-scripts"
WORK="$(mktemp -d)"
PASS=0
FAIL=0
trap 'announce_abort rm -rf "$WORK"' EXIT

OUT=""
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; printf '%s\n' "$OUT" | sed 's/^/         | /'; fi; }

export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid
export GIT_CONFIG_NOSYSTEM=1 HOME="$WORK/home"
mkdir -p "$HOME"
git config --global init.defaultBranch main
git config --global advice.detachedHead false
git config --global core.autocrlf false

OWNED="config.yml QUEUE.md DONE.md FINDINGS.md RANKING.md"
script() { printf '#!/bin/sh\necho %s\n' "$1"; }   # script <text> -> a script's bytes
blob_id() { git hash-object --stdin; }

N=0
# fixture -> I (install), P (project, on main, committed). The templates are claim, next, rank and
# item.md at "current"; the list holds each one's "old" version; the project matches the templates.
fixture() {
  N=$((N+1)); I="$WORK/i$N/skills/queue"; P="$WORK/p$N"; B="$P/.tickets"
  mkdir -p "$I/templates" "$B"
  cp "$SYNC" "$I/sync-scripts"
  for s in claim next rank; do
    script "current $s" > "$I/templates/$s"; chmod +x "$I/templates/$s"
    printf '%s %s\n' "$s" "$(script "old $s" | blob_id)"
  done > "$I/superseded-scripts.txt"
  printf 'current item\n' > "$I/templates/item.md"
  printf 'item.md %s\n' "$(printf 'old item\n' | blob_id)" >> "$I/superseded-scripts.txt"
  for f in $OWNED; do printf 'template %s\n' "$f" > "$I/templates/$f"; printf 'project %s\n' "$f" > "$B/$f"; done
  for s in claim next rank item.md; do cp -p "$I/templates/$s" "$B/$s"; done
  git init -q "$P"
  commit "backlog"
}
commit() { git -C "$P" add -A; git -C "$P" commit -qm "$1"; }
snapshot() { git -C "$P" rev-parse HEAD; (cd "$P" && find .tickets -type f | LC_ALL=C sort | xargs cksum); }
owned_sums() { (cd "$B" && cksum $OWNED); }
# run [args] -> OUT, RC; asserts after every case that no project-owned file moved (AC7).
run() {
  OWNED_BEFORE="$(owned_sums)"; BEFORE="$(snapshot)"
  OUT="$(cd "$P" && "$I/sync-scripts" "$@" 2>&1)" && RC=0 || RC=$?
  check "AC7 the project-owned files are byte-identical (case $N: sync-scripts $*)" '[ "$(owned_sums)" = "$OWNED_BEFORE" ]'
}
has() { printf '%s\n' "$OUT" | grep -q -- "$1"; }
unchanged() { [ "$(snapshot)" = "$BEFORE" ]; }
is_current() { cmp -s "$I/templates/$1" "$B/$1"; }
asked_and_copied_nothing() { # <label>
  check "$1: prints ASK, no REPAIR or APPLIED" 'has "^ASK " && ! has "^REPAIR \|^APPLIED "'
  check "$1: exits 0" '[ "$RC" -eq 0 ]'
  check "$1: HEAD and every backlog file unchanged" unchanged
}

echo "AC1 — scripts the install does not know are reported, never overwritten"
fixture
script "newer claim" > "$B/claim"; script "newer next" > "$B/next"; commit drift
run --apply
asked_and_copied_nothing "AC1"
check "AC1 ASK names claim and next" 'has "^ASK .*claim" && has "^ASK .*next"'
check "AC1 ASK does not name rank, which matches" '! has "^ASK .*rank"'
check "AC1 ASK gives both ways out" 'has "^ASK .*update the plugin.*restart" && has "^ASK .*git rm"'

echo "FR6 — the way out for a hand edit works: git rm the copy, commit, re-run"
git -C "$P" rm -q .tickets/claim .tickets/next; commit "drop the hand edits"
run --apply
check "FR6 both are restored from the templates" 'is_current claim && is_current next'

echo "AC2 — superseded and missing scripts are repaired, and only under --apply"
fixture
script "old claim" > "$B/claim"; chmod -x "$B/claim"; git -C "$P" rm -q .tickets/rank; commit drift
printf 'stray\n' > "$B/untracked.txt"
printf 'mine\n' >> "$B/config.yml"
run
check "AC2 without --apply prints REPAIR naming both" 'has "^REPAIR .*claim.*rank"'
check "AC2 without --apply changes nothing" unchanged
run --apply
check "AC2 both files equal the templates" 'is_current claim && is_current rank'
check "AC2 both are executable" '[ -x "$B/claim" ] && [ -x "$B/rank" ]'
check "AC2 prints APPLIED" 'has "^APPLIED re-copy claim rank"'
check "AC2 one new commit" '[ "$(git -C "$P" rev-list --count "$(printf "%s\n" "$BEFORE" | head -1)..HEAD")" -eq 1 ]'
check "AC2 the commit touches exactly those two paths" '[ "$(git -C "$P" show --name-only --format= HEAD | LC_ALL=C sort | tr "\n" " ")" = ".tickets/claim .tickets/rank " ]'
check "AC2 the project's own edits stay uncommitted" '[ "$(git -C "$P" status --porcelain | LC_ALL=C sort | tr "\n" " ")" = " M .tickets/config.yml ?? .tickets/untracked.txt " ]'

echo "AC2 — item.md is covered, and keeps the template's non-executable mode"
fixture
printf 'old item\n' > "$B/item.md"; commit drift
run --apply
check "AC2 item.md is replaced and not executable" 'is_current item.md && [ ! -x "$B/item.md" ]'

echo "AC3 — the decision is taken once for the whole set, never per file"
fixture
script "old claim" > "$B/claim"; script "newer next" > "$B/next"; git -C "$P" rm -q .tickets/rank; commit drift
run --apply
asked_and_copied_nothing "AC3"
check "AC3 ASK names the unrecognised script" 'has "^ASK .*next"'

echo "AC4 — a list that is absent, empty or for another name recognises nothing"
fixture
script "old claim" > "$B/claim"; commit drift
rm "$I/superseded-scripts.txt"
run --apply
asked_and_copied_nothing "AC4 absent list"
: > "$I/superseded-scripts.txt"
run --apply
asked_and_copied_nothing "AC4 empty list"
# Even a line-ending difference, which needs no list to recognise, waits for one (FR6).
script "current claim" | awk '{ printf "%s\r\n", $0 }' > "$B/claim"; commit crlf
run --apply
asked_and_copied_nothing "AC4 empty list, CRLF copy of the current template"
fixture
script "old next" > "$B/claim"; commit drift
run --apply
asked_and_copied_nothing "AC4 bytes listed only under another script's name"

echo "AC5 — a line-ending difference is not an unrecognised version"
for text in old current; do
  fixture
  script "$text claim" | awk '{ printf "%s\r\n", $0 }' > "$B/claim"; commit crlf
  check "AC5 $text: the fixture copy does hold CRs" '[ "$(tr -dc "\r" < "$B/claim" | wc -c | tr -d " ")" -eq 2 ]'
  run --apply
  check "AC5 $text with CRLF endings is replaced by the template" 'is_current claim && has "^APPLIED "'
done
# A checkout that converts endings holds CRLF over an LF blob, so replacing it leaves nothing to commit.
fixture
printf '* text eol=crlf\n' > "$B/.gitattributes"; git -C "$P" add -A; git -C "$P" commit -qm attributes
rm "$B/claim"; git -C "$P" checkout -q -- .tickets/claim
check "AC5 checkout conversion: the fixture copy differs from the template" '! is_current claim'
run --apply
check "AC5 checkout conversion: replaced, no FAILED, no empty commit" 'is_current claim && has "^APPLIED " && ! has "^FAILED " && [ "$(git -C "$P" rev-parse HEAD)" = "$(printf "%s\n" "$BEFORE" | head -1)" ]'

echo "AC6 — a helper script of the project's own does not block or join the sync"
fixture
script "helper" > "$B/helper"; chmod +x "$B/helper"; commit helper
run --apply
check "AC6 prints OK" 'has "^OK$"'
check "AC6 nothing changed, the helper included" unchanged
script "old claim" > "$B/claim"; commit drift
run --apply
check "AC6 beside a superseded script, the sync still runs" 'is_current claim && [ "$(cat "$B/helper")" = "$(script helper)" ]'

echo "AC7 — a branch the copied scripts would refuse is ASK"
fixture
script "old claim" > "$B/claim"; commit drift
git -C "$P" switch -q --detach
run --apply
asked_and_copied_nothing "AC7 detached HEAD"
check "AC7 detached HEAD: ASK says so" 'has "^ASK .*detached"'

for ref in local remote configured; do
  fixture
  script "old claim" > "$B/claim"; commit drift
  shared=main
  if [ "$ref" = configured ]; then
    shared=trunk; printf 'shared_branch: trunk # ours\n' >> "$B/config.yml"; commit config; git -C "$P" branch trunk
  fi
  git -C "$P" switch -q -c claude/x
  git -C "$P" switch -q "$shared"; printf 'row\n' >> "$B/QUEUE.md"; commit row
  git -C "$P" switch -q claude/x
  if [ "$ref" = remote ]; then
    git -C "$P" update-ref refs/remotes/origin/main refs/heads/main; git -C "$P" branch -q -D main
  fi
  run --apply
  asked_and_copied_nothing "AC7 shared branch ahead ($ref)"
  check "AC7 shared branch ahead ($ref): ASK names both branches and the merge" 'has "^ASK .*claude/x.*$shared.*git merge"'
done

fixture
script "old claim" > "$B/claim"; commit drift
FULL="$P"; P="$WORK/p$N-shallow"; B="$P/.tickets"
git clone -q --no-local --depth 1 "$FULL" "$P"
check "AC7 the fixture clone is shallow" '[ "$(git -C "$P" rev-parse --is-shallow-repository)" = true ]'
run --apply
asked_and_copied_nothing "AC7 shallow clone"
check "AC7 shallow clone: ASK names git fetch --unshallow" 'has "^ASK .*git fetch --unshallow"'

echo "FR4 — another backlog directory, none at all, and the only non-zero exits"
fixture
script "old claim" > "$B/claim"; git -C "$P" mv .tickets ".back log"; commit legacy
B="$P/.back log"
OUT="$(cd "$P" && "$I/sync-scripts" --apply --backlog ".back log" 2>&1)" && RC=0 || RC=$?
check "FR4 --backlog names the directory synced, a space in it included" '[ "$RC" -eq 0 ] && is_current claim'
OUT="$(cd "$P" && "$I/sync-scripts" 2>&1)" && RC=0 || RC=$?
check "FR4 no backlog directory: a FINDING and OK, exit 0" '[ "$RC" -eq 0 ] && has "^FINDING scripts no .tickets" && has "^OK$"'
OUT="$(cd "$P" && "$I/sync-scripts" --bogus 2>&1)" && RC=0 || RC=$?
check "FR4 bad usage exits 2" '[ "$RC" -eq 2 ]'
mkdir -p "$WORK/plain"
OUT="$(cd "$WORK/plain" && "$I/sync-scripts" 2>&1)" && RC=0 || RC=$?
check "FR4 outside a git checkout exits 2" '[ "$RC" -eq 2 ]'

echo "FR7 — a commit git refuses is FAILED, never APPLIED"
fixture
script "old claim" > "$B/claim"; commit drift
printf '#!/bin/sh\necho no commits today >&2\nexit 1\n' > "$P/.git/hooks/pre-commit"; chmod +x "$P/.git/hooks/pre-commit"
run --apply
check "FR7 prints FAILED with git's reason" 'has "^FAILED .*no commits today" && ! has "^APPLIED "'

echo "AC9 — the list holds every version in history, a merged branch's included"
G="$WORK/gen"; T="$G/skills/queue/templates"; LIST="$G/skills/queue/superseded-scripts.txt"
mkdir -p "$T"; git init -q "$G"
gen_commit() { script "$1" > "$T/claim"; chmod +x "$T/claim"; git -C "$G" add -A; git -C "$G" update-index --chmod=+x skills/queue/templates/claim; git -C "$G" commit -qm "$1"; }
printf 'project-owned\n' > "$T/config.yml"
printf 'item\n' > "$T/item.md"
gen_commit A
git -C "$G" switch -q -c side; gen_commit B
# main restores nothing of B: the merge keeps main's side, so B is on the side branch only.
git -C "$G" switch -q main; printf 'x\n' > "$G/other"; git -C "$G" add -A; git -C "$G" commit -qm other
git -C "$G" merge -q -s ours -m merge side
gen_commit C
OUT="$("$LISTER" --checkout "$G" 2>&1)" && RC=0 || RC=$?
check "AC9 exits 0" '[ "$RC" -eq 0 ]'
for v in A B C; do
  check "AC9 version $v is listed once" '[ "$(grep -cxF "claim $(script "$v" | blob_id)" "$LIST")" -eq 1 ]'
done
check "AC9 item.md is listed, a project-owned template is not" 'grep -q "^item.md " "$LIST" && ! grep -q "^config.yml " "$LIST"'
check "AC9 nothing else is listed" '[ "$(wc -l < "$LIST" | tr -d " ")" -eq 4 ]'
check "FR1 sorted under LC_ALL=C" '[ "$(cat "$LIST")" = "$(LC_ALL=C sort -u "$LIST")" ]'
git -C "$G" add -A; git -C "$G" commit -qm list
git clone -q --no-local --depth 1 "$G" "$WORK/gen-shallow"
SLIST="$WORK/gen-shallow/skills/queue/superseded-scripts.txt"
OUT="$("$LISTER" --checkout "$WORK/gen-shallow" 2>&1)" && RC=0 || RC=$?
check "AC9 shallow: exits non-zero naming git fetch --unshallow" '[ "$RC" -ne 0 ] && has "git fetch --unshallow"'
check "AC9 shallow: the list is unchanged" 'cmp -s "$LIST" "$SLIST"'

echo "AC11 — this repo's own list holds every version up to the commit that last wrote it"
REAL="$ROOT/skills/queue/superseded-scripts.txt"
OUT=""
check "FR1 the committed list is sorted, no duplicates" '[ -s "$REAL" ] && [ "$(cat "$REAL")" = "$(LC_ALL=C sort -u "$REAL")" ]'
if [ "$(git -C "$ROOT" rev-parse --is-shallow-repository)" = true ]; then
  echo "  skip AC11 — a shallow clone does not hold the history the list is checked against"
else
  AT="$(git -C "$ROOT" log -1 --format=%H -- skills/queue/superseded-scripts.txt)"
  # Read tree by tree rather than through the lister's own git log, so the two can disagree.
  git -C "$ROOT" rev-list --full-history "${AT:-HEAD}" -- skills/queue/templates | while read -r c; do
    git -C "$ROOT" ls-tree "$c" skills/queue/templates/
  done | awk '{ n = $4; sub(/.*\//, "", n) } $1 == "100755" || n == "item.md" { print n, $3 }' | LC_ALL=C sort -u > "$WORK/history"
  check "AC11 the history read is not empty" '[ "$(wc -l < "$WORK/history")" -gt 100 ]'
  OUT="$(LC_ALL=C comm -23 "$WORK/history" "$REAL")"
  check "AC11 no version in that history is off the list" '[ -z "$OUT" ]'
fi

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
TALLIED=1
[ "$FAIL" -eq 0 ]
