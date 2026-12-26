#!/bin/sh
# Behaviour test for tools/run-suite: test files run several at once, except any file that sleeps,
# which runs alone after them, because a loaded machine is what makes a timed check fail falsely.
# A red, or a file that never reports, always fails the run.
#
# Each case builds a scratch checkout, so this never runs the real suite.
#
# Usage:  tests/run-suite.test.sh
# Requires: sh, xargs -P.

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
RUN="$ROOT/tools/run-suite"
WORK="$(mktemp -d)"
PASS=0
FAIL=0
N=0
trap 'announce_abort rm -rf "$WORK"' EXIT

ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; printf '%s\n' "$OUT" | sed 's/^/         | /'; fi; }

# fixture -> C, a scratch checkout with an empty tests/, and helpers its files call. `meet` waits up
# to 10 s for another file's marker, so two files that meet were running together. The wait is in a
# helper because a file that sleeps itself is a timed file.
fixture() {
  N=$((N+1)); C="$WORK/c$N"; mkdir -p "$C/tests" "$C/live"
  cat > "$C/meet" <<'H'
#!/bin/sh
touch "here.$1"; i=0
while [ ! -e "here.$2" ]; do i=$((i+1)); [ "$i" -lt 100 ] || exit 1; sleep 0.1; done
H
  # alone <name>: exits 1 if any other file is live at any of ten looks
  cat > "$C/alone" <<'H'
#!/bin/sh
for i in 1 2 3 4 5 6 7 8 9 10; do [ "$(ls live)" = "$1" ] || exit 1; sleep 0.05; done
H
  chmod +x "$C/meet" "$C/alone"
}
# file <name> <body>: a test file that marks itself live while its body runs, then prints a tally
file() {
  printf '#!/bin/sh\ntouch live/%s\n%s\nrc=$?\nrm -f live/%s\n[ $rc = 0 ] && { echo "2 passed, 0 failed"; exit 0; }\necho "  FAIL %s broke"; echo "1 passed, 1 failed"; exit 1\n' \
    "$1" "$2" "$1" "$1" > "$C/tests/$1.test.sh"; chmod +x "$C/tests/$1.test.sh"
}
run() { OUT="$("$RUN" --checkout "$C" --logs "$C/logs" "$@" 2>&1)" && RC=0 || RC=$?; }

echo "Files without a sleep run together"
fixture
file one './meet one two'; file two './meet two one'
run --jobs 2
check "two files that wait for each other both pass at --jobs 2" '[ "$RC" -eq 0 ]'
check "the total counts files and cases" 'printf "%s\n" "$OUT" | grep -q "^2 files, 0 red, 4 cases passed"'

echo "A file that sleeps runs alone, wherever its name sorts"
fixture
file a-timed 'sleep 0; ./alone a-timed'; file z-timed './alone z-timed && sleep 0'
file one './meet one two'; file two './meet two one'
run --jobs 4
check "neither timed file saw another file running" '[ "$RC" -eq 0 ]'
check "the run names both as run alone" 'printf "%s\n" "$OUT" | grep -q "^alone: .*a-timed" && printf "%s\n" "$OUT" | grep -q "^alone: .*z-timed"'
fixture
file commented '# sleep 5 is only mentioned
true'
run
check "a sleep in a comment does not make a file timed" '! printf "%s\n" "$OUT" | grep -q "^alone: .*commented"'

echo "A red fails the run, shows why, and stops nothing else"
fixture
file good true; file broken false; file timed 'sleep 0; false'
run --jobs 2
check "exits 1" '[ "$RC" -eq 1 ]'
check "names both reds and not the green" 'printf "%s\n" "$OUT" | grep -q "^red: .*broken" && printf "%s\n" "$OUT" | grep -q "^red: .*timed" && ! printf "%s\n" "$OUT" | grep -q "^red: .*good"'
check "shows the failing line" 'printf "%s\n" "$OUT" | grep -q "FAIL broken broke"'
check "the full log of each file is kept" '[ -s "$C/logs/broken.log" ] && [ -s "$C/logs/good.log" ]'

echo "A file that reports nothing is red, never lost"
fixture
file good true
printf '#!/bin/sh\nexit 0\n' > "$C/tests/silent.test.sh"; chmod +x "$C/tests/silent.test.sh"
run
check "exit 0 with no tally is red" '[ "$RC" -eq 1 ] && printf "%s\n" "$OUT" | grep -q "^red: .*silent"'
fixture
file good true; run; file good true
printf '#!/bin/sh\nkill -9 $PPID\n' > "$C/tests/good.test.sh"
run
check "a file whose runner died is red, not read from the last run's result" '[ "$RC" -eq 1 ] && printf "%s\n" "$OUT" | grep -q "^red: .*good"'

echo "Nothing to run, or a bad argument, is a refusal"
fixture; run
check "no test files exits 2" '[ "$RC" -eq 2 ]'
fixture; file good true; run --jobs 0
check "--jobs 0 exits 2" '[ "$RC" -eq 2 ]'
run --jobs many
check "--jobs many exits 2" '[ "$RC" -eq 2 ]'

printf '\n%s passed, %s failed\n' "$PASS" "$FAIL"
TALLIED=1
[ "$FAIL" -eq 0 ]
