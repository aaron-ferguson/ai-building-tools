#!/bin/sh
#
# Guard for the release chain's verification (0084).
#
# WHAT WENT WRONG, AND WHY A GUARD HERE. On 2026-09-01 `claude plugin update` printed success,
# wrote a fresh `gitCommitSha` into `installed_plugins.json`, and extracted nothing: the cache
# directory is keyed by VERSION, the version had not moved, so the directory already existed. The
# same evening `/reload-plugins` did the mirror image -- fresh bytes under a stale recorded
# version. So neither number in the record is evidence about the bytes, and the two fail
# independently. The verification therefore makes two assertions, and this file proves each can
# fail on its own.
#
# THE ONE THAT MATTERS IS THE BYTE COMPARISON, and `exits non-zero` is not what it is asserted
# on: a silent refusal exits non-zero too, and that is the failure this whole ticket is about
# (`testing-conventions.md` -- assert the message, never the status). Every case below asserts
# the message names the path or the sha.
#
# The fixture is a real git repo with a real bare remote, built at a fixed, stated size. It never
# touches this repo, never pushes anywhere real, and never shells out to `claude`. The 0114 cases
# below run the WHOLE chain, push included; the push goes to the fixture's own bare remote, and
# `claude` is kept out of reach by filtering every PATH entry that holds it -- asserted, so a
# filter that failed refuses the case rather than running the real install chain.
#
# Usage:  tests/release.test.sh
#
# Requires: sh, git, grep, sed. No runner -- this project has none.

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
TOOL="$ROOT/tools/release"
PROJ="$ROOT/CLAUDE.md"
ME_RELEASE="release"   # the prefix `tools/release` puts on its own messages

PASS=0
FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }

FIX="$(mktemp -d)"
trap 'announce_abort rm -rf "$FIX"' EXIT
trap 'rm -rf "$FIX"' INT TERM

echo "0084 — the tool exists and runs"
if [ -x "$TOOL" ]; then ok "tools/release is present and executable"
else bad "tools/release missing or not executable — the chain has no script"; fi

# --- the fixture --------------------------------------------------------------------------------
# A checkout of four tracked files at version 1.2.3, a bare remote holding the same commit, and an
# install directory extracted from that commit with `git archive` -- which is what "the bytes the
# harness will load" means. The install's own version string is deliberately 9.9.9 and its path
# deliberately unrelated to it, so anything that CONSTRUCTS the install path from the version
# instead of reading `installPath` looks in the wrong place (FR5).
CO="$FIX/checkout"
INST="$FIX/install-dir-not-named-for-any-version"
REMOTE="$FIX/remote.git"
KEY="demo-plugin@demo-plugin"

mkdir -p "$CO/.claude-plugin" "$CO/skills/demo" "$CO/tests"
printf '{\n  "name": "demo-plugin",\n  "version": "1.2.3"\n}\n' > "$CO/.claude-plugin/plugin.json"
printf 'alpha\n' > "$CO/skills/demo/SKILL.md"
printf 'beta\n'  > "$CO/README.md"
printf 'gamma\n' > "$CO/tests/noop.test.sh"

git init -q -b main "$CO"
git -C "$CO" -c user.email=fixture@example.invalid -c user.name=fixture \
  add .claude-plugin/plugin.json skills/demo/SKILL.md README.md tests/noop.test.sh
git -C "$CO" -c user.email=fixture@example.invalid -c user.name=fixture \
  commit -q -m "fixture"
SHA="$(git -C "$CO" rev-parse HEAD)"
OTHER_SHA="0000000000000000000000000000000000000000"

# `-b main` on the bare remote too (0233): its HEAD otherwise names whatever init.defaultBranch
# resolves to, and a later clone of it checks out nothing when that is not the branch pushed.
git init -q --bare -b main "$REMOTE"
git -C "$CO" remote add origin "$REMOTE"
git -C "$CO" push -q origin main
git -C "$CO" branch -q --set-upstream-to=origin/main main 2>/dev/null || true

mkdir -p "$INST"
git -C "$CO" archive "$SHA" | tar -x -C "$INST"

# `installed_plugins.json`, in the shape the harness actually writes.
write_record() { # <install-path> <version> <sha>
  cat > "$FIX/record.json" <<REC
{
  "version": 2,
  "plugins": {
    "$KEY": [
      {
        "scope": "user",
        "installPath": "$1",
        "version": "$2",
        "installedAt": "2026-09-01T00:00:00.000Z",
        "lastUpdated": "2026-09-01T00:00:00.000Z",
        "gitCommitSha": "$3"
      }
    ]
  }
}
REC
}

verify() { # extra args -> stdout+stderr, exit status in $VST
  VST=0
  VOUT="$("$TOOL" verify --record "$FIX/record.json" --plugin "$KEY" \
            --checkout "$CO" --commit "$SHA" "$@" 2>&1)" || VST=$?
}

# --- AC4 / FR5: the matching case -------------------------------------------------------------
echo "0084 AC4 — a run where every check passes reports version, commit and the restart"
write_record "$INST" "9.9.9" "$SHA"
verify
if [ "$VST" -eq 0 ]; then ok "identical bytes and a matching record verify clean"
else bad "AC4 — a faithful install failed verification; got status $VST: $VOUT"; fi
case "$VOUT" in
  *"9.9.9"*) ok "the report names the installed version" ;;
  *) bad "AC4 — the success report does not name the version" ;;
esac
case "$VOUT" in
  *"$SHA"*) ok "the report names the verified commit sha in full" ;;
  *) bad "AC4 — the success report does not name the commit sha" ;;
esac
case "$VOUT" in
  *[Rr]estart*) ok "the report says a restart is required" ;;
  *) bad "AC4 — the success report never mentions the restart, which is the step that makes the release take effect" ;;
esac
case "$VOUT" in
  *install-dir-not-named-for-any-version*)
    ok "FR5 — the install path came from installPath, not built from the version string" ;;
  *) bad "FR5 — the report does not name the resolved installPath, so nothing shows which directory was compared" ;;
esac

# --- AC1: one differing file ------------------------------------------------------------------
echo "0084 AC1 — one file made to differ is named, and restoring it is what turns it green"
printf 'alpha-tampered\n' > "$INST/skills/demo/SKILL.md"
verify
if [ "$VST" -ne 0 ]; then ok "a single differing file fails the verification"
else bad "AC1 — a differing install verified clean: the byte comparison is not wired to anything"; fi
case "$VOUT" in
  *"skills/demo/SKILL.md"*) ok "the output names the differing path" ;;
  *) bad "AC1 — the failure never names skills/demo/SKILL.md, so the operator cannot act on it: $VOUT" ;;
esac
printf 'alpha\n' > "$INST/skills/demo/SKILL.md"
verify
if [ "$VST" -eq 0 ]; then ok "restoring that one file turns it green again"
else bad "AC1 — restoring the file did not restore the green: $VOUT"; fi

# --- FR2: a missing file is a difference too ---------------------------------------------------
echo "0084 FR2 — a path present in the commit and absent from the install is named as missing"
rm -f "$INST/README.md"
verify
if [ "$VST" -ne 0 ]; then ok "a missing path fails the verification"
else bad "FR2 — a missing file verified clean; this is how references/REPORTING.md went absent unnoticed"; fi
case "$VOUT" in
  *README.md*) ok "the output names the missing path" ;;
  *) bad "FR2 — the failure never names README.md: $VOUT" ;;
esac
git -C "$CO" archive "$SHA" README.md | tar -x -C "$INST"

# --- AC2: bytes match, record lies -------------------------------------------------------------
echo "0084 AC2 — byte equality alone must not pass it"
write_record "$INST" "9.9.9" "$OTHER_SHA"
verify
if [ "$VST" -ne 0 ]; then ok "a stale recorded sha fails even though every byte matches"
else bad "AC2 — byte equality passed a record naming another commit; that field is the one that lied"; fi
case "$VOUT" in
  *"$OTHER_SHA"*) ok "the output names the recorded sha it found" ;;
  *) bad "AC2 — the failure never names the recorded sha: $VOUT" ;;
esac

# --- FR3: the two assertions are independent ---------------------------------------------------
echo "0084 FR3 — the byte check and the record check each report, neither short-circuiting the other"
printf 'alpha-tampered\n' > "$INST/skills/demo/SKILL.md"
verify
case "$VOUT" in
  *"skills/demo/SKILL.md"*"$OTHER_SHA"*|*"$OTHER_SHA"*"skills/demo/SKILL.md"*)
    ok "both failures are reported in one run" ;;
  *) bad "FR3 — one check short-circuited the other; the two failure modes were observed independently and must be diagnosed independently: $VOUT" ;;
esac
printf 'alpha\n' > "$INST/skills/demo/SKILL.md"

# --- AC6: the comparison mutated to unconditional success reds this file ------------------------
# Per `testing-conventions.md`: confirm the mutation LANDED before believing either colour, and
# fail loudly when it did not -- a substitution that quietly missed reads exactly like a guard
# that holds.
echo "0084 AC6 — the byte comparison, mutated to succeed unconditionally, is caught by the cases above"
MUT="$FIX/release-mutated"
sed 's/^paths_that_differ() {$/paths_that_differ() { return 0/' "$TOOL" > "$MUT"
chmod +x "$MUT"
if cmp -s "$TOOL" "$MUT"; then
  bad "AC6 — the mutation did not land; nothing was substituted, so this case proves nothing about the guard"
else
  ok "the mutation landed: paths_that_differ now returns success without comparing anything"
  write_record "$INST" "9.9.9" "$SHA"
  printf 'alpha-tampered\n' > "$INST/skills/demo/SKILL.md"
  MST=0
  MOUT="$("$MUT" verify --record "$FIX/record.json" --plugin "$KEY" \
            --checkout "$CO" --commit "$SHA" 2>&1)" || MST=$?
  if [ "$MST" -eq 0 ]; then
    ok "the mutant passes the differing install, so AC1's case is what carries the guard"
  else
    bad "AC6 — the mutant still failed ($MST), so AC1's red does not come from the byte comparison: $MOUT"
  fi
  printf 'alpha\n' > "$INST/skills/demo/SKILL.md"
fi

# --- AC3: the version gate refuses before any push ---------------------------------------------
echo "0084 AC3 — a version equal to the installed one exits before any push, and says why"
write_record "$INST" "1.2.3" "$SHA"
GST=0
GOUT="$(cd "$CO" && "$TOOL" --record "$FIX/record.json" --plugin "$KEY" --checkout "$CO" 2>&1)" || GST=$?
if [ "$GST" -ne 0 ]; then ok "the chain refuses when the version cannot take effect"
else bad "AC3 — the chain proceeded at a version equal to the installed one: the push would ship nothing"; fi
case "$GOUT" in
  *"1.2.3"*) ok "the refusal names the version that cannot take effect" ;;
  *) bad "AC3 — the refusal does not name the version: $GOUT" ;;
esac
case "$GOUT" in
  *cache*director*) ok "the refusal names the cache directory as the mechanism" ;;
  *) bad "AC3 — the refusal does not name the version-keyed cache directory, which is the whole reason: $GOUT" ;;
esac
case "$GOUT" in
  *re-extract*) ok "the refusal states that the directory will not be re-extracted" ;;
  *) bad "AC3 — the refusal never says the directory will not be re-extracted: $GOUT" ;;
esac
case "$GOUT" in
  *"1.2.4"*) ok "the refusal names the derived next version, so the operator need not pick one (FR1, 0075)" ;;
  *) bad "FR1 — the refusal does not derive the next version from the remote's plugin.json: $GOUT" ;;
esac
# Anchored to the STEP that did not run and to HEAD, not to the word "push": the correct refusal
# message itself ends "nothing has been committed or pushed", so a grep for the word reds a
# passing implementation. Caught by this file's own first green run. The number moved from 7 to 8
# when 0114 inserted the authorisation step ahead of the tests; it is the push step that is meant.
case "$GOUT" in
  *"step 8"*) bad "AC3 — the push step ran; the refusal must come before it" ;;
  *) ok "the push step was never reached" ;;
esac
if [ "$(git -C "$CO" rev-parse HEAD)" = "$SHA" ] && git -C "$CO" diff --quiet; then
  ok "the refusal committed nothing and left plugin.json alone"
else
  bad "AC3 — the refusal moved HEAD or edited plugin.json; without --bump it may do neither"
fi

# --- NFR git: behind the remote reports and stops, resolving nothing ----------------------------
echo "0084 NFR git — a checkout behind the remote is reported, not resolved"
OTHER="$FIX/other"
git clone -q "$REMOTE" "$OTHER"
printf 'delta\n' > "$OTHER/README.md"
git -C "$OTHER" -c user.email=fixture@example.invalid -c user.name=fixture \
  commit -q -m "remote moved" -- README.md
git -C "$OTHER" push -q origin main
write_record "$INST" "1.2.2" "$SHA"
BST=0
BOUT="$(cd "$CO" && "$TOOL" --record "$FIX/record.json" --plugin "$KEY" --checkout "$CO" 2>&1)" || BST=$?
if [ "$BST" -ne 0 ]; then ok "a checkout behind the remote stops the chain"
else bad "NFR git — the chain ran on a checkout behind the remote, which is how a hand-picked version collided (0075)"; fi
case "$BOUT" in
  *behind*) ok "the report says the checkout is behind" ;;
  *) bad "NFR git — the stop does not say the checkout is behind: $BOUT" ;;
esac
if [ "$(git -C "$CO" rev-parse HEAD)" = "$SHA" ]; then
  ok "the chain resolved nothing itself — HEAD is untouched"
else
  bad "NFR git — the chain moved HEAD; resolving divergence is out of scope for this item"
fi

# --- AC5: the project's own record of the mechanism --------------------------------------------
# Anchored to the CLAIM, not to the document: a file-wide grep for `tools/release` would pass on a
# stray mention while the sentence carrying the warning was deleted.
echo "0084 AC5 — CLAUDE.md's release-chain paragraph names the script and warns about the success line"
if [ -f "$PROJ" ] && grep -qF 'tools/release' "$PROJ"; then
  ok "CLAUDE.md names tools/release"
else
  bad "AC5 — CLAUDE.md does not name tools/release, so the chain's only script is undiscoverable"
fi
if [ -f "$PROJ" ] && grep -qF 'is not evidence the bytes changed' "$PROJ"; then
  ok "CLAUDE.md states that the update's success line is not evidence the bytes changed"
else
  bad "AC5 — CLAUDE.md still lets a reader treat 'updated from x to y' as evidence; that line was true and the bytes were stale"
fi

# 0041: the standing release instruction refuses on an empty `## Unreleased` since FR9, so the
# paragraph a session reads before releasing has to say what to do about it, not only what to run.
echo "0041 — CLAUDE.md says what to do when the bump refuses on an empty ## Unreleased"
for phrase in 'refuses on an empty `## Unreleased`' 'add the notes there first' '`--no-behaviour-change` only when'; do
  if [ -f "$PROJ" ] && grep -qF -- "$phrase" "$PROJ"; then
    ok "CLAUDE.md says: $phrase"
  else
    bad "0041 — CLAUDE.md does not say '$phrase', so a session following it meets the refusal unprepared"
  fi
done

# --- 0114: the release is authorised BEFORE anything is written ---------------------------------
#
# WHY THESE CASES. `retro` Step 5 tells every session to run this chain, and an agent session has
# no terminal to answer on. The old step 7 tested `[ -r /dev/tty ]`, which is TRUE in an agent
# shell -- the device node exists and `access(2)` succeeds on every macOS process -- so the run
# took the PROMPT branch, printed a question nobody could answer, and died from the failing
# redirect under `set -e`: exit 1, no message, over a version bump step 6 had already committed.
# A half-released tree and an unexplained status. The fix is not a better terminal test but an
# earlier decision: authorisation is settled while `plugin.json` is unedited and HEAD is where it
# started, so every refusal leaves nothing behind.
#
# EACH CASE GETS ITS OWN FIXTURE. The 0084 cases above mutate one shared checkout in sequence and
# assert on its HEAD; a case here that commits and pushes would silently break them from a
# distance. `mk_case` is also the only fixture whose `tests/noop.test.sh` is executable, because
# these are the only cases that reach the suite step.

mk_case() { # <dir> -> CO2 REMOTE2 INST2 REC2 SHA2, local 1.2.3, installed 1.2.3, remote at 1.2.3
  _d="$1"
  CO2="$_d/checkout"; REMOTE2="$_d/remote.git"; INST2="$_d/install"; REC2="$_d/record.json"
  mkdir -p "$CO2/.claude-plugin" "$CO2/skills/demo" "$CO2/tests" "$INST2"
  printf '{\n  "name": "demo-plugin",\n  "version": "1.2.3"\n}\n' > "$CO2/.claude-plugin/plugin.json"
  printf 'alpha\n' > "$CO2/skills/demo/SKILL.md"
  printf 'beta\n'  > "$CO2/README.md"
  printf '#!/bin/sh\nexit 0\n' > "$CO2/tests/noop.test.sh"
  chmod +x "$CO2/tests/noop.test.sh"
  # 0041: a bump refuses on an empty `## Unreleased`, so every case that reaches a bump carries one
  # entry unless it sets MK_CHANGELOG to say otherwise.
  printf '%s' "${MK_CHANGELOG-$(printf '# Changelog\n\n## Unreleased\n\n- A fixture change.\n')}" > "$CO2/CHANGELOG.md"
  git init -q -b main "$CO2"
  git -C "$CO2" config user.email fixture@example.invalid
  git -C "$CO2" config user.name fixture
  git -C "$CO2" config commit.gpgsign false
  git -C "$CO2" add .claude-plugin/plugin.json skills/demo/SKILL.md README.md tests/noop.test.sh CHANGELOG.md
  git -C "$CO2" commit -q -m "fixture"
  SHA2="$(git -C "$CO2" rev-parse HEAD)"
  git init -q --bare -b main "$REMOTE2"   # see "$REMOTE" above (0233)
  git -C "$CO2" remote add origin "$REMOTE2"
  git -C "$CO2" push -q origin main
  git -C "$CO2" branch -q --set-upstream-to=origin/main main 2>/dev/null || true
  git -C "$CO2" archive "$SHA2" | tar -x -C "$INST2"
  cat > "$REC2" <<REC
{
  "version": 2,
  "plugins": {
    "$KEY": [
      {
        "scope": "user",
        "installPath": "$INST2",
        "version": "1.2.3",
        "installedAt": "2026-09-01T00:00:00.000Z",
        "lastUpdated": "2026-09-01T00:00:00.000Z",
        "gitCommitSha": "$SHA2"
      }
    ]
  }
}
REC
}

untouched() { # <checkout> <sha> -> true when HEAD is still <sha> and plugin.json is unedited
  [ "$(git -C "$1" rev-parse HEAD)" = "$2" ] && git -C "$1" diff --quiet -- .claude-plugin/plugin.json
}

# --- 0114 AC1: no --yes and a device that cannot be read ---------------------------------------
echo "0114 AC1 — a bump due, no --yes, and an unreadable confirm device: refused, tree untouched"
A1="$FIX/ac1"; mkdir -p "$A1"; mk_case "$A1"
A1ST=0
A1OUT="$("$TOOL" --bump --record "$REC2" --plugin "$KEY" --checkout "$CO2" \
          --confirm-device "$A1/there-is-no-device-here" 2>&1)" || A1ST=$?
if [ "$A1ST" -ne 0 ]; then ok "the run refuses when it cannot ask for the release"
else bad "AC1 — the run released without an answer; the confirmation is not wired to anything"; fi
case "$A1OUT" in
  *--yes*) ok "the refusal names --yes as the way to carry an approval already granted" ;;
  *) bad "AC1 — the refusal never names --yes, which is the whole recovery: $A1OUT" ;;
esac
# The bug this ticket is about was a NON-ZERO EXIT WITH NO MESSAGE, so a case asserting only the
# status would have passed on it unchanged.
case "$A1OUT" in
  *"$ME_RELEASE:"*) ok "the refusal says something, rather than dying silently under set -e" ;;
  *) bad "AC1 — the run exited with no message of its own, which is the defect verbatim: $A1OUT" ;;
esac
if untouched "$CO2" "$SHA2"; then
  ok "the refusal left HEAD unmoved and plugin.json unedited"
else
  bad "AC1 — the refusal stopped between the bump and the push: the state that needs a human"
fi

# --- 0114 AC2: the device answers n ------------------------------------------------------------
echo "0114 AC2 — a readable device answering n declines, and likewise leaves the tree as it was"
A2="$FIX/ac2"; mkdir -p "$A2"; mk_case "$A2"
printf 'n\n' > "$A2/answer"
A2ST=0
A2OUT="$("$TOOL" --bump --record "$REC2" --plugin "$KEY" --checkout "$CO2" \
          --confirm-device "$A2/answer" 2>&1)" || A2ST=$?
if [ "$A2ST" -ne 0 ]; then ok "an answered n refuses the release"
else bad "AC2 — the run released over an n; the answer is read but not acted on"; fi
case "$A2OUT" in
  *declin*) ok "the refusal says the release was declined" ;;
  *) bad "AC2 — the refusal does not say the release was declined: $A2OUT" ;;
esac
if untouched "$CO2" "$SHA2"; then
  ok "the decline left HEAD unmoved and plugin.json unedited"
else
  bad "AC2 — the decline fired after the bump was committed, which is the half-released state"
fi

# --- 0114 FR2: the third case -- a device that answers y --------------------------------------
# AC1 and AC2 drive two of the three outcomes FR2 requires to be distinguishable. Asserting only
# those two would leave a `confirm_release` that treats every readable answer as a refusal green,
# which is the same class of unfalsifiable guard the negative cases above avoid.
echo "0114 FR2 — a readable device answering y authorises, and the run proceeds past step 5"
A2Y="$FIX/ac2-yes"; mkdir -p "$A2Y"; mk_case "$A2Y"
printf 'y\n' > "$A2Y/answer"
A2YOUT="$("$TOOL" --bump --record "$REC2" --plugin "$KEY" --checkout "$CO2" \
           --confirm-device "$A2Y/answer" 2>&1)" || true
case "$A2YOUT" in
  *"step 6"*) ok "an answered y carries the run past the authorisation step" ;;
  *) bad "FR2 — a y was read and the run still stopped at step 5: $A2YOUT" ;;
esac
case "$A2YOUT" in
  *"$A2Y/answer"*) ok "the run names the device the answer came from" ;;
  *) bad "FR2 — the run does not say where the answer was read: $A2YOUT" ;;
esac

# --- 0114 AC3: the device test that returns true in the environment it excluded -----------------
# Anchored to the CONSTRUCT, not to a message: the defect is that `[ -r /dev/tty ]` is true in an
# agent shell, so every message-level guard passes while it is still there.
echo "0114 AC3 — whether a terminal can answer is not decided by testing the device node"
if grep -qF '[ -r /dev/tty ]' "$TOOL"; then
  bad "AC3 — tools/release still tests the device node; that test is TRUE in an agent shell, which is how the run reached a prompt nobody could answer"
else
  ok "the device-node test is gone; the read is attempted and its failure handled"
fi
# ... and the grep can fail, or it would pass on a tool that had been deleted.
TTYMUT="$FIX/release-tty-reintroduced"
{ cat "$TOOL"; printf '%s\n' '# elif [ -r /dev/tty ]; then'; } > "$TTYMUT"
if grep -qF '[ -r /dev/tty ]' "$TTYMUT"; then
  ok "reintroducing the construct is caught by that grep"
else
  bad "AC3 — the grep did not see the construct in a file that contains it; the case proves nothing"
fi

# --- 0114 AC4: --yes carries the approval and nothing is asked ---------------------------------
# Driven as a FULL RUN through the push, with `claude` filtered out of PATH so step 9 takes its
# `skipped` branch -- the option the QA plan offered, and the one taken. The fixture's remote is
# the bare repo built above, so nothing is pushed anywhere real and `claude` is never invoked.
# The run's final status is non-zero and that is CORRECT: the fixture's install directory was
# never re-extracted, so the byte comparison legitimately fails against the bump commit. Every
# assertion here is on the message, per this file's own rule.
echo "0114 AC4 — with --yes the run reaches the push without asking anything"
NOCLAUDE=""
OIFS="$IFS"; IFS=:
for d in $PATH; do
  [ -n "$d" ] || d="."
  [ -x "$d/claude" ] && continue
  NOCLAUDE="${NOCLAUDE:+$NOCLAUDE:}$d"
done
IFS="$OIFS"
if PATH="$NOCLAUDE" command -v claude >/dev/null 2>&1; then
  bad "AC4 — could not build a PATH without \`claude\`; the case would have run the real install chain, so it is refused rather than weakened"
else
  A4="$FIX/ac4"; mkdir -p "$A4"; mk_case "$A4"
  A4ST=0
  A4OUT="$(PATH="$NOCLAUDE" "$TOOL" --bump --yes --record "$REC2" --plugin "$KEY" \
            --checkout "$CO2" --confirm-device "$A4/there-is-no-device-here" 2>&1)" || A4ST=$?
  case "$A4OUT" in
    *"[y/N]"*) bad "AC4 — the run prompted despite --yes: $A4OUT" ;;
    *) ok "nothing was prompted for" ;;
  esac
  case "$A4OUT" in
    *"no terminal"*) bad "AC4 — the run refused for want of a terminal despite --yes: $A4OUT" ;;
    *) ok "no refusal was raised for want of a terminal" ;;
  esac
  case "$A4OUT" in
    *"pushed to origin/main"*) ok "the run reached the push" ;;
    *) bad "AC4 — the run never reached the push: $A4OUT" ;;
  esac
  # FR5: the log must not lose where the authorisation came from, since it is now granted
  # earlier than the push rather than at it.
  case "$A4OUT" in
    *authoris*) ok "the run says where the release was authorised" ;;
    *) bad "FR5 — nothing in the run names where the release authorisation came from: $A4OUT" ;;
  esac
  case "$A4OUT" in
    *"no \`claude\` on PATH"*) ok "step 9 took its skipped branch, so no real install was touched" ;;
    *) bad "AC4 — the run did not take the no-claude branch; it may have shelled out for real: $A4OUT" ;;
  esac
  # Both halves matter: the remote must have MOVED (it starts at $SHA2, so an equality check
  # alone passes on a run that did nothing at all) and it must hold exactly what HEAD holds.
  R2="$(git -C "$REMOTE2" rev-parse main)"
  if [ "$R2" != "$SHA2" ] && [ "$R2" = "$(git -C "$CO2" rev-parse HEAD)" ]; then
    ok "the fixture's bare remote advanced to the commit HEAD holds"
  else
    bad "AC4 — the push did not reach the fixture remote"
  fi
fi

# --- 0041 — the bump promotes ## Unreleased, and refuses an empty one ----------------------------
if PATH="$NOCLAUDE" command -v claude >/dev/null 2>&1; then
  bad "0041 — could not build a PATH without \`claude\`; the cases would run the real install chain"
else
  echo "0041 AC13 — --bump moves the Unreleased entries under the new version, in the bump commit"
  C13="$FIX/c13"; mkdir -p "$C13"; mk_case "$C13"
  C13ST=0
  C13OUT="$(PATH="$NOCLAUDE" "$TOOL" --bump --yes --record "$REC2" --plugin "$KEY" \
             --checkout "$CO2" --confirm-device "$C13/none" 2>&1)" || C13ST=$?
  CL="$(cat "$CO2/CHANGELOG.md")"
  VER_SEC="$(awk '/^## 1\.2\.4 — / { v = 1; next } /^## / { v = 0 } v' "$CO2/CHANGELOG.md")"
  UNREL="$(awk '/^## Unreleased/ { u = 1; next } /^## / { u = 0 } u' "$CO2/CHANGELOG.md" | grep . || true)"
  case "$CL" in
    *"## 1.2.4 — $(date -u +%Y-%m-%d)"*) ok "the version section is headed with the new version and today's date" ;;
    *) bad "0041 AC13 — no '## 1.2.4 — <date>' heading after the bump: $CL" ;;
  esac
  case "$VER_SEC" in
    *"- A fixture change."*) ok "the Unreleased entry sits under the new version" ;;
    *) bad "0041 AC13 — the entry is not under the version section: [$VER_SEC] in $CL" ;;
  esac
  case "$CL" in
    *"## Unreleased"*) ok "## Unreleased is still present" ;;
    *) bad "0041 AC13 — the bump removed ## Unreleased: $CL" ;;
  esac
  if [ -z "$UNREL" ]; then ok "and is empty"; else bad "0041 AC13 — ## Unreleased still holds: $UNREL"; fi
  BUMPED="$(git -C "$CO2" log -1 --name-only --format=%s)"
  case "$BUMPED" in
    *"Bump the plugin version to 1.2.4"*CHANGELOG.md*) ok "the CHANGELOG edit is in the bump commit" ;;
    *) bad "0041 AC13 — the bump commit does not carry CHANGELOG.md: $BUMPED" ;;
  esac
  if git -C "$CO2" diff --quiet -- CHANGELOG.md; then ok "nothing of it is left uncommitted"; else bad "0041 AC13 — CHANGELOG.md left dirty"; fi

  # AC13 says "those entries", plural, and the case above carries one, so promoting only the first
  # entry was invisible. This one holds two above an already-released section, which must survive.
  echo "0041 AC13 — every Unreleased entry moves, above the previous release, which is left unchanged"
  C13P="$FIX/c13p"; mkdir -p "$C13P"
  MK_CHANGELOG="$(printf '# Changelog\n\n## Unreleased\n\n- The first fixture change.\n- The second fixture change.\n\n## 1.2.3 — 2026-01-01\n\n- An already released change.\n\n### Did not change\n\nThe fixture release section.\n')" mk_case "$C13P"
  awk '/^## 1\.2\.3 — /{ s = 1 } s' "$CO2/CHANGELOG.md" > "$C13P/old-before.md"
  C13PST=0
  C13POUT="$(PATH="$NOCLAUDE" "$TOOL" --bump --yes --record "$REC2" --plugin "$KEY" \
              --checkout "$CO2" --confirm-device "$C13P/none" 2>&1)" || C13PST=$?
  VER_SEC="$(awk '/^## 1\.2\.4 — / { v = 1; next } /^## / { v = 0 } v' "$CO2/CHANGELOG.md")"
  for entry in '- The first fixture change.' '- The second fixture change.'; do
    case "$VER_SEC" in
      *"$entry"*) ok "under the new version: $entry" ;;
      *) bad "0041 AC13 — not every Unreleased entry moved, missing: $entry in [$VER_SEC] / $C13POUT" ;;
    esac
  done
  NEW_AT="$(grep -n '^## 1\.2\.4 — ' "$CO2/CHANGELOG.md" | cut -d: -f1)"
  OLD_AT="$(grep -n '^## 1\.2\.3 — ' "$CO2/CHANGELOG.md" | cut -d: -f1)"
  if [ -n "$NEW_AT" ] && [ -n "$OLD_AT" ] && [ "$NEW_AT" -lt "$OLD_AT" ]; then
    ok "the new version sits above the previous release"
  else
    bad "0041 AC13 — the new version is not above 1.2.3 (lines '$NEW_AT', '$OLD_AT')"
  fi
  if awk '/^## 1\.2\.3 — /{ s = 1 } s' "$CO2/CHANGELOG.md" | cmp -s - "$C13P/old-before.md"; then
    ok "and the previous release section is byte-unchanged"
  else
    bad "0041 AC13 — the bump changed the 1.2.3 section: $(awk '/^## 1\.2\.3 — /{ s = 1 } s' "$CO2/CHANGELOG.md" | diff "$C13P/old-before.md" - | head -4 | tr '\n' ' ')"
  fi

  echo "0041 AC14 — an empty Unreleased refuses before step 5; nothing committed, pushed or edited"
  C14="$FIX/c14"; mkdir -p "$C14"
  MK_CHANGELOG="$(printf '# Changelog\n\n## Unreleased\n')" mk_case "$C14"
  cp "$CO2/CHANGELOG.md" "$C14/before.md"
  C14ST=0
  C14OUT="$(PATH="$NOCLAUDE" "$TOOL" --bump --yes --record "$REC2" --plugin "$KEY" \
             --checkout "$CO2" --confirm-device "$C14/none" 2>&1)" || C14ST=$?
  if [ "$C14ST" -ne 0 ]; then ok "exits non-zero"; else bad "0041 AC14 — an empty Unreleased released anyway: $C14OUT"; fi
  case "$C14OUT" in
    *"step 5/9"*) bad "0041 AC14 — the refusal came at or after step 5: $C14OUT" ;;
    *) ok "the refusal comes before step 5" ;;
  esac
  case "$C14OUT" in
    *"--no-behaviour-change"*) ok "and names the flag that releases with no behaviour change" ;;
    *) bad "0041 AC14 — the refusal does not name --no-behaviour-change: $C14OUT" ;;
  esac
  if untouched "$CO2" "$SHA2" && cmp -s "$C14/before.md" "$CO2/CHANGELOG.md" && \
     [ "$(git -C "$REMOTE2" rev-parse main)" = "$SHA2" ]; then
    ok "HEAD, plugin.json, CHANGELOG.md and the remote are all as they were"
  else
    bad "0041 AC14 — the refusal left something changed"
  fi

  echo "0041 AC14 — with --no-behaviour-change the version section carries the explicit line"
  C14B="$FIX/c14b"; mkdir -p "$C14B"
  MK_CHANGELOG="$(printf '# Changelog\n\n## Unreleased\n')" mk_case "$C14B"
  C14BST=0
  C14BOUT="$(PATH="$NOCLAUDE" "$TOOL" --bump --yes --no-behaviour-change --record "$REC2" --plugin "$KEY" \
              --checkout "$CO2" --confirm-device "$C14B/none" 2>&1)" || C14BST=$?
  VER_SEC="$(awk '/^## 1\.2\.4 — / { v = 1; next } /^## / { v = 0 } v' "$CO2/CHANGELOG.md")"
  case "$VER_SEC" in
    *"No behaviour change — internal guards and records only."*) ok "the version section says there is no behaviour change" ;;
    *) bad "0041 AC14 — the no-change line is not in the version section: $(cat "$CO2/CHANGELOG.md") / $C14BOUT" ;;
  esac
fi

# --- 0276 AC10 — the bump regenerates the superseded-scripts list ---------------------------------
if PATH="$NOCLAUDE" command -v claude >/dev/null 2>&1; then
  bad "0276 — could not build a PATH without \`claude\`; the cases would run the real install chain"
else
  unset MK_CHANGELOG
  LIST_PATH="skills/queue/superseded-scripts.txt"
  add_templates() { # two committed versions of one template, pushed, with no list yet
    mkdir -p "$CO2/skills/queue/templates"
    for v in one two; do
      printf '#!/bin/sh\necho %s\n' "$v" > "$CO2/skills/queue/templates/claim"
      chmod +x "$CO2/skills/queue/templates/claim"
      git -C "$CO2" add skills/queue; git -C "$CO2" update-index --chmod=+x skills/queue/templates/claim
      git -C "$CO2" commit -q -m "template $v"
    done
    git -C "$CO2" push -q origin main
    SHA2="$(git -C "$CO2" rev-parse HEAD)"
  }
  echo "0276 AC10 — --bump commits the regenerated list in the bump commit"
  L1="$FIX/list"; mkdir -p "$L1"; mk_case "$L1"; add_templates
  L1OUT="$(PATH="$NOCLAUDE" "$TOOL" --bump --yes --record "$REC2" --plugin "$KEY" \
            --checkout "$CO2" --confirm-device "$L1/none" 2>&1)" || true
  case "$(git -C "$CO2" log -1 --name-only --format=%s)" in
    *"Bump the plugin version to 1.2.4"*"$LIST_PATH"*) ok "the bump commit carries the list" ;;
    *) bad "0276 AC10 — the bump commit does not carry $LIST_PATH: $L1OUT" ;;
  esac
  WANT="$(for v in one two; do printf 'claim %s\n' "$(printf '#!/bin/sh\necho %s\n' "$v" | git hash-object --stdin)"; done | LC_ALL=C sort)"
  if [ "$(cat "$CO2/$LIST_PATH" 2>/dev/null)" = "$WANT" ]; then ok "the list holds both template versions"
  else bad "0276 AC10 — the list is not both versions of claim: $(cat "$CO2/$LIST_PATH" 2>&1)"; fi
  if [ -z "$(git -C "$CO2" status --porcelain)" ]; then ok "nothing is left uncommitted"
  else bad "0276 AC10 — the release left the tree dirty: $(git -C "$CO2" status --porcelain)"; fi

  echo "0276 AC10 — a shallow checkout is refused at step 4, before anything is authorised or written"
  L2="$FIX/list-shallow"; mkdir -p "$L2"; mk_case "$L2"; add_templates
  git clone -q --no-local --depth 1 "$REMOTE2" "$L2/shallow"
  L2ST=0
  L2OUT="$(PATH="$NOCLAUDE" "$TOOL" --bump --yes --record "$REC2" --plugin "$KEY" \
            --checkout "$L2/shallow" --confirm-device "$L2/none" 2>&1)" || L2ST=$?
  if [ "$L2ST" -eq 3 ]; then ok "exits 3"; else bad "0276 AC10 — exit $L2ST, not 3: $L2OUT"; fi
  case "$L2OUT" in
    *"step 5/9"*) bad "0276 AC10 — the refusal came at or after step 5: $L2OUT" ;;
    *"step 4/9"*"git fetch --unshallow"*) ok "refused at step 4, naming git fetch --unshallow" ;;
    *) bad "0276 AC10 — the refusal does not name git fetch --unshallow at step 4: $L2OUT" ;;
  esac
  if untouched "$L2/shallow" "$SHA2" && [ -z "$(git -C "$L2/shallow" status --porcelain)" ]; then
    ok "HEAD, plugin.json and the tree are unchanged"
  else bad "0276 AC10 — the refusal left something changed"; fi
fi

# --- every install record is updated and verified, not only the user one ------------------------
#
# WHY. On 2026-11-18 this repo enabled the plugin in its own committed settings, so the record
# held two entries: `user` and `project` (for this checkout). Step 9's bare `claude plugin update`,
# run from inside the checkout, moved only the project entry; verify read only the user entry and
# failed, and the user entry -- what every other project loads -- stayed one release behind until
# it was updated by hand. Read the other way, a project entry verify never looked at could go
# stale with a clean verify. So the chain updates EACH recorded install at its own scope, and
# verify checks each one.

write_two_records() { # <project-dir> <project-sha> -> two entries, user at $SHA, project at <sha>
  cat > "$FIX/record.json" <<REC
{
  "version": 2,
  "plugins": {
    "$KEY": [
      { "scope": "user", "installPath": "$INST", "version": "9.9.9",
        "installedAt": "2026-09-01T00:00:00.000Z", "lastUpdated": "2026-09-01T00:00:00.000Z",
        "gitCommitSha": "$SHA" },
      { "scope": "project", "projectPath": "$1", "installPath": "$INST", "version": "9.9.9",
        "installedAt": "2026-09-01T00:00:00.000Z", "lastUpdated": "2026-09-01T00:00:00.000Z",
        "gitCommitSha": "$2" }
    ]
  }
}
REC
}

echo "multi-record — a stale project entry fails verify even when the user entry is current"
PROJ_DIR="$FIX/a-project"; mkdir -p "$PROJ_DIR"
write_two_records "$PROJ_DIR" "$OTHER_SHA"
verify
if [ "$VST" -ne 0 ]; then ok "verify fails"
else bad "multi-record — verify passed over a stale project entry: $VOUT"; fi
case "$VOUT" in
  *"project"*"$PROJ_DIR"*"$OTHER_SHA"*) ok "the failure names the project entry, its path and its stale sha" ;;
  *) bad "multi-record — the failure does not name the stale project entry: $VOUT" ;;
esac

echo "multi-record — both entries current verifies clean and reports each"
write_two_records "$PROJ_DIR" "$SHA"
verify
if [ "$VST" -eq 0 ]; then ok "verify passes"
else bad "multi-record — two current entries failed verify: $VOUT"; fi
case "$VOUT" in
  *"user"*"project"*"$PROJ_DIR"*) ok "the report names both entries" ;;
  *) bad "multi-record — the report does not name both entries: $VOUT" ;;
esac

echo "multi-record — an entry for a project directory that no longer exists is skipped, not failed"
write_two_records "$FIX/a-project-that-was-deleted" "$OTHER_SHA"
verify
if [ "$VST" -eq 0 ]; then ok "verify passes on the user entry alone"
else bad "multi-record — a record for a deleted project failed verify: $VOUT"; fi
case "$VOUT" in
  *skipped*"a-project-that-was-deleted"*) ok "and says it skipped that entry" ;;
  *) bad "multi-record — the skipped entry is not reported: $VOUT" ;;
esac

# A full run with a FAKE `claude` first on PATH (and the real one filtered out, as above), which
# logs each call and the directory it ran in. Nothing real is installed or updated.
if PATH="$NOCLAUDE" command -v claude >/dev/null 2>&1; then
  bad "multi-record — could not build a PATH without the real \`claude\`; refused rather than weakened"
else
  echo "multi-record — step 9 updates every recorded install at its own scope"
  # An assignment prefixed to a function call outlives the call in sh, so an earlier case's empty
  # MK_CHANGELOG would otherwise stop this run at step 4.
  unset MK_CHANGELOG
  MU="$FIX/mu"; mkdir -p "$MU/bin" "$MU/proj"; mk_case "$MU"
  cat > "$MU/bin/claude" <<'FAKE'
#!/bin/sh
printf '%s | %s\n' "$PWD" "$*" >> "$FAKE_CLAUDE_LOG"
FAKE
  chmod +x "$MU/bin/claude"
  python3 - "$REC2" "$KEY" "$MU/proj" "$INST2" <<'PY'
import json, sys
rec, key, proj, inst = sys.argv[1:]
d = json.load(open(rec))
d["plugins"][key].append({"scope": "project", "projectPath": proj, "installPath": inst,
                          "version": "1.2.3", "gitCommitSha": "x"})
json.dump(d, open(rec, "w"))
PY
  MUST=0
  MUOUT="$(FAKE_CLAUDE_LOG="$MU/calls.log" PATH="$MU/bin:$NOCLAUDE" "$TOOL" --bump --yes \
            --record "$REC2" --plugin "$KEY" --checkout "$CO2" --confirm-device "$MU/none" 2>&1)" || MUST=$?
  CALLS="$(cat "$MU/calls.log" 2>/dev/null || true)"
  case "$CALLS" in
    *"plugin update --scope user $KEY"*) ok "the user install is updated at --scope user" ;;
    *) bad "multi-record — no user-scope update; calls: [$CALLS] / $MUOUT" ;;
  esac
  case "$CALLS" in
    *"$MU/proj | plugin update --scope project $KEY"*) ok "the project install is updated at --scope project, from its own directory" ;;
    *) bad "multi-record — no project-scope update from $MU/proj; calls: [$CALLS] / $MUOUT" ;;
  esac
fi

# --- 0064 S2 (was 0157): verify compares against the RELEASED commit, never HEAD ----------------
# A release is followed within minutes by backlog commits -- claims, hand-offs -- and by unreleased
# work. Comparing the install against HEAD reds on every one of them, over a correct install. So a
# `verify` given no --commit compares each install against the commit it was released at: the
# record's gitCommitSha, or the bump commit for its version when that sha is not in the checkout.
# Its own clone, so the commits added here move no HEAD the cases above rely on.
S2="$FIX/s2"
git clone -q "$CO" "$S2/co"
S2INST="$S2/install"
mkdir -p "$S2INST"
git -C "$S2/co" archive "$SHA" | tar -x -C "$S2INST"
s2_commit() { # <message> <path>...
  _m="$1"; shift
  git -C "$S2/co" -c user.email=fixture@example.invalid -c user.name=fixture add -- "$@"
  git -C "$S2/co" -c user.email=fixture@example.invalid -c user.name=fixture commit -q -m "$_m" -- "$@"
}
s2_verify() { # no --commit: the default is what is under test
  VST=0
  VOUT="$("$TOOL" verify --record "$FIX/record.json" --plugin "$KEY" --checkout "$S2/co" 2>&1)" || VST=$?
}

echo "0064 AC6 — a commit touching only the backlog after a release does not red verify"
mkdir -p "$S2/co/.claude/backlog/items" "$S2/co/.backlog" "$S2/co/.tickets/items"
printf 'claimed\n' > "$S2/co/.claude/backlog/QUEUE.md"
printf 'claimed\n' > "$S2/co/.claude/backlog/items/0001-x.md"
printf 'claimed\n' > "$S2/co/.tickets/QUEUE.md"
printf 'claimed\n' > "$S2/co/.backlog/QUEUE.md"
s2_commit "Claim 0001" .claude/backlog/QUEUE.md .claude/backlog/items/0001-x.md .backlog/QUEUE.md .tickets/QUEUE.md
write_record "$S2INST" "1.2.3" "$SHA"
s2_verify
if [ "$VST" -eq 0 ]; then ok "verify passes after a backlog-only commit"
else bad "AC6 — verify red over a correct install after a backlog commit: $VOUT"; fi
case "$VOUT" in
  *"compared  $SHA"*) ok "the report names the commit it compared against" ;;
  *) bad "AC6 — the report does not name the compared commit $SHA: $VOUT" ;;
esac
case "$VOUT" in
  *"compared  $SHA"*gitCommitSha*) ok "the report says why that commit: the recorded gitCommitSha" ;;
  *) bad "AC6 — the report does not say why it compared against $SHA: $VOUT" ;;
esac
case "$VOUT" in
  *"excluded  .claude/backlog/ .backlog/ .tickets/"*) ok "the report names the backlog directories it excluded" ;;
  *) bad "AC6 / FR6 — the report does not say the backlog is excluded: $VOUT" ;;
esac

echo "0064 FR6 — named explicitly, a commit differing from the install only in the backlog verifies"
# The default above never reaches the exclusion: the released tree has no backlog commit in it.
# An explicit --commit at the claim commit does, and the record names that commit too.
S2_CLAIM="$(git -C "$S2/co" rev-parse HEAD)"
write_record "$S2INST" "1.2.3" "$S2_CLAIM"
VST=0
VOUT="$("$TOOL" verify --record "$FIX/record.json" --plugin "$KEY" --checkout "$S2/co" \
          --commit "$S2_CLAIM" 2>&1)" || VST=$?
if [ "$VST" -eq 0 ]; then ok "the backlog paths the install lacks are excluded, not reported missing"
else bad "FR6 — backlog paths failed verify: $VOUT"; fi
case "$VOUT" in
  *"--commit"*) ok "the report says the compared commit was named by --commit" ;;
  *) bad "observability — the report does not say --commit chose the commit: $VOUT" ;;
esac
write_record "$S2INST" "1.2.3" "$SHA"

echo "0064 AC7 — an unreleased skills/ commit does not red verify; an altered install does"
printf 'alpha, unreleased\n' > "$S2/co/skills/demo/SKILL.md"
s2_commit "Unreleased skill change" skills/demo/SKILL.md
s2_verify
if [ "$VST" -eq 0 ]; then ok "verify passes over an unreleased skills/ commit"
else bad "AC7 — verify compared against HEAD, not the released commit: $VOUT"; fi
printf 'tampered\n' > "$S2INST/skills/demo/SKILL.md"
s2_verify
if [ "$VST" -ne 0 ]; then ok "verify fails once the install is altered"
else bad "AC7 — an altered install verified clean: $VOUT"; fi
case "$VOUT" in
  *"differs  skills/demo/SKILL.md"*) ok "the failure names the altered path" ;;
  *) bad "AC7 — the failure does not name skills/demo/SKILL.md: $VOUT" ;;
esac
git -C "$CO" show "$SHA:skills/demo/SKILL.md" > "$S2INST/skills/demo/SKILL.md"

echo "0064 FR5 — a gitCommitSha carrying a different version than the record fails the record check"
# With the compared commit taken from the record, "the record equals it" holds by construction; the
# second assertion is that the recorded sha carries the recorded version.
write_record "$S2INST" "1.2.4" "$SHA"
s2_verify
if [ "$VST" -ne 0 ]; then ok "verify fails over a record whose halves disagree"
else bad "FR5 — a sha carrying 1.2.3 under a recorded 1.2.4 verified clean: $VOUT"; fi
case "$VOUT" in
  *"record    FAILED"*"1.2.3"*"1.2.4"*) ok "the record failure names both versions" ;;
  *) bad "FR5 — the record failure does not name 1.2.3 and 1.2.4: $VOUT" ;;
esac

echo "0064 FR5 — a gitCommitSha the checkout lacks falls back to the bump commit for the version"
write_record "$S2INST" "1.2.3" "$OTHER_SHA"
s2_verify
case "$VOUT" in
  *"compared  $SHA"*"bump commit"*) ok "the bump commit for 1.2.3 is compared, and named as such" ;;
  *) bad "FR5 — no fallback to the bump commit for the recorded version: $VOUT" ;;
esac
case "$VOUT" in
  *"bytes     ok"*) ok "the bytes still match the bump commit" ;;
  *) bad "FR5 — the bytes were not compared against the bump commit: $VOUT" ;;
esac
if [ "$VST" -ne 0 ]; then ok "the unusable record still fails its own assertion"
else bad "FR5 — a gitCommitSha absent from the checkout verified clean: $VOUT"; fi

echo "0064 FR5 — a recorded version no commit carries refuses, naming the version"
write_record "$S2INST" "7.7.7" "$OTHER_SHA"
s2_verify
if [ "$VST" -ne 0 ]; then ok "verify refuses"
else bad "FR5 — an unreleasable version verified clean: $VOUT"; fi
case "$VOUT" in
  *"7.7.7"*"--commit"*) ok "the refusal names the version and the --commit way out" ;;
  *) bad "FR5 — the refusal does not name 7.7.7 and --commit: $VOUT" ;;
esac

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
TALLIED=1
[ "$FAIL" -eq 0 ]
