#!/bin/sh
# Behaviour test for skills/sprint/deploy-state (0280): what GitHub records about a commit's
# deployment is read before anyone is handed its preview URL, and nothing unread reads as READY.
#
# `gh` is a stub that answers only the three GET paths the script may ask for, from JSON files each
# case writes; any other argument exits 1, so a write or an unexpected call shows up as UNKNOWN.
#
# Usage:  tests/deploy-state.test.sh
# Requires: sh, git, python3.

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
TOOL="$ROOT/skills/sprint/deploy-state"
WORK="$(mktemp -d)"
PASS=0
FAIL=0
trap 'announce_abort rm -rf "$WORK"' EXIT

ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; printf '%s\n' "exit $RC: $OUT" | sed 's/^/         | /'; fi; }

SHA=0123456789abcdef0123456789abcdef01234567
export FIX="$WORK/fix"
mkdir -p "$WORK/bin"
cat > "$WORK/bin/gh" <<'STUB'
#!/bin/sh
[ "$#" -eq 2 ] && [ "$1" = api ] || exit 1
case "$2" in
  repos/\{owner\}/\{repo\}/deployments\?sha="$WANT_SHA"\&*) f=deployments ;;
  repos/\{owner\}/\{repo\}/deployments/*/statuses\?*) f="${2#*/deployments/}"; f="statuses-${f%%/*}" ;;
  repos/\{owner\}/\{repo\}/commits/"$WANT_SHA"/status\?*) f=commit ;;
  *) exit 1 ;;
esac
[ ! -f "$FIX/$f.err" ] || { cat "$FIX/$f.err" >&2; exit 1; }
[ -f "$FIX/$f" ] || exit 1
cat "$FIX/$f"
STUB
chmod +x "$WORK/bin/gh"
export WANT_SHA="$SHA"

fixture() { rm -rf "$FIX"; mkdir -p "$FIX"; }
answer() { printf '%s\n' "$2" > "$FIX/$1"; }        # <file> <json>
# deployment <id> <environment> <day> -> one deployment object, created on that day of the month
deployment() { printf '{"id": %s, "environment": "%s", "created_at": "2026-01-%sT00:00:00Z"}' "$1" "$2" "$3"; }
# status <id> <state> <day> <url> -> one deployment-status object
status() { printf '{"id": %s, "state": "%s", "created_at": "2026-01-%sT00:00:00Z", "environment_url": "%s"}' "$1" "$2" "$3" "$4"; }
run() { OUT="$(PATH="$WORK/bin:$PATH" "$TOOL" "$@" 2>&1)" && RC=0 || RC=$?; }
one_line() { [ "$(printf '%s\n' "$OUT" | wc -l | tr -d ' ')" = 1 ]; }

echo "AC2 — each deployment state has its own word and exit code"
for row in 'success READY 0' 'in_progress PENDING 3' 'queued PENDING 3' 'pending PENDING 3' 'error ERROR 4' 'failure ERROR 4'; do
  set -- $row
  fixture
  answer deployments "[$(deployment 1 Preview 01)]"
  answer statuses-1 "[$(status 11 "$1" 01 https://p.example.invalid)]"
  run "$SHA"
  check "AC2 $1 is $2, exit $3, naming the environment and URL" \
    '[ "$RC" -eq '"$3"' ] && one_line && case "$OUT" in "'"$2"' "*Preview*https://p.example.invalid*) : ;; *) false ;; esac'
done

fixture
answer deployments "[$(deployment 1 Preview 01)]"
answer statuses-1 '[]'
run "$SHA"
check "AC2 a deployment with no status yet is PENDING" '[ "$RC" -eq 3 ] && case "$OUT" in "PENDING "*Preview*) : ;; *) false ;; esac'

echo "AC2 — every environment is read, in either order"
for order in '1 Docs 2 Preview' '1 Preview 2 Docs'; do
  set -- $order
  fixture
  answer deployments "[$(deployment "$1" "$2" 02), $(deployment "$3" "$4" 01)]"
  if [ "$2" = Preview ]; then failed="$1" passed="$3"; else failed="$3" passed="$1"; fi
  answer "statuses-$passed" "[$(status 11 success 01 https://ok.example.invalid)]"
  answer "statuses-$failed" "[$(status 12 error 01 https://bad.example.invalid)]"
  run "$SHA"
  check "AC2 one success and one error ($order) is ERROR, naming the failed one only" \
    '[ "$RC" -eq 4 ] && case "$OUT" in *Docs*) false ;; "ERROR "*Preview*https://bad.example.invalid*) : ;; *) false ;; esac'
done
fixture
answer deployments "[$(deployment 1 Docs 01), $(deployment 2 Preview 01)]"
answer statuses-1 "[$(status 11 success 01 https://ok.example.invalid)]"
answer statuses-2 "[$(status 12 in_progress 01 https://wip.example.invalid)]"
run "$SHA"
check "AC2 one success and one unfinished is PENDING" '[ "$RC" -eq 3 ] && case "$OUT" in "PENDING "*Preview*) : ;; *) false ;; esac'

echo "AC2 — only the latest counts, whatever order GitHub lists them in"
for order in newest-first oldest-first; do
  old="$(status 11 error 01 https://old.example.invalid)"; new="$(status 12 success 02 https://new.example.invalid)"
  fixture
  answer deployments "[$(deployment 1 Preview 01)]"
  if [ "$order" = newest-first ]; then answer statuses-1 "[$new, $old]"; else answer statuses-1 "[$old, $new]"; fi
  run "$SHA"
  check "AC2 an older error and a newer success, $order, is READY" \
    '[ "$RC" -eq 0 ] && case "$OUT" in "READY "*https://new.example.invalid*) : ;; *) false ;; esac'
  fixture
  old="$(deployment 1 Preview 01)"; new="$(deployment 2 Preview 02)"
  if [ "$order" = newest-first ]; then answer deployments "[$new, $old]"; else answer deployments "[$old, $new]"; fi
  answer statuses-1 "[$(status 11 error 01 https://old.example.invalid)]"
  answer statuses-2 "[$(status 12 success 02 https://new.example.invalid)]"
  run "$SHA"
  check "AC2 a failed deployment redeployed successfully, $order, is READY" '[ "$RC" -eq 0 ]'
done

echo "AC3 — with no deployment the combined commit status answers"
commit_status() { # <state> <context> -> a combined status holding that one context
  printf '{"state": "%s", "total_count": 1, "statuses": [{"id": 1, "state": "%s", "context": "%s", "target_url": "https://host.example.invalid/build"}]}' "$1" "$1" "$2"
}
for row in 'failure ERROR 4' 'error ERROR 4' 'pending PENDING 3' 'success READY 0'; do
  set -- $row
  fixture; answer deployments '[]'; answer commit "$(commit_status "$1" HostName)"
  run "$SHA"
  check "AC3 commit status $1 is $2, exit $3, naming the context" \
    '[ "$RC" -eq '"$3"' ] && one_line && case "$OUT" in "'"$2"' "*HostName*https://host.example.invalid/build*) : ;; *) false ;; esac'
done

echo "AC3 — anything not read is UNKNOWN with a reason, never READY"
unknown() { [ "$RC" -eq 5 ] && one_line && case "$OUT" in "UNKNOWN "?*) : ;; *) false ;; esac; }
# GitHub answers `pending` for a commit with no statuses at all, so the state alone would be PENDING.
fixture; answer deployments '[]'; answer commit '{"state": "pending", "total_count": 0, "statuses": []}'
run "$SHA"; check "AC3 neither a deployment nor a commit status" unknown
fixture
run "$SHA"; check "AC3 gh exits non-zero" unknown
fixture; answer deployments "[$(deployment 1 Preview 01), $(deployment 2 Docs 01)]"; answer statuses-1 "[$(status 11 success 01 https://p.example.invalid)]"
run "$SHA"; check "AC3 one environment read and the other refused" unknown
fixture; answer deployments '[]'
run "$SHA"; check "AC3 the commit-status call refused" unknown
for body in '' 'not json' '{"message": "odd"}' 'null'; do
  fixture; answer deployments "$body"; answer commit "$body"
  run "$SHA"; check "AC3 a response that is '$body'" unknown
done
for state in inactive a_new_state; do
  fixture; answer deployments "[$(deployment 1 Preview 01)]"; answer statuses-1 "[$(status 11 "$state" 01 https://p.example.invalid)]"
  run "$SHA"; check "AC3 a deployment that is only '$state'" unknown
done
fixture; answer deployments "[$(deployment 1 Preview 01), $(deployment 2 Docs 01)]"
answer statuses-1 "[$(status 11 a_new_state 01 https://p.example.invalid)]"
answer statuses-2 "[$(status 12 success 01 https://ok.example.invalid)]"
run "$SHA"; check "AC3 an unrecognised state beside a success" unknown
fixture; answer deployments '[]'; answer commit "$(commit_status success HostName)"
SH="$(command -v sh)"
mkdir -p "$WORK/empty"
OUT="$(PATH="$WORK/empty" "$SH" "$TOOL" "$SHA" 2>&1)" && RC=0 || RC=$?
check "AC3 no gh on PATH, saying so" 'unknown && case "$OUT" in *gh*) : ;; *) false ;; esac'

echo "AC4 — a response value outside the printed fields never reaches the output"
TOKEN=ghs_FAKEfakeFAKEfakeFAKEfakeFAKEfake0123
for state in success error in_progress inactive; do
  fixture
  answer deployments "[{\"id\": 1, \"environment\": \"Preview\", \"created_at\": \"2026-01-01T00:00:00Z\", \"payload\": \"$TOKEN\", \"description\": \"$TOKEN\"}]"
  answer statuses-1 "[{\"id\": 11, \"state\": \"$state\", \"created_at\": \"2026-01-01T00:00:00Z\", \"description\": \"$TOKEN\", \"environment_url\": \"https://p.example.invalid/?bypass=$TOKEN\"}]"
  run "$SHA"
  check "AC4 deployment $state" 'case "$OUT" in *"$TOKEN"*) false ;; [A-Z]*) : ;; *) false ;; esac'
done
fixture; answer deployments '[]'
answer commit "{\"state\": \"failure\", \"token\": \"$TOKEN\", \"statuses\": [{\"id\": 1, \"state\": \"failure\", \"context\": \"HostName\", \"description\": \"$TOKEN\", \"target_url\": null}]}"
run "$SHA"; check "AC4 commit status" '[ "$RC" -eq 4 ] && case "$OUT" in *"$TOKEN"*) false ;; *) : ;; esac'
fixture; answer deployments.err "gh: $TOKEN (HTTP 403)"
run "$SHA"; check "AC4 a refused call names the HTTP code and not the message" 'unknown && case "$OUT" in *"$TOKEN"*) false ;; *"HTTP 403"*) : ;; *) false ;; esac'
fixture; answer deployments "[{\"id\": \"1/../$TOKEN\", \"environment\": \"Preview\", \"created_at\": \"2026-01-01T00:00:00Z\"}]"
run "$SHA"; check "AC4 a deployment id that is not a number is not followed or printed" 'unknown && case "$OUT" in *"$TOKEN"*) false ;; *) : ;; esac'
fixture; answer deployments '[{"id": 1, "environment": "Pre\nREADY view", "created_at": "2026-01-01T00:00:00Z"}]'
answer statuses-1 "[$(status 11 error 01 https://p.example.invalid)]"
run "$SHA"; check "FR1 a line break in a name still prints one line" '[ "$RC" -eq 4 ] && one_line'

echo "FR1 — usage errors exit 2, and a short SHA is resolved"
for args in '' "$SHA $SHA" main --help-me 0123; do
  fixture; run $args
  check "FR1 arguments '$args' exit 2" '[ "$RC" -eq 2 ]'
done
R="$WORK/repo"; git init -q "$R"
git -C "$R" -c user.name=t -c user.email=t@example.invalid commit -q --allow-empty -m x
fixture; answer deployments '[]'; answer commit "$(commit_status success HostName)"
FULL="$(git -C "$R" rev-parse HEAD)"
OUT="$(cd "$R" && WANT_SHA="$FULL" PATH="$WORK/bin:$PATH" "$TOOL" "$(git rev-parse --short HEAD)" 2>&1)" && RC=0 || RC=$?
check "FR1 a short SHA is asked for in full" '[ "$RC" -eq 0 ]'
OUT="$(cd "$R" && PATH="$WORK/bin:$PATH" "$TOOL" 0123456 2>&1)" && RC=0 || RC=$?
check "FR1 a short SHA this checkout lacks exits 2" '[ "$RC" -eq 2 ]'

printf '\n%s passed, %s failed\n' "$PASS" "$FAIL"
TALLIED=1
[ "$FAIL" = 0 ]
