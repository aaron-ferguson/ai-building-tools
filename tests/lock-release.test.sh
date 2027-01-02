#!/bin/sh
#
# Behavioural guard: a backlog script that dies of a signal releases the backlog lock (0278).
#
# `./claim <id> | head -1` committed the claim, died of SIGPIPE printing its later lines, and left
# `.tickets/.lock` held, so every other session's claim and close was refused. The trap named EXIT,
# INT and TERM only, and dash runs no EXIT trap for a signal it was not told to catch. Where `sh` is
# bash (macOS, Git Bash) it does, so the PIPE cases are proved red under dash.
#
# The same trap had the opposite fault on INT and TERM: it removed the lock and did not exit, so the
# script went on writing to the backlog without it.
#
# Usage:  tests/lock-release.test.sh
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

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
# The TEMPLATE copies run here, never .tickets/: a mutation applied to an installed copy lands a
# real diff and reddens nothing.
TEMPLATES="$ROOT/skills/queue/templates"
REAL_GIT="$(command -v git)"

PASS=0
FAIL=0
FIX=""
SHIM="$(mktemp -d)"
cleanup() { [ -z "$FIX" ] || rm -rf "$FIX"; return 0; }
cleanup_all() { cleanup; rm -rf "$SHIM"; }
trap 'announce_abort cleanup_all' EXIT
trap cleanup_all INT TERM

ok()  { PASS=$((PASS + 1)); echo "  ok   — $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL — $1"; }
is()  { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1"; echo "         want: $3"; saw "$2"; sed 's/^/         out:  /' "$FIX/.git/out"; fi; }

# item <id> <next> <status> [<token>]
item() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
type: feature
next: $2
status: $3
qa_level: unit
close_by: verify
parent:
blocked_by: []
expects:
  - some/file.md
claimed_by: ${4:+"$4"}
claimed_at:
touches:
---

## Acceptance criteria

- [ ] AC1 — it holds

## QA evidence

Conventions: ../conventions

## Notes & decisions
ITEM
  printf '| %s | Fixture %s | %s | %s |  |\n' "$1" "$1" "$2" "$3" >> "$FIX/.tickets/QUEUE.md"
}

# One row in the state each script needs, so each of the nine has a valid call to make.
fixture() {
  cleanup
  FIX="$(mktemp -d)"
  mkdir -p "$FIX/.tickets/items"
  git -C "$FIX" init -q -b main
  git -C "$FIX" config user.email test@example.invalid
  git -C "$FIX" config user.name "lock test"
  for f in $LOCKERS next; do cp "$TEMPLATES/$f" "$FIX/.tickets/$f"; chmod +x "$FIX/.tickets/$f"; done
  cp "$TEMPLATES/config.yml" "$TEMPLATES/FINDINGS.md" "$TEMPLATES/RANKING.md" "$FIX/.tickets/"
  printf '\n- 2026-01-02 — an entry to drain\n' >> "$FIX/.tickets/FINDINGS.md"
  printf '# Backlog\n\n| ID | Title | Next | Status | Parent |\n|---|---|---|---|---|\n' > "$FIX/.tickets/QUEUE.md"
  printf '# Done\n\n| ID | Title | Type | QA | Closed | Item |\n|---|---|---|---|---|---|\n' > "$FIX/.tickets/DONE.md"
  item 0001 develop ready
  item 0002 design in-progress tok2
  item 0003 verify in-progress tok3
  item 0004 design waiting
  item 0005 develop ready
  : > "$FIX/.git/out"
  git -C "$FIX" add -A
  git -C "$FIX" commit -q -m fixture
  HEAD0="$(git -C "$FIX" rev-parse HEAD)"
}

# The call each script is given. A script with none is reported, so a tenth cannot join unguarded.
call_for() {
  case "$1" in
    claim)    echo "claim 0001 tok1" ;;
    handoff)  echo "handoff 0002 tok2 develop" ;;
    close)    echo "close 0003 tok3" ;;
    reopen)   echo "reopen 0004 --resume" ;;
    rank)     echo "rank 0005 top" ;;
    withdraw) echo "withdraw 0005 superseded" ;;
    capture)  echo "capture --restamp 0001" ;;
    park)     echo "park surprising" ;;
    drain)    echo "drain 2026-01-02 removed" ;;
  esac
}
lock_state() { if [ -d "$FIX/.tickets/.lock" ]; then echo held; else echo released; fi; }
commits() { git -C "$FIX" rev-list --count "$HEAD0..HEAD"; }

LOCKERS="$(cd "$TEMPLATES" && grep -l 'mkdir "$LOCK"' * | LC_ALL=C sort | tr '\n' ' ')"

echo "0278 AC1 — ./claim piped to a reader that stops early leaves no lock"
LOCKED_COUNT="$(echo $LOCKERS | wc -w | tr -d ' ')"
for reader in "head -1" "true"; do
  fixture
  (cd "$FIX" && .tickets/claim 0001 tok1 2>&1 | $reader) > "$FIX/.git/out" || true
  is "claim | $reader: committed, and the lock released" "$(commits)|$(lock_state)" "1|released"
done

# The reader closes its end, then says so, and only then does the script start: every write to
# stdout meets a closed pipe, with no race and nothing to sleep for.
echo "0278 AC2 — each lock-taking script releases the lock when its stdout is a closed pipe"
[ "$LOCKED_COUNT" -ge 9 ] && ok "($LOCKED_COUNT scripts take the lock)" || bad "found only $LOCKED_COUNT scripts taking the lock"
for s in $LOCKERS; do
  call="$(call_for "$s")"
  [ -n "$call" ] || { bad "$s takes the lock and has no case here — add its call to call_for"; continue; }
  fixture
  # A re-stamp needs an edit to stamp.
  [ "$s" != capture ] || sed -i.bak 's/it holds$/it holds twice/' "$FIX/.tickets/items/0001-fixture.md"
  rm -f "$FIX/.tickets/items/"*.bak
  # shellcheck disable=SC2086
  (cd "$FIX" && {
    until [ -e .git/reader-gone ]; do :; done
    exec .tickets/$call 2> .git/out
  } | { exec 0<&-; : > .git/reader-gone; }) || true
  is "$s: did its work, and the lock is released" "$(commits)|$(lock_state)" "1|released"
done

# The shim stands where the script calls `git commit`: the lock is held and the files are edited.
# It signals the script by the id the script was started with, never by $PPID: the scripts read what git
# says through `$(...)`, and bash 3.2, which is macOS's, puts a process between, so $PPID is not the script.
cat > "$SHIM/git" <<SHIM
#!/bin/sh
for a in "\$@"; do
  if [ "\$a" = commit ]; then kill -\$SHIM_SIGNAL "\$SCRIPT_PID"; exit 1; fi
done
exec "$REAL_GIT" "\$@"
SHIM
chmod +x "$SHIM/git"

echo "0278 AC3 — a signal while the lock is held stops the script, rather than leaving it to write on"
for case_ in "TERM 143" "INT 130" "HUP 129"; do
  sig="${case_% *}"; want="${case_#* }"
  for s in $LOCKERS; do
    call="$(call_for "$s")"
    [ -n "$call" ] || continue
    fixture
    [ "$s" != capture ] || sed -i.bak 's/it holds$/it holds twice/' "$FIX/.tickets/items/0001-fixture.md"
    rm -f "$FIX/.tickets/items/"*.bak
    # shellcheck disable=SC2086
    (cd "$FIX" && SHIM_SIGNAL="$sig" PATH="$SHIM:$PATH" sh -c 'export SCRIPT_PID=$$; exec "$@"' sh .tickets/$call) > "$FIX/.git/out" 2>&1 && rc=0 || rc=$?
    is "$s: SIG$sig exits $want, commits nothing and releases the lock" "$rc|$(commits)|$(lock_state)" "$want|0|released"
  done
done

echo "lock-release: $PASS passed, $FAIL failed"
TALLIED=1
[ "$FAIL" -eq 0 ]
