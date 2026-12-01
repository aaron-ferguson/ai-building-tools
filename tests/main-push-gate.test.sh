#!/bin/sh
#
# Behaviour test for main's test gate: .githooks/pre-push, and the step of tools/release that
# installs it.
#
# The hook runs every tests/*.test.sh of the commit pushed to `main` and refuses the push on a
# red; any other branch passes untested. It is driven here in a fixture repo whose tests/ holds
# one test file the case makes green or red, so the case takes seconds and never recurses into
# this suite. tools/release's step 0 is driven into its refusal and its install.
#
# Usage:  tests/main-push-gate.test.sh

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
HOOK="$ROOT/.githooks/pre-push"
[ -x "$HOOK" ] || { echo "no executable hook at $HOOK" >&2; exit 2; }

PASS=0
FAIL=0
ok()  { PASS=$((PASS + 1)); printf '  ok   — %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf '  FAIL — %s\n' "$1"; }

FIX="$(mktemp -d)"
trap 'announce_abort rm -rf "$FIX"' EXIT
trap 'rm -rf "$FIX"' INT TERM

# Git exports GIT_DIR to a hook; when this suite itself runs under the hook, unset it so the
# fixture's git commands act on the fixture.
unset $(git rev-parse --local-env-vars 2>/dev/null) 2>/dev/null || true

CO="$FIX/work/co"
REMOTE="$FIX/remote.git"
mkdir -p "$CO/tests" "$CO/.githooks"
git init -q -b main "$CO"
git init -q --bare -b main "$REMOTE"
cp "$HOOK" "$CO/.githooks/pre-push"
g() { git -C "$CO" -c user.name=t -c user.email=t@example.invalid "$@"; }
g remote add origin "$REMOTE"
g config core.hooksPath .githooks

commit_test() {   # $1 = exit status the fixture's one test file returns
  printf '#!/bin/sh\necho "FAIL fixture case"\nexit %s\n' "$1" > "$CO/tests/only.test.sh"
  chmod +x "$CO/tests/only.test.sh"
  g add -A >/dev/null
  g commit -qm "fixture exits $1"
}

echo "a green commit pushed to main goes through"
commit_test 0
if out="$(g push -q origin HEAD:main 2>&1)"; then ok "push accepted"; else bad "push refused: $out"; fi
case "$out" in *green*) ok "the hook says it tested the commit" ;; *) bad "no green line: $out" ;; esac

echo "a red commit pushed to main is refused, naming the red file"
commit_test 1
if out="$(g push -q origin HEAD:main 2>&1)"; then bad "red push accepted: $out"; else ok "push refused"; fi
case "$out" in *REFUSED*tests/only.test.sh*) ok "refusal names tests/only.test.sh" ;; *) bad "refusal does not name the red file: $out" ;; esac
[ "$(git -C "$REMOTE" rev-parse main)" != "$(g rev-parse HEAD)" ] && ok "remote main did not move" || bad "remote main moved to the red commit"
[ "$(git -C "$CO" worktree list | wc -l)" -eq 1 ] && ok "the throwaway worktree is removed" || bad "a worktree was left behind"

echo "the same red commit pushed to a work branch goes through untested"
if out="$(g push -q origin HEAD:refs/heads/work 2>&1)"; then ok "branch push accepted"; else bad "branch push refused: $out"; fi
case "$out" in *pre-push*) bad "the hook tested a non-main push: $out" ;; *) ok "the hook stayed silent" ;; esac

echo "tools/release step 0 refuses a core.hooksPath that would bypass the hook"
REL="$FIX/rel"
mkdir -p "$REL/.githooks" "$REL/.claude-plugin"
git init -q -b main "$REL"
printf '{"name":"p","version":"0.0.1"}\n' > "$REL/.claude-plugin/plugin.json"
git -C "$REL" add -A && git -C "$REL" -c user.name=t -c user.email=t@example.invalid commit -qm fixture
cp "$HOOK" "$REL/.githooks/pre-push"
REC="$FIX/record.json"
printf '{"version":2,"plugins":{"p@m":[{"scope":"user","installPath":"%s","version":"0.0.1","gitCommitSha":"x"}]}}\n' "$FIX" > "$REC"
git -C "$REL" config core.hooksPath /elsewhere
if out="$("$ROOT/tools/release" --record "$REC" --plugin p@m --checkout "$REL" 2>&1)"; then
  bad "release ran over a shadowing hooksPath: $out"
else
  case "$out" in *"core.hooksPath is '/elsewhere'"*) ok "refusal names the shadowing path" ;; *) bad "unexpected refusal: $out" ;; esac
fi

echo "tools/release step 0 installs the hook where none is configured"
git -C "$REL" config --unset core.hooksPath
"$ROOT/tools/release" --record "$REC" --plugin p@m --checkout "$REL" >/dev/null 2>&1 || true
[ "$(git -C "$REL" config --get core.hooksPath || true)" = ".githooks" ] && ok "core.hooksPath is .githooks" || bad "core.hooksPath was not set"

echo
echo "$PASS passed, $FAIL failed"
TALLIED=1
[ "$FAIL" -eq 0 ] || exit 1
