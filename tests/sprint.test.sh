#!/bin/sh
#
# Guard for the sprint skill and the stage outcome schema (0039).
#
# WHY THIS EXISTS:
#
# The supervisor's failure mode is SILENTLY DRIVING THE WRONG THING, and prose cannot be red. Two
# halves of this file answer that in different ways, and neither covers the other.
#
#   the schema, behaviourally    A stage's outcome is the supervisor's ONLY input from it, so a
#                                shape that admits a dropped ticket admits a dropped verdict. The
#                                envelope-over-array cases below are the whole of AC2 and AC3:
#                                three tickets with three different verdicts must survive, and a
#                                SINGULAR object -- the shape a schema written for one ticket
#                                would have -- must be refused rather than read as one ticket.
#
#   the invocation, as prose     Everything else the supervisor does is an instruction to a
#                                session, and the only reachable property of an instruction is
#                                that it is present. These cases are greps, and they are honest
#                                about being greps: they prove the rule is written down, never
#                                that a session obeyed it.
#
# THE ONE CASE THAT IS NEITHER -- AC22's probe. It launches a real `claude -p --json-schema` and
# asserts the fixed object comes back. That is the untested premise under AC1 (can this repo's
# own tooling dispatch a nested session at all), and it is the only case here that exercises the
# REAL validator rather than tools/validate-json-schema.py. It costs about three seconds and a
# fraction of a cent. Where no CLI is present it SKIPS LOUDLY with a named reason and the file
# still exits zero -- a skip that reads as a pass is the failure AC22 exists to catch, arriving
# from inside the guard.
#
# WHAT THE SCHEMA CASES CANNOT SEE. They run against tools/validate-json-schema.py, which
# implements the JSON Schema subset this schema uses and nothing more. A document it accepts is
# not thereby proven to pass the CLI's own validator; the probe is what touches that. The
# mutation cases below are what stop the validator itself from being wired to nothing.
#
# Every fixture is AUTHORED here, never copied from a real outcome or a real backlog
# (testing-conventions.md, the fixture rule).
#
# Usage:  tests/sprint.test.sh
#
# Requires: sh, python3, grep. `claude` optional -- the probe skips loudly without it.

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

SKILL="$ROOT/skills/sprint/SKILL.md"
SCHEMA="$ROOT/skills/sprint/outcome.schema.json"
VALIDATE="$ROOT/tools/validate-json-schema.py"
README="$ROOT/README.md"
VERIFY="$ROOT/skills/verify/SKILL.md"

PASS=0
FAIL=0
SKIP=0
# 0165 FR1 — every FAIL line is kept for re-printing above the tally. See the block at the foot of
# this file for why a variable rather than a temp file.
FAILED_LINES=""
ok()   { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad()  { FAIL=$((FAIL+1)); FAILED_LINES="$FAILED_LINES  FAIL $1
"; printf '  FAIL %s\n' "$1"; }
skip() { SKIP=$((SKIP+1)); printf '  SKIP %s\n' "$1"; }

FIX=""
cleanup() { [ -n "$FIX" ] && rm -rf "$FIX"; return 0; }
trap 'announce_abort cleanup' EXIT
trap cleanup INT TERM
FIX="$(mktemp -d)"

# valid <document-file> — 0 when the document satisfies the schema, 1 when it does not.
#
# Exit 2 is the validator's USAGE/UNREADABLE code and is deliberately not folded into either
# answer. Folding it in is how the first run of this file passed: with no schema on disk every
# "is refused" case saw a non-zero exit and read it as a correct refusal, so the whole refusal
# half was green against a schema that did not exist. A harness failure has to be loud in the
# harness's own terms (testing-conventions.md, a helper that establishes a precondition).
valid() {
  python3 "$VALIDATE" "$SCHEMA" "$1" >/dev/null 2>&1
  case $? in
    0) return 0 ;;
    1) return 1 ;;
    *) printf '  HARNESS the validator could not run against %s: %s\n' "$1" "$(why "$1")" >&2
       # Counted as a failure, so it is re-printed as one too (0165 FR1) -- otherwise the tally
       # reports a failure the re-print block cannot name, which is the exact defect 0165 is about.
       FAIL=$((FAIL+1))
       FAILED_LINES="$FAILED_LINES  HARNESS the validator could not run against $1
"
       return 0 ;;   # never report a harness failure as a refusal
  esac
}

# why <document-file> — the validator's reasons, for a failure message that says what was wrong.
why() { python3 "$VALIDATE" "$SCHEMA" "$1" 2>&1 || true; }

# section <file> <heading-text> — the body under that `## ` heading, up to the next `## `, with
# all whitespace flattened to single spaces.
#
# TWO DEFECTS, ONE HELPER, and the second is why it flattens.
#
# SCOPE. A criterion written about one step of the skill is not satisfied by the phrase appearing
# in some other step. Three cases here asserted with a whole-file grep and so measured something
# NEXT TO the defect they name (the 2026-09-06 QA pass): AC21's `findings-parked count` occurs
# three times, twice in Step 4 describing the schema envelope, so deleting it from the report step -- the
# report step the criterion is written about -- left the suite green. Same for AC16's citation,
# which Step 7 also carries. Extracting the section first is the fix, and AC20's guard below was
# already doing it.
#
# FLATTENING. `grep` is line-based, so an asserted phrase that straddles a line break cannot be
# matched AT ALL, and reflowing a paragraph is then a breaking change to a guard (CLAUDE.md).
# AC20's comment records that arriving as a red against a correct implementation. Flattening the
# section before matching removes the whole class: the assertion is about what the section SAYS,
# and where the words wrap is not part of the criterion.
section() {
  awk -v want="$2" '
    index($0, "## " want) == 1 { inside = 1; next }
    /^## / { inside = 0 }
    inside
  ' "$1" 2>/dev/null | tr '\n' ' ' | tr -s ' '
}

# says <file> <heading-text> <phrase> — 0 when that section states that phrase.
says() { section "$1" "$2" | grep -qF -- "$3"; }

# The same, case-insensitively, for a phrase that may open a sentence or a bolded bullet.
#
# WHY A SECOND HELPER. A presence grep pins one casing, so an assertion written before the prose it
# will match reds a guard whose subject is present and correct — `how many tickets` against a bullet
# opening `**How many tickets**`, which is 0130 AC3 failing on a correct skill
# (testing-conventions.md, the mirror of the absence-grep casing trap). Normalise in the MATCHER,
# never by choosing the prose to suit the guard.
says_ci() { section "$1" "$2" | grep -qiF -- "$3"; }

# ------------------------------------------------------------------------------------------------
echo "AC2 — the schema is a single committed file that parses"

if [ -f "$SCHEMA" ]; then
  ok "skills/sprint/outcome.schema.json exists"
else
  bad "skills/sprint/outcome.schema.json is missing — FR13's single source has no file"
fi

if [ -f "$SCHEMA" ] && python3 -c "import json,sys; json.load(open(sys.argv[1]))" "$SCHEMA" 2>/dev/null; then
  ok "the schema parses as JSON"
else
  bad "the schema does not parse as JSON — the CLI would reject it at dispatch"
fi

echo "0151 AC1 — the schema carries no top-level \$schema key"
# The CLI rejects that key with "no schema with key or ref https://json-schema.org/draft/2020-12/schema",
# exit 1, empty stdout — every dispatch fails before the stage session starts. Red-making change: restoring line 2.
if [ -f "$SCHEMA" ] && python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); sys.exit(1 if "$schema" in d else 0)' "$SCHEMA" 2>/dev/null; then
  ok 'outcome.schema.json has no top-level $schema key'
else
  bad '0151 AC1 — outcome.schema.json has a $schema key; the CLI rejects it and every sprint dispatch fails before a session starts'
fi

echo "0151 AC2 — Step 1 probe names outcome.schema.json, not an inline schema"
# A probe using a broken schema file must catch it at Step 1, not at the first real dispatch.
# Red-making change: the inline schema in today'"'"'s probe.
if section "$SKILL" "Step 1" | grep -qF 'outcome.schema.json'; then
  ok "Step 1's probe names the schema file (not an inline schema)"
else
  bad "0151 AC2 — Step 1's probe still uses an inline schema; a broken schema file is caught only at the first real dispatch, not the probe"
fi

echo "0151 NFR — Step 1 notes why the schema carries no top-level key"
# Without this note, the key gets restored as tidying. Guard on the phrase to red when the note is removed.
if section "$SKILL" "Step 1" | grep -qF 'no top-level'; then
  ok "Step 1 notes the reason the schema key is absent"
else
  bad "0151 NFR — Step 1 carries no note about the absent top-level key; it will be restored as tidying"
fi

# The schema lives in exactly one file. A second copy is the divergence FR13 exists to prevent,
# and it is found by looking for the envelope's own field names outside that file rather than by
# a hand-written list of places to check (testing-conventions.md, a guard that enumerates its
# own subjects cannot notice a new one).
echo "FR13 — the schema shape is written down exactly once"
copies="$(grep -rl '"findings_parked"' "$ROOT/skills" "$ROOT/references" 2>/dev/null || true)"
case "$(printf '%s\n' "$copies" | grep -c .)" in
  0) bad "FR13 — no file declares the envelope at all" ;;
  1) case "$copies" in
       *"skills/sprint/outcome.schema.json") ok "only the schema file declares the envelope" ;;
       *) bad "FR13 — the envelope is declared in $copies, not in the schema file" ;;
     esac ;;
  *) bad "FR13 — the envelope shape is declared in more than one file:
$copies" ;;
esac

# ------------------------------------------------------------------------------------------------
echo "AC2 — a gate of three tickets with three different verdicts validates, and none is dropped"

cat > "$FIX/gate-of-three.json" <<'JSON'
{
  "stage": "develop",
  "commits": ["1111111", "2222222"],
  "cost_usd": 1.42,
  "findings_parked": 2,
  "conventions_resolved": "../ai-building-conventions",
  "escalation": null,
  "tickets": [
    {"id": "0101", "verdict": "built",   "next": "verify",  "status": "ready",   "detail": "items/0101-a.md#notes--decisions"},
    {"id": "0102", "verdict": "blocked", "next": "design",  "status": "ready",   "detail": "items/0102-b.md#open-design-question"},
    {"id": "0103", "verdict": "red",     "next": "develop", "status": "ready",   "detail": "items/0103-c.md#notes--decisions"}
  ]
}
JSON

if valid "$FIX/gate-of-three.json"; then
  ok "an envelope over three differing verdicts validates"
else
  bad "AC2 — a legitimate three-ticket gate was REFUSED: $(why "$FIX/gate-of-three.json")"
fi

# The point of the array is that all three survive. Asserted on the parsed document rather than
# on the schema, so it is a statement about what a supervisor would actually read back.
count="$(python3 -c 'import json,sys; print(len(json.load(open(sys.argv[1]))["tickets"]))' "$FIX/gate-of-three.json" 2>/dev/null || echo 0)"
verdicts="$(python3 -c 'import json,sys; print(",".join(t["verdict"] for t in json.load(open(sys.argv[1]))["tickets"]))' "$FIX/gate-of-three.json" 2>/dev/null || echo "")"
if [ "$count" = 3 ] && [ "$verdicts" = "built,blocked,red" ]; then
  ok "all three tickets and all three verdicts are readable from the envelope"
else
  bad "AC2 — the envelope yielded $count tickets and verdicts [$verdicts]"
fi

echo "AC2/AC3 — a SINGULAR object does not validate"

# The shape a schema written for one ticket would have. It has to be refused rather than read as
# one ticket, because the failure it causes is silent: two of three verdicts vanish.
cat > "$FIX/singular.json" <<'JSON'
{
  "stage": "develop",
  "commits": ["1111111"],
  "cost_usd": 0.51,
  "findings_parked": 0,
  "conventions_resolved": "../ai-building-conventions",
  "escalation": null,
  "id": "0101",
  "verdict": "built",
  "next": "verify",
  "status": "ready",
  "detail": "items/0101-a.md"
}
JSON

if valid "$FIX/singular.json"; then
  bad "AC2/AC3 — a singular object VALIDATED; the schema would silently drop every ticket but one"
else
  ok "a singular object is refused"
fi

echo "AC3 — a stray field is refused, on the envelope and on a ticket entry"

# The singular case above is refused for MISSING `tickets`, not for the twelve fields it carries
# that do not belong — so on its own it says nothing about `additionalProperties`. Mutating that
# keyword to `true` left the whole file green, which is the wired-but-adjacent failure
# `testing-conventions.md` describes. These two cases are the ones that actually reach it: a
# COMPLETE envelope, plus one field that should not be there.
python3 - "$FIX/gate-of-three.json" "$FIX" <<'INNER'
import json, sys
out = sys.argv[2]
doc = json.load(open(sys.argv[1]))
doc["verdict"] = "built"          # a per-ticket field smuggled onto a complete envelope
json.dump(doc, open(f"{out}/stray-envelope-field.json", "w"))
doc = json.load(open(sys.argv[1]))
doc["tickets"][0]["cost_usd"] = 0.5   # an envelope field smuggled onto a complete ticket entry
json.dump(doc, open(f"{out}/stray-ticket-field.json", "w"))
INNER

if valid "$FIX/stray-envelope-field.json"; then
  bad "AC3 — a complete envelope carrying a stray 'verdict' validated; additionalProperties is not pinned"
else
  ok "a stray field on a complete envelope is refused"
fi
if valid "$FIX/stray-ticket-field.json"; then
  bad "AC3 — a complete ticket entry carrying a stray 'cost_usd' validated; additionalProperties is not pinned"
else
  ok "a stray field on a complete ticket entry is refused"
fi

# --- 0179 AC1 — the stage is never asked for its session id ------------------------------------
# The schema demanded a UUID the dispatch never supplied, so a stage composed one: a placeholder, or
# a plausible fabrication with no transcript behind it. The supervisor takes the id from its own
# dispatch; the envelope carries none, and one that tries is refused like any stray field.
echo "0179 AC1 — the outcome schema carries no session_id, and still pins additionalProperties"
schema_shape="$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print("required" if "session_id" in d["required"] else "", "properties" if "session_id" in d["properties"] else "", d.get("additionalProperties"))' "$SCHEMA" 2>/dev/null || echo unreadable)"
if [ "$schema_shape" = "  False" ]; then
  ok "session_id is in neither required nor properties, and additionalProperties is false"
else
  bad "0179 AC1 — the schema still asks a stage for session_id, or no longer pins additionalProperties: [$schema_shape]"
fi
python3 - "$FIX/gate-of-three.json" "$FIX" <<'INNER'
import json, sys
doc = json.load(open(sys.argv[1]))
doc["session_id"] = "4f1d8a26-7c3b-4e59-9a10-2b6d5e83c714"   # the fabricated id run-20260922T031109Z returned
json.dump(doc, open(f"{sys.argv[2]}/carries-session-id.json", "w"))
INNER
if valid "$FIX/carries-session-id.json"; then
  bad "0179 AC1 — an envelope carrying a session_id validated; a stage can still hand the supervisor an id"
else
  ok "an envelope carrying a session_id is refused"
fi

echo "AC3 — a partial object is refused rather than proceeded on"

python3 - "$FIX/gate-of-three.json" "$FIX" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1]))
out = sys.argv[2]
# One file per dropped envelope field, so the failure message names which field went missing.
for field in ("stage", "commits", "cost_usd", "findings_parked",
              "conventions_resolved", "escalation", "tickets"):
    partial = {k: v for k, v in doc.items() if k != field}
    json.dump(partial, open(f"{out}/missing-{field}.json", "w"))
# And one per dropped per-ticket field.
for field in ("id", "verdict", "next", "status", "detail"):
    partial = json.loads(json.dumps(doc))
    del partial["tickets"][1][field]
    json.dump(partial, open(f"{out}/ticket-missing-{field}.json", "w"))
PY

for field in stage commits cost_usd findings_parked conventions_resolved escalation tickets; do
  if valid "$FIX/missing-$field.json"; then
    bad "AC3 — an envelope missing '$field' validated; the supervisor would proceed on a partial object"
  else
    ok "an envelope missing '$field' is refused"
  fi
done

for field in id verdict next status detail; do
  if valid "$FIX/ticket-missing-$field.json"; then
    bad "AC3 — a ticket entry missing '$field' validated"
  else
    ok "a ticket entry missing '$field' is refused"
  fi
done

echo "AC3 — a verdict, stage or status outside the vocabulary is refused"

python3 - "$FIX/gate-of-three.json" "$FIX" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1]))
out = sys.argv[2]
for name, mutate in (
    ("stage",  lambda d: d.__setitem__("stage", "sprint")),
    ("verdict", lambda d: d["tickets"][0].__setitem__("verdict", "done-ish")),
    ("next",    lambda d: d["tickets"][0].__setitem__("next", "released")),
    ("status",  lambda d: d["tickets"][0].__setitem__("status", "greenish")),
    ("id",      lambda d: d["tickets"][0].__setitem__("id", "101")),
):
    bad = json.loads(json.dumps(doc))
    mutate(bad)
    json.dump(bad, open(f"{out}/off-vocab-{name}.json", "w"))
PY

for name in stage verdict next status id; do
  if valid "$FIX/off-vocab-$name.json"; then
    bad "AC3 — an out-of-vocabulary '$name' validated; the supervisor would route on a value no stage means"
  else
    ok "an out-of-vocabulary '$name' is refused"
  fi
done

echo "AC2 — a stage that holds no row returns an empty ticket array, not a missing one"

# `retro` handles no ticket. That is a legitimate outcome and has to be expressible, or the one
# stage FR4 ends the run with cannot report at all.
python3 - "$FIX/gate-of-three.json" "$FIX" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1]))
doc["stage"] = "retro"
doc["tickets"] = []
json.dump(doc, open(sys.argv[2] + "/retro-empty.json", "w"))
PY

if valid "$FIX/retro-empty.json"; then
  ok "a retro outcome with an empty ticket array validates"
else
  bad "AC2 — retro cannot report: $(why "$FIX/retro-empty.json")"
fi

echo "AC3 — a negative cost and an empty detail pointer are refused"

# Both keywords are enforced by the CLI's own validator whether or not ours implements them, so a
# schema keyword the offline cases cannot see is a divergence between the two authorities rather
# than a harmless omission. These are what keep the two in step.
python3 - "$FIX/gate-of-three.json" "$FIX" <<'INNER'
import json, sys
out = sys.argv[2]
doc = json.load(open(sys.argv[1]))
doc["cost_usd"] = -1.0
json.dump(doc, open(f"{out}/negative-cost.json", "w"))
doc = json.load(open(sys.argv[1]))
doc["findings_parked"] = -2
json.dump(doc, open(f"{out}/negative-findings.json", "w"))
doc = json.load(open(sys.argv[1]))
doc["tickets"][0]["detail"] = ""
json.dump(doc, open(f"{out}/empty-detail.json", "w"))
INNER

for case in negative-cost negative-findings empty-detail; do
  if valid "$FIX/$case.json"; then
    bad "AC3 — '$case' validated; the schema keyword is not enforced by the offline validator"
  else
    ok "'$case' is refused"
  fi
done

echo "AC3 — an escalation is a string or null, and both are legitimate"

python3 - "$FIX/gate-of-three.json" "$FIX" <<'PY'
import json, sys
out = sys.argv[2]
doc = json.load(open(sys.argv[1]))
doc["escalation"] = "0102 needs a design decision before it can be built"
json.dump(doc, open(f"{out}/escalated.json", "w"))
doc["escalation"] = 17
json.dump(doc, open(f"{out}/escalation-number.json", "w"))
PY

if valid "$FIX/escalated.json"; then
  ok "an escalation string validates"
else
  bad "AC3 — an escalation string was refused: $(why "$FIX/escalated.json")"
fi
if valid "$FIX/escalation-number.json"; then
  bad "AC3 — a numeric escalation validated; the field's type is not pinned"
else
  ok "a numeric escalation is refused"
fi

# ------------------------------------------------------------------------------------------------
# The validator is itself under test. Every case above is evidence about the schema only if the
# validator can actually fail, and a validator that returns 0 unconditionally would print the same
# green as a correct one for every REFUSED case above (testing-conventions.md, prove a new guard
# fails). These feed it a schema and a document whose verdict is not in doubt.
echo "the validator can fail — three controls, no reference to the schema under test"

cat > "$FIX/control.schema.json" <<'JSON'
{"type":"object","additionalProperties":false,"required":["a"],
 "properties":{"a":{"type":"string","enum":["x"]},"b":{"type":"array","minItems":1,"items":{"type":"integer"}}}}
JSON

printf '{"a":"x","b":[1,2]}\n'   > "$FIX/control-good.json"
printf '{"a":"y","b":[1]}\n'     > "$FIX/control-enum.json"
printf '{"b":[1]}\n'             > "$FIX/control-missing.json"
printf '{"a":"x","c":1}\n'       > "$FIX/control-extra.json"

if python3 "$VALIDATE" "$FIX/control.schema.json" "$FIX/control-good.json" >/dev/null 2>&1; then
  ok "the validator accepts a document that satisfies a control schema"
else
  bad "the validator rejects a valid control document — every refusal above is meaningless"
fi
for case in enum missing extra; do
  if python3 "$VALIDATE" "$FIX/control.schema.json" "$FIX/control-$case.json" >/dev/null 2>&1; then
    bad "the validator ACCEPTED the '$case' breach — it is wired to nothing"
  else
    ok "the validator catches the '$case' breach"
  fi
done

# ------------------------------------------------------------------------------------------------
# The invocation. These are greps over prose, and they are honest about it: they prove the rule is
# written down, never that a session obeyed it.

echo "AC1/AC19 — the disqualifying flags appear in no invocation"

# ANCHORED TO THE STATE, NOT THE VOCABULARY. The rule is "--bare is never invoked", and correct
# prose is free to SAY SO -- the skill explains at length why --bare is disqualifying, and a plain
# absence grep reds exactly the file that documents the rule best (testing-conventions.md, a
# negative assertion anchors to a state). So the flags are looked for where an invocation lives:
# inside a fenced code block. The prose is then checked SEPARATELY, and positively.
#
# fenced <file> — the contents of every ``` fenced block in that file, and nothing else.
fenced() {
  awk '/^```/ { infence = !infence; next } infence { print }' "$1" 2>/dev/null || true
}

for flag in -\-bare -\-dangerously-skip-permissions; do
  hits="$(fenced "$SKILL" | grep -F -- "$flag" || true)"
  if [ -z "$hits" ]; then
    ok "no code block in the skill invokes $flag"
  else
    bad "AC1/AC19 — the skill's own invocation carries $flag:
$hits"
  fi
done

echo "AC1/AC19 — and the prose says why, so the rule survives a rewrite of the block"
if grep -q -- '`--bare` is disqualifying' "$SKILL"; then
  ok "the skill states that --bare is disqualifying"
else
  bad "AC1 — the skill no longer says --bare is disqualifying; only the code block would carry it"
fi
if grep -qF -- 'CLAUDE.md auto-discovery' "$SKILL" || grep -qF -- 'no conventions' "$SKILL"; then
  ok "the skill names what --bare actually costs"
else
  bad "AC1 — the skill bans --bare without saying it means no conventions; a rule with no failure named is one nobody argues with"
fi
if grep -q -- '`--dangerously-skip-permissions` appears nowhere' "$SKILL"; then
  ok "the skill states that --dangerously-skip-permissions appears nowhere"
else
  bad "AC19 — the skill does not state the permissions rule"
fi

echo "AC19 — a dispatch is scoped"

# ASSERTED PER DISPATCH BLOCK, for the reason the `< /dev/null` case below records: `fenced`
# concatenates EVERY fenced block before grepping, so a flag present in one invocation satisfies
# the check on another. Measured (2026-09-06 QA pass): deleting a flag from the Step 3 dispatch
# left the suite green, because Step 1's probe carried the same flag. (`--max-budget-usd` was one
# of these until 0266 removed it: no stage has a spend ceiling, so no dispatch passes it.)
#
# WHAT IDENTIFIES A DISPATCH, and why it is not any of the five flags. Anchoring the set on a flag
# under test makes the check vacuous exactly when it should red: delete `--allowed-tools` and the
# block stops being a dispatch, so nothing is left to fail. Identity comes from the PROMPT instead
# -- a dispatch is the invocation whose prompt is a stage's slash command, which is what makes it
# a dispatched stage in AC19's sense. Derived, so a second dispatch block added later is under the
# rule the day it lands.
dispatch_blocks() {
  awk '
    /^```/ { if (infence) { if (body ~ /claude -p/ && body ~ /'"'"'\/(ai-building-tools:)?(develop|verify|queue|design|prototype|retro)/) print NR
                            infence = 0; body = "" }
             else { infence = 1 } ; next }
    infence { body = body "\n" $0 }
  ' "$1" 2>/dev/null || true
}
# probe_blocks — the Step 1 check. Identified by the step-1-probe marker (0151 FR2: the probe
# now uses the real schema file, so the old "probe" field name is gone and this marker replaces it).
probe_blocks() {
  awk '
    /^```/ { if (infence) { if (body ~ /claude -p/ && body ~ /step-1-probe/) print NR
                            infence = 0; body = "" }
             else { infence = 1 } ; next }
    infence { body = body "\n" $0 }
  ' "$1" 2>/dev/null || true
}

# claude_blocks — every fenced invocation, the universe the partition below is taken over.
claude_blocks() {
  awk '
    /^```/ { if (infence) { if (body ~ /claude -p/) print NR; infence = 0; body = "" }
             else { infence = 1 } ; next }
    infence { body = body "\n" $0 }
  ' "$1" 2>/dev/null || true
}

n_dispatch="$(dispatch_blocks "$SKILL" | grep -c . || true)"
n_probe="$(probe_blocks "$SKILL" | grep -c . || true)"
n_claude_blocks="$(claude_blocks "$SKILL" | grep -c . || true)"

if [ "$n_dispatch" -ge 1 ]; then
  ok "the skill carries $n_dispatch stage-dispatch invocation(s) for the flag rules to bind to"
else
  bad "AC19 — no stage-dispatch invocation found in the skill; every flag check below would pass vacuously"
fi

# THE PARTITION. Without it, renaming the prompt drops a block out of BOTH sets and the flag loop
# goes quiet rather than red. Every `claude -p` in the file is either the probe or a dispatch;
# an invocation that is neither is an unclassified one escaping the rule, and it is loud.
if [ "$((n_dispatch + n_probe))" = "$n_claude_blocks" ]; then
  ok "every claude -p invocation is classified ($n_dispatch dispatch, $n_probe probe)"
else
  bad "AC19 — $n_claude_blocks claude -p invocations but only $((n_dispatch + n_probe)) classified; one is under no flag rule"
fi

for want in -\-allowed-tools -\-add-dir -\-session-id -\-setting-sources; do
  missing_flag="$(awk -v want="$want" '
    /^```/ { if (infence) { if (body ~ /claude -p/ && body ~ /'"'"'\/(ai-building-tools:)?(develop|verify|queue|design|prototype|retro)/ && index(body, want) == 0) print ++n
                            infence = 0; body = "" }
             else { infence = 1 } ; next }
    infence { body = body "\n" $0 }
  ' "$SKILL" | grep -c . || true)"
  if [ "$missing_flag" = 0 ] && [ "$n_dispatch" -ge 1 ]; then
    ok "every dispatch block carries $want"
  else
    bad "AC19/AC1 — $missing_flag of $n_dispatch dispatch block(s) do not carry $want"
  fi
done

echo "AC1 — EVERY invocation redirects stdin, not merely one of them"

# `< /dev/null` is guarded because it is a real defect this ticket hit rather than a tidiness rule:
# without it the nested CLI waits on stdin and then prints "Warning: no stdin data received in 3s"
# INTO the stream the supervisor parses as JSON, so a good stage reads as a schema failure.
#
# IT IS ASSERTED PER BLOCK, and that is the whole point. Written as one more entry in the sweep
# above -- which concatenates every fenced block in the file -- deleting the redirect from the
# DISPATCH left the guard green, because the probe block still carried one. A check that filters
# for a set and then asserts over the set cannot see a member go missing
# (testing-conventions.md). The subjects are DERIVED: every fenced block invoking `claude -p` is
# under the rule, so a third invocation added later is covered the day it lands.
blocks_missing_stdin() {
  awk '
    /^```/ { if (infence) { if (body ~ /claude -p/ && body !~ /< \/dev\/null/) print ++n; infence = 0; body = "" }
             else { infence = 1 } ; next }
    infence { body = body "\n" $0 }
  ' "$1" 2>/dev/null || true
}
n_claude="$(awk '/^```/ { if (infence) { if (body ~ /claude -p/) n++; infence = 0; body = "" } else infence = 1; next } infence { body = body "\n" $0 } END { print n + 0 }' "$SKILL")"
missing="$(blocks_missing_stdin "$SKILL" | grep -c . || true)"

if [ "$n_claude" -ge 2 ]; then
  ok "the skill carries $n_claude claude -p invocations, so a per-block check has something to compare"
else
  bad "AC1 — only $n_claude claude -p invocation found; the per-block check cannot distinguish one from all"
fi
if [ "$missing" = 0 ]; then
  ok "every claude -p invocation redirects stdin"
else
  bad "AC1 — $missing of $n_claude claude -p invocations do not redirect stdin; one of them will parse a warning as JSON"
fi

echo "AC2 — the skill points at the schema file rather than restating the shape"
if grep -qF 'skills/sprint/outcome.schema.json' "$SKILL"; then
  ok "the skill names the schema file"
else
  bad "AC2 — the skill does not name the schema file it dispatches with"
fi

echo "AC8 — the run never pushes, bumps, installs or restarts on its own authority"
if grep -qF 'Ship it' "$SKILL" && grep -qiE 'never (push|bump)' "$SKILL"; then
  ok "the skill states the no-push rule and that an earlier \"ship it\" is not that approval"
else
  bad "AC8 — the skill does not state the no-push rule with its \"ship it\" exclusion"
fi

# The AC15 guard ('never claims a row|mints') was deleted by 0265: Step 8 now states holding no row
# as a default with its reason, the rewording that guard reddened on, and a prose guard that reds on
# a correct rewording is deleted, not re-anchored (CLAUDE.md, Tests).

echo "AC6/AC7 — the findings gate fires once, and the run ends at the retro as a checklist"
if grep -qF 'once per run' "$SKILL"; then
  ok "the skill states the gate is evaluated once per run"
else
  bad "AC6 — the skill does not state that the findings gate fires once per run"
fi
if grep -qF 'checklist' "$SKILL" && grep -qF 'marked' "$SKILL"; then
  ok "the release chain is handed over as a checklist with each step marked"
else
  bad "AC7 — the skill does not hand the release chain over as a marked checklist"
fi

# AC12's prose guard ('do not poll|never poll') was deleted by 0265: polling is now a cost-reasoned
# default with an exception, not a prohibition, so the guard red on the correct rewording
# (CLAUDE.md, *Tests*: deleted, not re-anchored).

echo "AC27 — the depth report precedes the first dispatch"
# Anchored to ORDER, which is the whole criterion: a depth line printed after the first stage has
# already been launched satisfies every word of the requirement and none of its point. Compared by
# line number, so moving the dispatch above it reds.
depth_line="$(grep -n 'takeable gates deep\|how many takeable gates' "$SKILL" | head -1 | cut -d: -f1)"
dispatch_line="$(grep -n '^## Step 3 — How a stage is dispatched' "$SKILL" | head -1 | cut -d: -f1)"
if [ -n "$depth_line" ] && [ -n "$dispatch_line" ] && [ "$depth_line" -lt "$dispatch_line" ]; then
  ok "the depth report is stated before the dispatch step (line $depth_line before $dispatch_line)"
else
  bad "AC27 — the depth report is not stated before the dispatch step (depth ${depth_line:-absent}, dispatch ${dispatch_line:-absent})"
fi

echo "AC22 — the fallback where no CLI can be dispatched is named"
if grep -qiE 'fall back to naming the commands' "$SKILL"; then
  ok "the skill degrades to naming the commands for a person"
else
  bad "AC22 — the skill does not state the degraded fallback"
fi

echo "Dependencies NFR — the claude CLI is NAMED as a requirement, not merely handled"

# WHY THIS IS AN NFR CASE AND NOT AN AC CASE. The Dependencies row asks for TWO conjuncts:
# "Name it, AND say what the suite does where it is unavailable". AC22 above is the whole of the
# second -- the probe, and the stated fallback. NOTHING covered the first, and no AC does, which
# is how the one binary this suite depends on stayed unnamed through two QA passes that each read
# that row and each scored it (⚠️ on 2026-09-06, ❌ on 2026-09-07). An NFR with no criterion has
# no guard unless one is written against the row itself.
#
# SECTION-ANCHORED, because `claude` is not a rare word in this README: it is in the `/plugin`
# commands, in `~/.claude/` paths, and in the plugin's own lineage. A whole-file grep for it is
# green by construction and would measure something next to the defect rather than the defect
# (testing-conventions.md -- anchor an assertion to the claim, not to the document that contains
# it). Five conjuncts, each one phrase, so each reddens on its own deletion.
req="$(section "$README" "Requirements")"
if [ -n "$req" ]; then
  ok "README has a Requirements section"
else
  bad "Dependencies NFR — README has no Requirements section; nothing tells an installer what the suite needs"
fi
if printf '%s' "$req" | grep -qiE 'claude.{0,2}cli'; then
  ok "the Requirements section names the claude CLI"
else
  bad "Dependencies NFR — README's Requirements section does not name the claude CLI; /sprint's one binary dependency is unnamed"
fi
if printf '%s' "$req" | grep -qF 'PATH'; then
  ok "the Requirements section says the CLI has to be on PATH"
else
  bad "Dependencies NFR — README does not say the claude CLI must be on PATH; 'requires the CLI' is not an installable statement"
fi
if printf '%s' "$req" | grep -qF 'sprint'; then
  ok "the requirement is attributed to /sprint, not to the whole suite"
else
  bad "Dependencies NFR — README's Requirements section does not say which skill needs the CLI, so it reads as a requirement of all seven"
fi
if printf '%s' "$req" | grep -qiF 'hand-driven'; then
  ok "the Requirements section states what happens where the CLI is unavailable"
else
  bad "Dependencies NFR — README names the dependency without saying what the suite does without it; the row asks for both conjuncts"
fi

echo "AC24 — README describes the supervised loop alongside the hand-driven one"
sec="$(awk '/^## One skill per session/ { inside = 1; next } /^## / { inside = 0 } inside' "$README")"
if printf '%s' "$sec" | grep -qF 'sprint'; then
  ok "README's One skill per session names the sprint loop"
else
  bad "AC24 — README's One skill per session does not mention the supervised loop; it still implies a person types every command"
fi

echo "AC20 — verify writes its evidence table into the item file"

# Anchored to the MECHANISM -- the named destination section and the instruction to write there --
# rather than to a sentence. The first version of this case matched "evidence table" and "item
# file" on one line, and reddened a correct implementation whose sentence wrapped between them:
# grep is line-based, so a phrase that straddles a break cannot be matched at all (CLAUDE.md).
if grep -qF 'into the item file' "$VERIFY"; then
  ok "verify is instructed to write the table into the item file"
else
  bad "AC20 — verify still writes the evidence table only to the screen; a closed ticket keeps no QA record"
fi
if grep -qF '## QA evidence' "$VERIFY"; then
  ok "verify names the section the table goes in"
else
  bad "AC20 — verify names no destination section, so every pass invents its own"
fi
# The ordering half. Written after ./close, the table needs a second commit on a released row.
if grep -qE 'before Step 5 closes|before .*close.* or hands off' "$VERIFY"; then
  ok "verify writes the table BEFORE the close, while it still holds the claim"
else
  bad "AC20 — verify does not say the table is written before the close; after it, the row is takeable"
fi
if grep -qF '## QA evidence' "$ROOT/skills/queue/templates/item.md"; then
  ok "the item template carries the QA evidence section, so a new ticket has somewhere to put it"
else
  bad "AC20 — templates/item.md has no QA evidence section"
fi

# ------------------------------------------------------------------------------------------------
echo "AC18 — a second supervisor refuses, and a stale marker is takeable"

# The marker is a DIRECTORY because mkdir is atomic on POSIX -- the same reasoning the backlog lock
# uses. This case proves the mechanism the skill names is actually exclusive; it cannot prove a
# session obeyed it, which is why the prose is checked too.
RUNS="$FIX/runs"
mkdir -p "$RUNS"
if mkdir "$RUNS/.active" 2>/dev/null; then
  ok "the first supervisor takes the marker"
else
  bad "AC18 — the first mkdir of a fresh marker failed"
fi
if mkdir "$RUNS/.active" 2>/dev/null; then
  bad "AC18 — a SECOND supervisor took the same marker; the run is double-driven"
else
  ok "a second supervisor is refused by the same mkdir"
fi
rm -rf "$RUNS/.active"
if mkdir "$RUNS/.active" 2>/dev/null; then
  ok "a released marker is takeable again"
else
  bad "AC18 — a released marker could not be retaken"
fi

if grep -qF 'mkdir .tickets/runs/.active' "$SKILL"; then
  ok "the skill names the atomic marker it takes"
else
  bad "AC18/FR12 — the skill does not name the single-instance marker"
fi

# The marker's PARENT has to exist first, and this is not pedantry. On a backlog that has never
# been driven there is no runs/ directory, so `mkdir …/runs/.active` fails on the missing parent
# and `|| echo busy` reports that ANOTHER SUPERVISOR HOLDS THE RUN — the wrong diagnosis, on the
# first run, with no second supervisor anywhere. The rule is that a busy marker and an absent
# parent are distinguishable, and the fixture is a backlog with neither.
echo "AC18 — an absent runs/ directory is not reported as a busy marker"
FRESH="$FIX/fresh/.tickets"
mkdir -p "$FRESH"
if mkdir "$FRESH/runs/.active" 2>/dev/null; then
  bad "AC18 — the fixture is wrong: mkdir succeeded with no parent, so this case proves nothing"
else
  ok "a bare mkdir of the marker does fail when runs/ is absent (the case can fire)"
fi
mkdir -p "$FRESH/runs"
if mkdir "$FRESH/runs/.active" 2>/dev/null; then
  ok "with runs/ created first, the marker is taken"
else
  bad "AC18 — the marker could not be taken even with its parent present"
fi
if grep -qF 'mkdir -p .tickets/runs' "$SKILL"; then
  ok "the skill creates runs/ before reaching for the marker"
else
  bad "AC18 — the skill takes the marker without creating runs/ first; on a fresh backlog the first supervisor is told the run is busy"
fi
if grep -qiE 'pid is no longer alive|stale' "$SKILL"; then
  ok "the skill says what a stale marker is and that it may be taken over"
else
  bad "AC18 — a crashed supervisor's marker would block every later run with no way named to clear it"
fi

# ------------------------------------------------------------------------------------------------
echo "AC16 — a killed supervisor leaves a backlog a hand-driven session can pick up"

# Built as a real backlog and driven through the real ./next, because the criterion is about what a
# hand-driven session is OFFERED, and only the script can answer that.
BL="$FIX/bl/.tickets"
mkdir -p "$BL/items"
cp "$ROOT/.tickets/next" "$BL/next" 2>/dev/null || true
cat > "$BL/config.yml" <<'CFG'
project: fixture
conventions:
  path: ../conventions
next_id: 3
findings_threshold: 8
routing:
  default: local
  company: none
CFG
: > "$BL/FINDINGS.md"
cat > "$BL/QUEUE.md" <<'Q'
| ID | Title | Next | Status | Parent |
|------|-------|------|--------|--------|
| 0001 | A ticket a killed stage was holding | develop | in-progress |  |
| 0002 | A ticket nobody holds | develop | ready |  |
Q
cat > "$BL/items/0001-held.md" <<'IT'
---
id: "0001"
title: A ticket a killed stage was holding
next: develop
status: in-progress
qa_level: unit
size: s
blocked_by: []
relates: []
expects:
  - src/a.ts  # new
claimed_by: dead
claimed_at: 2026-09-06T00:00:00Z
touches:
  - src/a.ts
---
## Problem
Held by a session that is gone.
IT
cat > "$BL/items/0002-free.md" <<'IT'
---
id: "0002"
title: A ticket nobody holds
next: develop
status: ready
qa_level: unit
size: s
blocked_by: []
relates: []
expects:
  - src/b.ts  # new
claimed_by:
claimed_at:
touches:
---
## Problem
Takeable.
IT

if [ -x "$BL/next" ]; then
  out="$(cd "$FIX/bl" && .tickets/next --drift 2>&1)"; code=$?
  if [ "$code" = 0 ]; then
    ok "./next --drift exits zero over a killed supervisor's backlog"
  else
    bad "AC16 — ./next --drift exited $code: $out"
  fi

  out="$(cd "$FIX/bl" && .tickets/next develop 2>&1 || true)"
  # Anchored to the TAKE line (0089): `*0002*` over the whole output is satisfied by a COLLIDES or
  # SKIP line naming 0002, and a prefix match on the capture misses a TAKE printed after a warning.
  if printf '%s\n' "$out" | grep -q '^TAKE      0002 '; then
    ok "a hand-driven session is offered the free row (0002), not the held one"
  else
    bad "AC16 — ./next develop did not offer the free row: $out"
  fi
  if printf '%s\n' "$out" | grep -q '^TAKE      0001 '; then
    bad "AC16 — the orphaned claim on 0001 was offered as takeable"
  else
    ok "the orphaned claim on 0001 is not offered"
  fi
else
  skip "AC16 — .tickets/next is not installed in this checkout, so the fixture cannot be driven"
fi

# SCOPED TO STEP 5, and anchored to the RULE rather than to the citation. Asserted as a whole-file
# grep for `Claim tokens` it could not fail on the defect it names: Step 7 cites the same rule for
# an unrelated reason, so deleting Step 5's "never a row to take over" -- the sentence that IS the
# criterion -- left the suite green (2026-09-06 QA pass). The falsifiable half is what the
# supervisor is told to DO with the claim, which is nothing.
if says "$SKILL" "Step 5" 'never a row to take over'; then
  ok "Step 5 says an orphaned claim is reported, never taken over"
else
  bad "AC16 — Step 5 does not say what to do with a claim a killed stage left behind; a supervisor that adopts it holds a row it is not working"
fi
if says "$SKILL" "Step 5" 'Claim tokens'; then
  ok "Step 5 routes it to CONCURRENCY.md's ownership rule"
else
  bad "AC16 — Step 5 states the rule without citing where ownership is defined"
fi

# ------------------------------------------------------------------------------------------------
# AC22 — the probe, and the only case here that touches the REAL validator.
#
# The probe uses the actual outcome.schema.json (0151 FR2): if the schema file is broken the probe
# catches it at Step 1 rather than at the first real dispatch. The minimal valid outcome is the
# fixed object the supervisor asks the model to return — it is the simplest shape the schema accepts
# and the quickest for the model to produce reliably.
echo "AC22 — a real nested dispatch accepts the outcome schema and returns a schema-valid object"

if ! command -v claude >/dev/null 2>&1; then
  skip "AC22 — no \`claude\` on PATH; the nested-dispatch premise under AC1 is UNVERIFIED in this run"
elif [ -n "${SPRINT_SKIP_PROBE:-}" ]; then
  skip "AC22 — SPRINT_SKIP_PROBE is set; the nested-dispatch premise under AC1 is UNVERIFIED in this run"
else
  # `< /dev/null` is not tidiness. Without it the nested CLI waits on stdin and then prints
  # "Warning: no stdin data received in 3s" INTO the output being parsed, so a supervisor reading
  # stdout as JSON gets a warning line first and concludes the stage failed the schema.
  got="$(claude -p --json-schema "$(cat "$SCHEMA")" --max-budget-usd 1.00 \
          'Return a minimal valid stage outcome: stage "retro", empty arrays for commits and tickets, 0 for cost_usd and findings_parked, null for conventions_resolved and escalation.' \
          < /dev/null 2>/dev/null || true)"
  printf '%s' "$got" > "$FIX/probe-got.json"
  # A CLI that is installed but not signed in cannot dispatch, like one that is absent.
  if printf '%s' "$got" | grep -qiE 'failed to authenticate|not logged in|please run .?/login'; then
    skip "AC22 — \`claude\` is not signed in; the nested-dispatch premise under AC1 is UNVERIFIED in this run"
  elif [ -z "$got" ] && ! claude auth status >/dev/null 2>&1; then
    skip "AC22 — \`claude\` is not signed in; the nested-dispatch premise under AC1 is UNVERIFIED in this run"
  elif valid "$FIX/probe-got.json"; then
    ok "a nested claude -p returned a schema-valid outcome using the real schema file"
  else
    bad "AC22 — the probe did not return a schema-valid outcome; either the schema file is broken or the CLI cannot dispatch on this host. Got: $got"
  fi
fi

# ------------------------------------------------------------------------------------------------
# AC13 — the bound is measured as three figures, not as a ratio.
#
# WHY NOT A RATIO. Supervisor spend over stage spend cannot go red: a longer run improves it while
# the supervisor gets steadily worse, so the one number that looks like a bound is the one number
# that never reports one. Floor, growth and turns-per-cycle each can.
#
# The fixture is GENERATED with known counts rather than read from the live transcript store: the
# store grows, and a guard that reads it goes red for reasons that have nothing to do with the code
# (testing-conventions.md). Context climbs 20000 -> 24500 in steps of 900 over six turns, across
# THREE dispatches of which only two returned an outcome. So the floor is 20000, the growth is
# (24500-20000)/3 = 1500 per cycle, and turns per cycle is 6/3 = 2.0.
#
# THE UNEQUAL DISPATCH AND OUTCOME COUNTS ARE THE POINT. The first version of this fixture had two
# of each, so a script counting outcomes instead of dispatches produced identical numbers and the
# mutation came back green -- a fixture that cannot tell the two apart, guarding the one line that
# chooses between them. Counting outcomes here yields 2250 and 3.0 instead, and both cases red. It
# is also the honest shape: a run killed with a stage in flight is exactly the run whose figures
# matter most, and it never has equal counts.
echo "AC13 — harvest-usage reports floor, growth and turns per cycle over a run log"

HARVEST="$ROOT/tools/harvest-usage.sh"
RUNDIR="$FIX/harvest"
mkdir -p "$RUNDIR/transcripts"

python3 - "$RUNDIR" <<'INNER'
import json, sys
root = sys.argv[1]
lines = []
lines.append({"type": "user", "message": {"content": "<command-name>/sprint</command-name>"}})
for i, ctx in enumerate((20000, 20900, 21800, 22700, 23600, 24500)):
    lines.append({
        "type": "assistant",
        "message": {
            "id": f"msg_{i}",
            "model": "claude-opus-5",
            "usage": {"input_tokens": ctx, "cache_read_input_tokens": 0,
                      "cache_creation_input_tokens": 0, "output_tokens": 100},
        },
        "timestamp": f"2026-09-06T0{i}:00:00Z",
    })
with open(f"{root}/transcripts/run.jsonl", "w") as fh:
    for line in lines:
        fh.write(json.dumps(line) + "\n")

events = [
    {"event": "run_started",  "run_id": "r1", "at": "2026-09-06T00:00:00Z"},
    # 0163: the bound is computed over the session scope_confirmed names, so the fixture has to
    # name one -- "run" is the stem of transcripts/run.jsonl above. Without it the script now
    # correctly reports no bound at all, and every figure asserted below has nothing to read.
    {"event": "scope_confirmed", "run_id": "r1", "supervisor_session": "run",
     "at": "2026-09-06T00:00:30Z"},
    {"event": "dispatch", "run_id": "r1", "stage": "develop", "at": "2026-09-06T00:01:00Z"},
    {"event": "outcome",  "run_id": "r1", "stage": "develop", "at": "2026-09-06T01:00:00Z"},
    {"event": "dispatch", "run_id": "r1", "stage": "verify",  "at": "2026-09-06T02:00:00Z"},
    {"event": "outcome",  "run_id": "r1", "stage": "verify",  "at": "2026-09-06T03:00:00Z"},
    {"event": "dispatch", "run_id": "r1", "stage": "develop", "at": "2026-09-06T04:00:00Z"},
]
with open(f"{root}/run.jsonl", "w") as fh:
    for e in events:
        fh.write(json.dumps(e) + "\n")
INNER

out="$("$HARVEST" "$RUNDIR/transcripts" --run "$RUNDIR/run.jsonl" 2>&1 || true)"

# Each figure is read from its OWN line's second field and compared for equality (0089). The
# former `*"GROWTH"*1500*` over the whole output stayed green on a growth of 15000, and `*"FLOOR"*20000*`
# could pair the word on one line with the figure on another.
bound_field() { printf '%s\n' "$out" | awk -v tag="$1" '$1 == tag { print $2; exit }'; }
bound_line()  { printf '%s\n' "$out" | awk -v tag="$1" '$1 == tag { print; exit }'; }
if [ "$(bound_field FLOOR)" = 20000 ]; then
  ok "the floor is the FIRST turn's context (20000), not the last or the largest"
else
  bad "AC13 — the FLOOR line does not read 20000:
$out"
fi
if [ "$(bound_field GROWTH)" = 1500 ]; then
  ok "growth is reported as an absolute figure per cycle (1500)"
else
  bad "AC13 — the GROWTH line does not read 1500 per cycle:
$out"
fi
if [ "$(bound_field TURNS)" = 2.0 ]; then
  ok "turns per cycle is reported (2.0 over 3 cycles)"
else
  bad "AC13 — the TURNS line does not read 2.0 per cycle:
$out"
fi
case "$(bound_line TURNS)" in
  *"against a budget of"*) ok "turns per cycle is reported against a budget" ;;
  *) bad "AC13 — turns per cycle is reported with nothing to judge it against" ;;
esac

# The floor case above separates a script reading the FIRST turn from one reading the last only
# because the fixture climbs. Assert that it does, or the case proves nothing (testing-conventions.md,
# a throwaway probe needs its own premise asserted).
first="$(python3 -c 'import json,sys
ctxs=[json.loads(l)["message"]["usage"]["input_tokens"] for l in open(sys.argv[1]) if json.loads(l)["type"]=="assistant"]
print(ctxs[0], ctxs[-1])' "$RUNDIR/transcripts/run.jsonl")"
if [ "$first" = "20000 24500" ]; then
  ok "the fixture climbs, so first and last are distinguishable"
else
  bad "AC13 — the fixture does not climb ($first); the FLOOR case cannot fail"
fi

# The second premise, and the one the first version of this fixture failed silently.
disp="$(grep -c '"event": "dispatch"' "$RUNDIR/run.jsonl" || true)"
outc="$(grep -c '"event": "outcome"' "$RUNDIR/run.jsonl" || true)"
if [ "$disp" != "$outc" ]; then
  ok "the fixture records $disp dispatches against $outc outcomes, so the two are distinguishable"
else
  bad "AC13 — the fixture has $disp of each; a script counting outcomes instead of dispatches cannot be caught"
fi

echo "AC13/FR7 — the script's default budget and the skill's stated budget agree"
# Derived from both files rather than restated here: two places carrying the same number silently
# diverge, and the guard that restates it a third time is the one that hides the divergence.
skill_budget="$(grep -oE 'budget of ([a-z]+) turns per cycle' "$SKILL" | head -1 | awk '{print $3}')"
tool_budget="$(grep -oE 'DEFAULT_TURN_BUDGET = [0-9]+' "$HARVEST" | head -1 | awk '{print $3}')"
case "$skill_budget" in
  three) skill_n=3 ;; two) skill_n=2 ;; four) skill_n=4 ;; five) skill_n=5 ;; *) skill_n="" ;;
esac
if [ -n "$skill_n" ] && [ "$skill_n" = "$tool_budget" ]; then
  ok "the skill states $skill_budget turns per cycle and the tool defaults to $tool_budget"
else
  bad "AC13/FR7 — the skill states '${skill_budget:-nothing}' and the tool defaults to '${tool_budget:-nothing}'; they must be the same number"
fi

echo "AC4/AC5 — the dispatch unit is a gate, and verify is a separate process"

if grep -qF 'dispatch unit is a gate' "$SKILL"; then
  ok "the skill states the dispatch unit is a gate rather than a row"
else
  bad "AC4 — the skill does not state that a gate is the dispatch unit; one session per row regresses the saving"
fi
if grep -qiE 'must not self-certify|not self-certify' "$SKILL"; then
  ok "the skill states that a stage must not self-certify, which is why verify is a new process"
else
  bad "AC5 — the skill does not say why verify is dispatched rather than judged here"
fi
if grep -qE 'verifies nothing|runs no test' "$SKILL"; then
  ok "the skill states that the supervisor itself verifies nothing"
else
  bad "AC5 — the skill does not state that the supervisor runs no test and writes no verdict"
fi

echo "AC14 — cost per closed ticket, with the supervisor's own spend in the numerator"
# Case-insensitive: the phrase opens a bullet, and a presence grep that pins one casing reds a
# subject that is present and correct (testing-conventions.md).
if grep -qiF 'cost per closed ticket' "$SKILL"; then
  ok "the skill reports cost per closed ticket rather than total spend"
else
  bad "AC14 — the skill does not name cost per closed ticket; total spend is a figure a longer run always wins"
fi
if grep -qF 'attributes to no ticket' "$SKILL"; then
  ok "the skill states that the supervisor's own spend attributes to no ticket and must be added in"
else
  bad "AC14 — the skill does not say the supervisor's spend is unattributed; a sum over the stages silently omits it"
fi
# The figures a skill quotes about MEASUREMENT.md are a cache of that file, and this pair has gone
# stale once already (0036, 0040 and 0041 still hold the pre-2026-08-30 numbers). The guard reads
# both files and compares, so the next time the denominator moves this reds instead of drifting.
recorded="$(grep -oE '\*\*USD [0-9]+\.[0-9]+\*\*' "$SKILL" | grep -oE '[0-9]+\.[0-9]+' | tr '\n' ' ' | sed 's/ $//')"
source_figs="$(grep -oE 'is \*\*\$[0-9]+\.[0-9]+ per closed ticket\*\*' "$ROOT/MEASUREMENT.md" | grep -oE '[0-9]+\.[0-9]+' | tr '\n' ' ' | sed 's/ $//')"
if [ -n "$recorded" ] && [ "$recorded" = "$source_figs" ]; then
  ok "the skill's quoted figures ($recorded) match MEASUREMENT.md's"
else
  bad "AC14 — the skill quotes [${recorded:-nothing}] where MEASUREMENT.md records [${source_figs:-nothing}]; a quoted figure is a cache and this one has gone stale before"
fi
if grep -qF 'recompute both from `MEASUREMENT.md`' "$SKILL"; then
  ok "the skill tells the reader to recompute rather than quote"
else
  bad "AC14 — the skill quotes figures without saying they are a cache to be recomputed"
fi

echo "AC17 — a resuming supervisor derives its position and does not restore it"
if grep -qF 'It is not state' "$SKILL"; then
  ok "the skill states the log is provenance rather than state"
else
  bad "AC17 — the skill does not say the log is not state; a resuming session would restore from it"
fi
if grep -qF 'Delete the log between two sessions' "$SKILL"; then
  ok "the skill states that deleting the log does not change the next action"
else
  bad "AC17 — the skill does not state the falsifiable half: that the log is not consulted for what to do next"
fi
if grep -qF 'exactly three things' "$SKILL"; then
  ok "the skill enumerates the three things the log IS read for"
else
  bad "AC17 — the skill does not bound what the log is read for"
fi
# 0133 narrowed that bound rather than leaving it false: `findings_max_sprints` counts
# `sprint_ended` events across every run, so the run HISTORY is an input to the findings gate even
# though the supervisor still places itself without reading a log. An unnamed exception is the
# worse artifact — the sentence above reads correctly on its own while a reader acts on it.
if grep -qF 'One fact crosses runs' "$SKILL" && grep -qF 'findings_max_sprints' "$SKILL"; then
  ok "AC17 — and names the one cross-run exception to it"
else
  bad "AC17 — the log's cross-run reader is unnamed, so \"delete the log and nothing changes\" reads as true where it is not"
fi

echo "AC21 — the report carries what the run learned"

# SCOPED TO STEP 8, the report step the criterion is written about. The phrase occurs three times
# in this skill and two of them are Step 4 describing the schema envelope -- so the whole-file
# grep this replaces stayed green with the count deleted from the report itself (2026-09-06 QA
# pass). AC21 is the only guard on FR6's "the run surfaces what it learned", and FR13 removed the
# narrative that would otherwise have carried it, so measuring the wrong section leaves the loop
# free to run smoothly and teach nobody anything.
if says "$SKILL" "Step 9" 'findings-parked count'; then
  ok "the report carries the findings-parked count"
else
  bad "AC21 — Step 9's report carries no findings-parked count; nothing shows the run is learning anything"
fi

echo "AC23 — the plugin still declares its skill set, and this one is in it"
for f in .claude-plugin/plugin.json .claude-plugin/marketplace.json; do
  if python3 -c "import json,sys; json.load(open(sys.argv[1]))" "$ROOT/$f" 2>/dev/null; then
    ok "$f parses"
  else
    bad "AC23 — $f no longer parses; the plugin would not load at all"
  fi
  if grep -qF 'sprint' "$ROOT/$f"; then
    ok "$f names the sprint skill"
  else
    bad "AC24 — $f does not name the sprint skill"
  fi
done
sec="$(awk '/^\| Skill \| Does \| Phase \|/ { inside = 1 } inside && /^\|/ { print } inside && !/^\|/ { inside = 0 }' "$README")"
if printf '%s' "$sec" | grep -qF '/sprint'; then
  ok "README's skill table lists /sprint"
else
  bad "AC24 — README's skill table does not list /sprint"
fi

# ------------------------------------------------------------------------------------------------
# 0040 — FR15/FR16, the two ways an unattended loop strands the whole repository.
#
# BOTH CRITERIA ARE ABOUT STATE ON DISK THE SUPERVISOR READS AND REFUSES TO CHANGE, which is why
# these are not all greps. A `.lock/` directory with a given age, and a config key with or without
# its derivation, are constructible — so the age mechanism and the derivation rule are exercised
# for real, and only the instructions to a session stay prose.
#
# WHY THE AGE MECHANISM IS RUN RATHER THAN READ. `claim` writes `claim <id> by <token>` into
# `.lock/held-by` with NO TIMESTAMP, where `close` and `handoff` both write one — so a lock age
# taken from `held-by` is unavailable on exactly the path that holds the lock most often, and a
# skill prescribing it would read as correct and work in testing against a close-held lock. The
# guard extracts the block the skill actually prescribes and runs it against an aged fixture and a
# fresh one; prescribing the `held-by` read instead reds on the aged fixture.

echo "AC25 — the supervisor never takes or breaks the lock"

LOCKSTEP="Step 7"

# The 'never takes it and never breaks it' prose guard was deleted by 0265: breaking a lock stays
# hard as deleting work, taking it for the supervisor's own small write became a default, and a
# prose guard that reds on a correct rewording is deleted, not re-anchored (CLAUDE.md, Tests). The
# executable checks below still run the prescribed block.

# NO DISPATCHABLE PATH REMOVES THE LOCK.
#
# Anchored to STATE, not to vocabulary: correct prose is free to NAME `rm -rf .tickets/.lock`
# in the sentence forbidding it, and an absence grep over the whole file would red that correct
# file (testing-conventions.md, a negative assertion anchors to a state). The reachable state in an
# instruction file is its FENCED BLOCKS — the only text a session copies and runs — so the check
# extracts those and asserts none of them removes the lock.
#
# Derived over every file in skills/sprint/ rather than over a named list, so a second file
# added to that directory is under the check the day it lands (testing-conventions.md, a guard that
# enumerates its own subjects cannot notice a new one).
fenced() {
  awk '/^```/ { inside = !inside; next } inside' "$1"
}
removers=""
for f in "$ROOT"/skills/sprint/*; do
  [ -f "$f" ] || continue
  hit="$(fenced "$f" | grep -nE '(rm|rmdir|unlink)[^|]*\.lock' || true)"
  [ -n "$hit" ] && removers="$removers $(basename "$f"):$hit"
done
if [ -z "$removers" ]; then
  ok "no fenced block in skills/sprint/ removes the lock"
else
  bad "AC25 — a dispatchable path removes the lock:$removers — a driver stealing a lock from a stage that is still working"
fi

# THE AGE MECHANISM, RUN. The skill prescribes one block; the guard finds it by the config key it
# must read, writes it out, and runs it in two authored backlogs. Nothing here is reimplemented —
# a helper that parses the lock the way the skill parses it would pass and fail with it
# (testing-conventions.md, a helper that reimplements the logic under test).
# ONE block, not the union of them. `fenced` concatenates every block in the file with nothing
# between — it drops the fence lines, so two adjacent blocks abut and no separator survives to split
# them on. Extracting "the block containing the token" has to be done at the fence.
# And the block naming BOTH tokens: Step 1's marker block also reads lock_stale_seconds, for the
# supervisor marker's age (0175), and is not a check on the backlog lock at all.
agecheck="$FIX/agecheck.sh"
awk -v tok='lock_stale_seconds' -v lock='.tickets/.lock' '
  /^```/ {
    if (inside) { if (hit && haslock) { for (i = 0; i < n; i++) print buf[i]; exit } ; n = 0; hit = 0; haslock = 0 }
    inside = !inside; next
  }
  inside { buf[n++] = $0; if (index($0, tok)) hit = 1; if (index($0, lock)) haslock = 1 }
' "$SKILL" > "$agecheck" 2>/dev/null || true

mkbacklog() {   # mkbacklog <dir> <stale-seconds>
  mkdir -p "$1/.tickets"
  printf 'project: fixture\nlock_stale_seconds: %s\n' "$2" > "$1/.tickets/config.yml"
}

if [ -s "$agecheck" ] && grep -q 'lock_stale_seconds' "$agecheck"; then
  ok "the skill prescribes a runnable lock-age check that reads lock_stale_seconds"

  AGED="$FIX/aged"; mkbacklog "$AGED" 900
  mkdir -p "$AGED/.tickets/.lock"
  # `claim`'s held-by, verbatim in shape: an id and a token, and NO timestamp. A mechanism reading
  # a date out of this file has nothing to read, which is the defect this fixture exists to catch.
  printf 'claim 0001 by ab12\n' > "$AGED/.tickets/.lock/held-by"
  touch -t 202601010000 "$AGED/.tickets/.lock"
  out="$( cd "$AGED" && sh "$agecheck" 2>&1 || true )"
  if printf '%s' "$out" | grep -qi 'aged'; then
    ok "an aged lock is classified aged from the directory itself, with no timestamp in held-by"
  else
    bad "AC25 — the prescribed check did not call a lock from 2026-01-01 aged; it printed [$out]"
  fi

  FRESH="$FIX/fresh"; mkbacklog "$FRESH" 900
  mkdir -p "$FRESH/.tickets/.lock"
  printf 'claim 0002 by cd34\n' > "$FRESH/.tickets/.lock/held-by"
  out="$( cd "$FRESH" && sh "$agecheck" 2>&1 || true )"
  if printf '%s' "$out" | grep -qi 'fresh'; then
    ok "a lock taken a moment ago is classified fresh — the normal case, held for seconds"
  else
    bad "AC25 — the prescribed check did not call a just-taken lock fresh; it printed [$out]"
  fi

  NOLOCK="$FIX/nolock"; mkbacklog "$NOLOCK" 900
  out="$( cd "$NOLOCK" && sh "$agecheck" 2>&1 || true )"
  if [ -z "$out" ]; then
    ok "no lock at all decides nothing and says nothing"
  else
    bad "AC25 — the prescribed check spoke about a lock that does not exist: [$out]"
  fi

  # 0232 — THE SAME BLOCK UNDER THE OTHER PLATFORM'S stat. The host run above proves only the stat
  # this machine has; the shipped form passed on macOS and errored on every Linux box. The shim
  # implements what BSD stat does with the forms the block could use, and nothing more: `-f %m
  # <path>` prints the epoch mtime, any other option is illegal (exit 1, usage on stderr, NOTHING
  # on stdout). It reads the real mtime through the host stat, whichever that is. PATH holds only
  # the shim and the tools the block may use, so a block reaching for gdate/perl/python reds here.
  BSDBIN="$FIX/bsd-bin"; mkdir -p "$BSDBIN"
  HOSTSTAT="$(command -v stat)"
  cat > "$BSDBIN/stat" <<SHIM
#!/bin/sh
if [ "\$1" = "-f" ] && [ "\$2" = "%m" ] && [ \$# -eq 3 ]; then
  "$HOSTSTAT" -c %Y "\$3" 2>/dev/null || "$HOSTSTAT" -f %m "\$3"
  exit
fi
echo "stat: illegal option -- \${1#-}" >&2
echo "usage: stat [-FLnq] [-f format | -l | -r | -s | -x] [-t timefmt] [file ...]" >&2
exit 1
SHIM
  chmod +x "$BSDBIN/stat"
  # Wrappers rather than symlinks: Git Bash copies a symlinked program away from the DLLs it needs.
  for tool in sh date sed; do
    printf '#!/bin/sh\nexec "%s" "$@"\n' "$(command -v "$tool")" > "$BSDBIN/$tool"; chmod +x "$BSDBIN/$tool"
  done
  out="$( cd "$AGED" && PATH="$BSDBIN" sh "$agecheck" 2>&1 || true )"
  if [ -n "$out" ] && ! printf '%s\n' "$out" | grep -Evq '^aged [0-9]+$'; then   # the WHOLE output, one line
    ok "0232 AC3 — under a BSD-semantics stat the aged lock is classified aged with a bare integer age"
  else
    bad "0232 AC3 — under a BSD-semantics stat the aged lock did not print 'aged <n>'; it printed [$out]"
  fi
  out="$( cd "$FRESH" && PATH="$BSDBIN" sh "$agecheck" 2>&1 || true )"
  if [ -n "$out" ] && ! printf '%s\n' "$out" | grep -Evq '^fresh [0-9]+$'; then   # the WHOLE output, one line
    ok "0232 AC3 — under a BSD-semantics stat the fresh lock is classified fresh with a bare integer age"
  else
    bad "0232 AC3 — under a BSD-semantics stat the fresh lock did not print 'fresh <n>'; it printed [$out]"
  fi
  if grep -Eq 'perl|python|gdate' "$agecheck"; then
    bad "0232 NFR — the lock-age block reaches for perl/python/gdate; it must use only sh and the platform stat"
  else
    ok "0232 NFR — the lock-age block uses no tool beyond sh and the platform stat"
  fi
else
  bad "AC25 — the skill prescribes no runnable lock-age check naming lock_stale_seconds; the age is then a session's guess"
  bad "AC25 — an aged lock is unclassifiable without that check"
  bad "AC25 — a fresh lock is unclassifiable without that check"
  bad "AC25 — an absent lock is unclassifiable without that check"
fi

# The two branches, separately. An alternation is only as strong as its weakest branch, and here
# the wrong branch is the expensive one: escalating a lock held for two seconds stops a healthy run.
if says "$SKILL" "$LOCKSTEP" 'dispatches nothing'; then
  ok "an aged lock stops dispatch"
else
  bad "AC25 — $LOCKSTEP does not say an aged lock dispatches nothing"
fi
if says "$SKILL" "$LOCKSTEP" 'waits rather than escalating'; then
  ok "a lock younger than the configured age is waited on, not escalated"
else
  bad "AC25 — $LOCKSTEP does not say a young lock is waited on; a lock in use is the normal case"
fi
if says "$SKILL" "$LOCKSTEP" 'run log'; then
  ok "the escalation names the process that should have held it, from the run log"
else
  bad "AC25 — the escalation does not join the lock to the run log; the holder is then unnameable"
fi

if awk '/^lock_stale_seconds:/ { print $2 }' "$ROOT/.tickets/config.yml" | grep -qE '^[0-9]+$'; then
  ok "config.yml carries lock_stale_seconds as a whole number"
else
  bad "AC25 — config.yml has no lock_stale_seconds; the age is a number inside a skill, which is the one place FR15 says it must not be"
fi
if awk '/^lock_stale_seconds:/ { print }' "$ROOT/skills/queue/templates/config.yml" | grep -q .; then
  ok "the queue template ships lock_stale_seconds, so a new backlog has the key"
else
  bad "AC25 — skills/queue/templates/config.yml omits lock_stale_seconds; every new project's driver has no age to read"
fi

# ------------------------------------------------------------------------------------------------
echo "AC26 — a stage killed by its spend cap leaves a state the escalation describes"

# Three separate assertions rather than one alternation: a human following the escalation needs all
# three, and an alternation stays green on whichever branch survives (testing-conventions.md).
# The definite article is load-bearing. `a claim token` occurs in the step listing what the
# supervisor never does, so the bare phrase was green there before this criterion had a section at
# all — a guard measuring something next to the defect it names (testing-conventions.md).
for phrase in 'the claim token' 'the dirty paths' 'the lock state'; do
  if says "$SKILL" "$LOCKSTEP" "$phrase"; then
    ok "the escalation names $phrase"
  else
    bad "AC26 — the escalation does not name $phrase; recovering it needs the dead stage's transcript"
  fi
done
# 0266: the cap-kill guards ('not read as a crash', 'starts nothing further') were deleted, not
# re-anchored (CLAUDE.md, Tests): no stage is killed at a cap now, and a dead dirty stage is resumed.

# THE DERIVATION, CROSS-READ AGAINST ITS SOURCE.
#
# A bare number is what this rejects: the block of comments directly above the key must carry the
# per-session figures it was derived from, and those figures are read out of MEASUREMENT.md rather
# than restated here — so the day that table moves, this reds instead of drifting. The same shape
# as AC14's guard above, and for the same reason: a figure a file quotes about another file is a
# cache (develop Step 2).
derivation() {
  awk '
    /^stage_budget_usd:/ { print buf; exit }
    /^#/                 { buf = buf " " $0; next }
                         { buf = "" }
  ' "$1" | tr -s ' '
}

CFG="$ROOT/.tickets/config.yml"
if grep -q '^stage_budget_usd:' "$CFG"; then
  ok "config.yml carries the per-stage spend cap"
else
  bad "AC26 — config.yml carries no stage_budget_usd; the cap stays a guess inside a skill"
fi

why_derived="$(derivation "$CFG")"
missing=""
for stage in develop verify retro; do
  # SELECTED BY ITS HEADER, and the column INDEX is read from that header rather than written here.
  # A field count is not a selector: MEASUREMENT.md holds three per-stage tables and two of them
  # are eight pipe-fields wide, so `NF == 8` first returned the context-token table's 74,970 as
  # though it were a dollar figure — a guard reading the wrong table, with every figure resolving.
  # Deriving the index means adding a column to that table cannot silently move what is read.
  fig="$(awk -F'|' -v s=" $stage " '
    /\$\/session/ { for (i = 1; i <= NF; i++) if ($i ~ /\$\/session/) col = i; intable = 1; next }
    !/^\|/         { intable = 0 }
    intable && col && $2 == s { gsub(/[ *]/, "", $col); print $col; exit }
  ' "$ROOT/MEASUREMENT.md")"
  if [ -z "$fig" ]; then
    bad "HARNESS — MEASUREMENT.md's per-stage \$/session table has no row for $stage"
  elif printf '%s' "$why_derived" | grep -qF -- "$fig"; then
    ok "the cap's derivation cites MEASUREMENT.md's $stage figure of USD $fig per session"
  else
    missing="$missing $stage($fig)"
  fi
done
if [ -n "$missing" ]; then
  bad "AC26 — the cap is stated without the figures it came from:$missing — the next person to change it rounds it instead"
fi

# A BARE NUMBER FAILS. Fed the exact defect the rule exists to catch, so the check above is not
# merely wired to a file that happens to be correct (testing-conventions.md, prove a new guard fails).
BARE="$FIX/bare.yml"
printf 'project: fixture\nstage_budget_usd:\n  develop: 6.00\n' > "$BARE"
if [ -z "$(derivation "$BARE")" ]; then
  ok "a cap with no derivation above it is rejected"
else
  bad "HARNESS — the derivation reader accepted a bare cap; every case above is then unfalsifiable"
fi
ANNOTATED="$FIX/annotated.yml"
printf '# derived from MEASUREMENT.md: 4.03 per develop session\nstage_budget_usd:\n  develop: 6.00\n' > "$ANNOTATED"
if printf '%s' "$(derivation "$ANNOTATED")" | grep -qF '4.03'; then
  ok "a cap with its derivation above it is read"
else
  bad "HARNESS — the derivation reader missed a stated derivation; the real check would red a correct config"
fi

# The template has no history to derive from, so it must ship the INSTRUCTION and no number. A
# figure copied into a template is a derivation for somebody else's project.
TPL="$ROOT/skills/queue/templates/config.yml"
if grep -q '^stage_budget_usd:' "$TPL"; then
  ok "the queue template ships the stage_budget_usd key"
else
  bad "AC26 — the template omits stage_budget_usd; a new backlog's driver has no cap to read"
fi
# Written to REQUIRE THE KEY first. Asking only "is there a digit under stage_budget_usd" is green
# when the key is absent entirely — a filter that matches nothing and then asserts over it, green
# precisely when the thing it guards has gone missing (testing-conventions.md).
tpl_state="$(awk '
  /^stage_budget_usd:/ { key = 1; inside = 1; next }
  /^[^ #]/             { inside = 0 }
  inside && /[0-9]/    { fig = 1 }
  END { print (key ? (fig ? "figure" : "instruction-only") : "absent") }
' "$TPL")"
case "$tpl_state" in
  instruction-only) ok "the template ships the key with no cap figure, only the derivation instruction" ;;
  figure)  bad "AC26 — the template ships a cap figure; it has no cost_tracking history, so that number is another project's derivation" ;;
  *)       bad "AC26 — the template has no stage_budget_usd key at all, so there is nothing to ship a figure under" ;;
esac
if derivation "$TPL" | grep -qF 'cost_tracking'; then
  ok "the template tells a project to derive its cap from cost_tracking history"
else
  bad "AC26 — the template does not say where the cap comes from; the first number written there will be a guess"
fi

# ------------------------------------------------------------------------------------------------
# 0130 — the proposal a person confirms before any stage runs.
#
# WHY THESE ARE GREPS AND WHAT THAT BUYS. The mechanical half of 0130 — that the proposal can
# actually name the file a gate is held together by, and how many rows join through it — is asserted
# in tests/next-proposal.test.sh against the real `./next --drive --propose` and a fixture backlog. What is
# left here is the supervisor's own obligation, which is an instruction to a session: the only
# reachable property of an instruction is that it is present, and these cases are honest about that.
#
# EVERY ONE IS SECTION-SCOPED. A rule about the proposal is not satisfied by the words appearing in
# Step 1's probe or Step 5's run-log description, both of which talk about the same machinery for
# different reasons — the `section` helper above exists because three earlier cases measured
# something NEXT TO the defect they named.
PROPSEC="The proposal"

echo "0130 AC1 — the proposal section exists and is where the confirmation gate lives"
if [ -n "$(section "$SKILL" "$PROPSEC")" ]; then
  ok "the skill carries a proposal section"
else
  bad "AC1 — the skill has no '## $PROPSEC' section; there is nothing between the depth read and the dispatch"
fi

# AC1 is an ORDERING claim, and the order is the whole criterion: a proposal described after the
# dispatch step satisfies every word of FR1 and none of its point. Anchored to the STAGE dispatch's
# own `--session-id "$RUN_STAGE_UUID"` line rather than to a step heading — Step 1's probe is also a
# `claude -p`, and since 0187 it pre-assigns a `--session-id` of its own, so the bare flag would anchor
# on the probe. An ordinal anchor is re-aimed rather than broken when a step is inserted ahead of it
# (testing-conventions.md). The marker line is what an edit moving the dispatch must also move.
prop_at="$(grep -n "^## $PROPSEC" "$SKILL" | head -1 | cut -d: -f1)"
stage_at="$(grep -n '\-\-session-id "\$RUN_STAGE_UUID"' "$SKILL" | head -1 | cut -d: -f1)"
marker_at="$(grep -n 'mkdir .tickets/runs/.active' "$SKILL" | head -1 | cut -d: -f1)"
if [ -n "$prop_at" ] && [ -n "$stage_at" ] && [ "$prop_at" -lt "$stage_at" ]; then
  ok "the proposal is stated before the stage dispatch (line $prop_at before $stage_at)"
else
  bad "AC1 — the proposal is not stated before the stage dispatch (proposal ${prop_at:-absent}, dispatch ${stage_at:-absent})"
fi
# And AFTER the three checks, which FR1 says still happen first. Without this half the criterion is
# satisfied by a skill that proposes a scope before it knows whether it can dispatch at all.
if [ -n "$prop_at" ] && [ -n "$marker_at" ] && [ "$marker_at" -lt "$prop_at" ]; then
  ok "and after the supervisor marker is taken (line $marker_at before $prop_at)"
else
  bad "AC1 — the proposal precedes the marker; a scope would be confirmed before the run knows it may drive at all"
fi

if says "$SKILL" "$PROPSEC" 'no stage session'; then
  ok "the section forbids a stage session before confirmation"
else
  bad "AC1 — the section does not say that no stage runs before a person confirms"
fi

# AC3 — FIVE SEPARATE ASSERTIONS, because the criterion says so in as many words: "checked as five
# separate assertions, not one, so a proposal missing only the estimate still fails". One grep over
# a conjunction would be satisfied by any single element surviving.
echo "0130 AC3 — the proposal's five elements are each required, checked one by one"
prop_element() {
  if says_ci "$SKILL" "$PROPSEC" "$2"; then
    ok "the proposal must carry $1"
  else
    bad "AC3 — the proposal does not have to carry $1 (looked for: $2)"
  fi
}
prop_element "how many tickets"              'how many tickets'
prop_element "which tickets, by id and title" 'by id and title'
prop_element "a line of work per ticket"      'drawn from the ticket'
prop_element "why these tickets"              'why these'
prop_element "a three-part estimate"          'time, tokens and dollars'

# AC3's estimate half again, from the side the ticket actually cares about. FR6 does not ask for an
# estimate, it asks for one whose unsourced parts are LABELLED -- and on 2026-09-10 the wall-clock
# part has no prior at all, because MEASUREMENT.md records none and 0135 has not landed. A skill
# that presents three derived figures where one is a guess is worse than one that shows two.
echo "0130 AC3/FR6 — a figure with no prior is labelled rather than presented as derived"
if says "$SKILL" "$PROPSEC" 'no prior'; then
  ok "the section requires an unsourced figure to be labelled as having no prior"
else
  bad "AC3/FR6 — nothing says what to do with a figure the repo cannot source; wall-clock has no prior today"
fi
# A quoted figure is a cache of another file, and this repo has shipped one that went stale. The
# estimate's inputs are config.yml and MEASUREMENT.md, so the section has to send a reader there
# rather than carrying a number of its own.
if says "$SKILL" "$PROPSEC" 'MEASUREMENT.md'; then
  ok "and sources the figures from MEASUREMENT.md rather than quoting them"
else
  bad "AC3/FR6 — the section names no source for the estimate; the first number written there is a guess"
fi

echo "0130 AC4 — a partly-taken gate names what it left behind, and what resuming costs"
if says "$SKILL" "$PROPSEC" 'rows left behind'; then
  ok "the section requires the remainder to be named"
else
  bad "AC4 — an amended scope can be proposed with no mention of the rows it displaced"
fi
if says "$SKILL" "$PROPSEC" 'session floor'; then
  ok "and states the resume cost as one additional session floor"
else
  bad "AC4/FR7 — the remainder is named with no cost attached; the trade-off a person is making is unpriced"
fi

echo "0130 AC5 — declining ends the run and releases the marker"
if says "$SKILL" "$PROPSEC" 'decline'; then
  ok "declining is one of the three answers"
else
  bad "AC5/FR9 — the section offers no way to decline; a proposal that can only be accepted is not a gate"
fi
# Anchored to the marker PATH, not to the word "release": correct prose is free to mention releasing
# for other reasons, and Step 1 already does. The path is what an edit dropping the release must
# also drop.
if says "$SKILL" "$PROPSEC" '.tickets/runs/.active'; then
  ok "and the decline path names the marker it removes"
else
  bad "AC5 — nothing says the supervisor marker is removed on a decline; the next sprint reports the backlog as held"
fi
if says "$SKILL" "$PROPSEC" 'amend'; then
  ok "amending the scope is the third answer"
else
  bad "FR9 — a person may only accept or decline, so a scope that is nearly right costs the whole run"
fi

echo "0130 AC6 — the confirmed scope reaches the run log BEFORE the first dispatch"
if says "$SKILL" "$PROPSEC" 'before the first dispatch'; then
  ok "the section states the ordering"
else
  bad "AC6/FR8 — the scope is not required to be logged before the dispatch; the ordering that loses it is the one where the first stage kills the supervisor"
fi
# The event has a NAME, so a resuming supervisor can find it and this suite can anchor to it. A
# rule written only as prose about "the scope" is a rule whose artifact nobody can grep for.
if says "$SKILL" "Step 5" 'scope_confirmed'; then
  ok "the run log's event vocabulary carries the confirmed scope"
else
  bad "AC6/FR8 — the run log section does not name the scope event; a resuming supervisor has nothing to read"
fi

# The ordering, as a property of a run log rather than of the prose. Two fixtures, one of each
# ordering, so the check can fail in both directions: asserted green on the good log and RED on the
# bad one, which is what stops this being a reader wired to nothing.
echo "0130 AC6 — the ordering is decidable from a run log, and both orderings are distinguishable"
scope_first() {
  awk '
    /"event": *"scope_confirmed"/ { if (!dispatched) { good = 1 } ; seen = 1 }
    /"event": *"stage_started"/   { dispatched = 1 }
    END { print (seen ? (good ? "ok" : "late") : "absent") }
  ' "$1"
}
cat > "$FIX/run-good.jsonl" <<'LOG'
{"ts":"2026-09-10T09:00:00Z","run":"r1","event":"depth","gates":2}
{"ts":"2026-09-10T09:01:00Z","run":"r1","event":"scope_confirmed","tickets":["0101","0102"]}
{"ts":"2026-09-10T09:02:00Z","run":"r1","event":"stage_started","stage":"develop"}
LOG
cat > "$FIX/run-late.jsonl" <<'LOG'
{"ts":"2026-09-10T09:00:00Z","run":"r1","event":"depth","gates":2}
{"ts":"2026-09-10T09:02:00Z","run":"r1","event":"stage_started","stage":"develop"}
{"ts":"2026-09-10T09:03:00Z","run":"r1","event":"scope_confirmed","tickets":["0101","0102"]}
LOG
cat > "$FIX/run-none.jsonl" <<'LOG'
{"ts":"2026-09-10T09:00:00Z","run":"r1","event":"depth","gates":2}
{"ts":"2026-09-10T09:02:00Z","run":"r1","event":"stage_started","stage":"develop"}
LOG
for pair in "run-good.jsonl:ok" "run-late.jsonl:late" "run-none.jsonl:absent"; do
  lf="${pair%%:*}"; want="${pair#*:}"
  got="$(scope_first "$FIX/$lf")"
  if [ "$got" = "$want" ]; then
    ok "$lf reads as $want"
  else
    bad "AC6 — $lf read as '$got', wanted '$want'; the ordering rule cannot tell the two logs apart"
  fi
done

echo "0130 — the proposal is one call, not a new turn in the cycle"
# The Performance NFR: built from the --drive call the skill makes anyway. A second read would be a
# turn, and the turn count is the only term the supervisor's cost model can move.
if says "$SKILL" "$PROPSEC" '--propose'; then
  ok "the section names the flag that produces it"
else
  bad "Performance NFR — the section does not name --propose, so the proposal has no stated source and the obvious one is a second read"
fi
# The skill states no routing rules of its own (references/CONVENTIONS.md), and the gate's
# composition is --drive's answer. A section that recomputed the grouping here would be the second
# copy of a rule that then diverges from the script with neither being wrong.
if says "$SKILL" "$PROPSEC" 'once per run'; then
  ok "and says the proposal is made once per run, not once per cycle"
else
  bad "Performance NFR — nothing bounds the proposal to one call; a block re-sent every cycle is the cost this skill exists to hold down"
fi

echo "0131 — the cycle names the input that keeps started work from going unverified"
# The property the supervisor RELIES ON, never the routing rule itself: which row wins is
# --drive's answer and the skill states no routing rules of its own (references/CONVENTIONS.md).
# What has to be written here is the input, because only the supervisor can compose it — the
# script cannot see a run log it is not handed.
if says "$SKILL" "Step 2" '--started'; then
  ok "Step 2 names --started"
else
  bad "0131 AC11 — Step 2 does not name --started, so the supervisor never sends it and the rule fails open in silence"
fi
# Cumulative over the RUN, not over the last call: a gate whose non-lead ticket goes unverified is
# two calls old by the time the rank walk would step over it, so a supervisor sending only what it
# just dispatched loses exactly the ticket the rule exists for.
if says_ci "$SKILL" "Step 2" 'cumulative'; then
  ok "and says the set is cumulative over the run"
else
  bad "0131 AC11 — nothing says --started is cumulative over the whole run; sent per-call it drops the ticket the rule exists to protect"
fi


echo "0129 — the skill is /sprint, and the retired command still resolves while it is deprecated"
# THE RETIRED WORD IS ASSEMBLED, NEVER WRITTEN. A guard whose subject is a string is a match for
# its own sweep, and excluding this file from AC2 instead would make the one file most likely to
# carry a stale citation the one file the sweep cannot see (testing-conventions.md, a check that
# filters for a set and then asserts over it).
OLD="orch""estrate"
ALIAS="$ROOT/commands/$OLD.md"

# AC1 — MOVED, not copied. The `! -e` half is the whole criterion: a copy leaves the old skill
# registered under its own name, which reads as a successful rename from the new directory alone.
if [ -f "$ROOT/skills/sprint/SKILL.md" ] && [ -f "$ROOT/skills/sprint/outcome.schema.json" ]; then
  ok "AC1 — skills/sprint/ carries the skill and its outcome schema"
else
  bad "AC1 — skills/sprint/SKILL.md or its outcome.schema.json is missing, so the move did not land"
fi
if [ -e "$ROOT/skills/$OLD" ]; then
  bad "AC1 — skills/$OLD still exists: the directory was copied rather than moved and both names are registered"
else
  ok "AC1 — the old skill directory is gone"
fi

# AC2 — a SWEEP of the live surface, never a list of the files that happened to cite the old name
# when this was written: a guard enumerating its own subjects is green by construction the day a
# new citation is added outside the list (testing-conventions.md). Two homes are allowed, and
# README.md is allowed only LINE BY LINE — allowing the whole file would let a stale mention of
# the retired command anywhere in it pass under cover of the deprecation notice.
stale=""
for f in $(cd "$ROOT" && grep -rl -i -- "$OLD" skills tests references tools commands README.md .claude-plugin 2>/dev/null | sort); do
  case "$f" in
    "commands/$OLD.md") ;;
    README.md)
      # every matching line must be about the deprecation itself
      if grep -i -- "$OLD" "$ROOT/README.md" | grep -qvi 'deprecat'; then stale="$stale README.md"; fi ;;
    *) stale="$stale $f" ;;
  esac
done
if [ -z "$stale" ]; then
  ok "AC2 — the live surface names the retired skill only where the deprecation is recorded"
else
  bad "AC2 — the retired name is still cited as live in:$stale"
fi

# AC3 — the alias itself, carrying the two facts deprecation-conventions.md requires be recorded
# the moment a deprecation is announced: the replacement path, and a named owner with a date.
# Asserted on the alias rather than on a release note, because the machine that still has the old
# command installed is the one reading this file.
if [ -f "$ALIAS" ]; then
  ok "AC3 — /$OLD still resolves: commands/$OLD.md is present"
  alias_text="$(tr '\n' ' ' < "$ALIAS" | tr -s ' ')"
  for want in '/sprint' 'skills/sprint/SKILL.md' 'Deprecated' '2026-12-10' 'Aaron Ferguson'; do
    if printf '%s' "$alias_text" | grep -qF -- "$want"; then
      ok "  the alias states $want"
    else
      bad "AC3 — the alias does not state $want, so the command resolves without naming its replacement, its owner or its removal date"
    fi
  done
else
  bad "AC3 — commands/$OLD.md is absent: /$OLD resolves to nothing on every machine that has it installed"
fi

# --- 0133 — the tail is earned, and it is two stages -------------------------------------------
#
# WHAT THESE CASES ARE. The two config cases are behavioural: they read the real files and the
# script's own default, and a bare number or a drifted template reds them. The rest are greps over
# Step 6, honest about being greps — they prove the rule is written down, never that a supervisor
# obeyed it. That split is this file's own convention, stated in its header.

echo "0133 AC6 — both findings limits carry their derivation, in both copies of config.yml"

# The contiguous comment block immediately above $2 in $1, and nothing else. Extracting the block
# is what makes this falsifiable: delete the reasoning and the key becomes the bare number AC6
# exists to forbid, with the assertion reading empty rather than reading the file's other prose.
comment_above() {
  awk -v key="$2" '
    /^#/   { if (!started) { started = 1; block = "" } ; block = block $0 "\n"; next }
    /^$/   { started = 0; block = ""; next }
    $0 ~ "^" key ":" { printf "%s", block; exit }
    { started = 0; block = "" }
  ' "$1"
}

for cfg in "$ROOT/.tickets/config.yml" "$ROOT/skills/queue/templates/config.yml"; do
  cfgname="${cfg#$ROOT/}"
  for key in findings_threshold findings_max_sprints; do
    if awk -v k="$key" '$0 ~ "^" k ":" { found = 1 } END { exit !found }' "$cfg"; then
      ok "$cfgname carries $key"
    else
      bad "0133 AC6 — $cfgname has no $key; a driver then gates on a number no project can see"
    fi
    block="$(comment_above "$cfg" "$key")"
    if [ -n "$block" ]; then
      ok "  and states where the number came from"
    else
      bad "0133 AC6 — $key in $cfgname is a bare number: raising it later is a preference rather than an argument"
    fi
  done
done

echo "0133 FR4 — the template ships the script's own default, not a second opinion"
# DERIVED FROM THE SCRIPT, never restated. A literal here would guard the day it was written and
# nothing after: the two could drift apart and this case would hold at every value of either.
script_default="$(awk -F= '/^MAX_SPRINTS=/ { print $2; exit }' "$ROOT/skills/queue/templates/next")"
template_value="$(awk '/^findings_max_sprints:/ { v = $2; sub(/#.*/, "", v); print v; exit }' \
  "$ROOT/skills/queue/templates/config.yml")"
if [ -n "$script_default" ] && [ "$script_default" = "$template_value" ]; then
  ok "template findings_max_sprints ($template_value) matches the script default"
else
  bad "0133 FR4 — the template ships '$template_value' against a script default of '$script_default'; a fresh backlog then gates on a number neither file agrees with"
fi

echo "0133 AC1/AC2/AC4/AC5 — Step 6 says when the tail runs, what it is, and what it leaves alone"

# SCOPED TO STEP 6. A file-wide grep for these words pins vocabulary rather than the step that
# carries the rule, and `retro` and `queue` both appear all over this skill.
step6="$(awk '/^## Step 6 /{ inside = 1; next } /^## Step 7 /{ inside = 0 } inside' "$SKILL")"

if printf '%s' "$step6" | grep -qF '`retro`, and then `queue`'; then
  ok "AC2 — the tail is retro and then queue, in that order"
else
  bad "0133 AC2 — Step 6 does not name queue as the tail's second half; retro lands the lesson halves and only a queue sweep takes the work halves"
fi
if printf '%s' "$step6" | grep -qF 'no other stage session running'; then
  ok "AC2 — and each runs with no other stage session running"
else
  bad "0133 AC2 — Step 6 does not serialise the tail against the stages; both rewrite the skills and scripts every other session is executing"
fi
if printf '%s' "$step6" | grep -qF 'findings_max_sprints'; then
  ok "AC3 — Step 6 names the age limit as a way across the gate"
else
  bad "0133 AC3 — Step 6 gates on the count alone, which strands an old finding indefinitely on a low-yield project"
fi
if printf '%s' "$step6" | grep -qF 'carry forward untouched'; then
  ok "AC4 — an uncrossed gate leaves the buffer alone"
else
  bad "0133 AC4 — Step 6 does not say the findings carry forward untouched; a sprint marking entries it did not process makes the next gate read low"
fi
if printf '%s' "$step6" | grep -qF 'dispatches neither'; then
  ok "AC1 — and dispatches neither tail stage"
else
  bad "0133 AC1 — Step 6 does not state that an uncrossed gate runs NO tail, which spends about USD 6.75 on a buffer with nothing in it"
fi


# ------------------------------------------------------------------------------------------------
echo "0132 — a batched verify keeps per-ticket evidence and attributes its reds"

# FLATTENED BEFORE MATCHING, for the reason AC20 above records and 0059's build notes record
# again: grep is line-based, so a claim that wraps across a break cannot be matched at all, and a
# guard built from line greps makes every rewrap a breaking change whether or not the claim moved.
# These are claims in flowing prose, so they are asserted against the paragraph as one logical line.
verify_flat="$(tr '\n' ' ' < "$VERIFY" | tr -s ' ')"
sprint_flat="$(tr '\n' ' ' < "$SKILL" | tr -s ' ')"

# FR3. Anchored to the CLAIM — "its own, never one shared" — and not to the vocabulary, because
# `## QA evidence` already appears in this file for AC20 above and a presence grep for it would be
# green with the batch rule deleted outright.
if printf '%s' "$verify_flat" | grep -qF 'its own table under its own `## QA evidence`'; then
  ok "FR3 — each ticket in a batch gets its own evidence table"
else
  bad "0132 FR3 — verify does not say each batched ticket gets its OWN QA evidence table; one table over a batch cannot be read back against one ticket's criteria"
fi
if printf '%s' "$verify_flat" | grep -qF 'never one table covering the batch'; then
  ok "FR3 — and a shared table is refused in terms"
else
  bad "0132 FR3 — verify does not refuse a batch-wide evidence table, which is the shape a session under load will reach for"
fi

# FR4. The rule is that every check REPORTS, so a red can be named before any verdict is written.
# Asserted as a bounded span rather than as two independent phrases: "run every file" and "a red is
# attributed" are both satisfiable by prose about a single-ticket pass, and it is their joining
# that carries the claim.
if printf '%s' "$verify_flat" | grep -qE 'every file reports.{0,200}before any verdict'; then
  ok "FR4 — the suite is run so every file reports, before any verdict is written"
else
  bad "0132 FR4 — verify does not tie a reporting run to attribution; a fail-fast run stops at the first red file and leaves every later ticket in the batch unverified while reading as though the batch failed"
fi
if printf '%s' "$verify_flat" | grep -qF 'stopping at the first red'; then
  ok "FR4 — and the fail-fast failure is named, not merely avoided"
else
  bad "0132 FR4 — verify does not say what goes wrong with a fail-fast run, so a session meeting one has no reason to change it (the 0084 masking)"
fi

# FR5. Two halves, and a paragraph carrying one without the other is the likely half-done outcome:
# "report it" with no statement about the tickets leaves a session free to close the green ones.
if printf '%s' "$verify_flat" | grep -qF 'report it as unattributed'; then
  ok "FR5 — an unownable red is reported as unattributed"
else
  bad "0132 FR5 — verify does not name the unattributed outcome, so a red belonging to nobody is distributed across the batch"
fi
if printf '%s' "$verify_flat" | grep -qF 'closes none of them'; then
  ok "FR5 — and it closes no ticket in the batch"
else
  bad "0132 FR5 — verify does not say an unattributed red closes nothing; charging it to the alphabetically-first ticket is the 0084 failure repeated"
fi

# FR6, the prose half. The skill said a ticket at `next: verify, status: ready` gets a NEW process
# — the tool and the rule disagreeing, which is 0132's Problem. Asserted on the sprint skill
# because that is the file a supervisor reads.
if printf '%s' "$sprint_flat" | grep -qE 'verify.{0,160}developed together in one gate'; then
  ok "FR6 — the sprint skill carries verify's batching condition"
else
  bad "0132 FR6 — the sprint skill does not say a verify batch is the develop gate that produced it; the tool now batches and the prose still describes one process per ticket"
fi
if printf '%s' "$sprint_flat" | grep -qF 'never one verdict spread over several ids'; then
  ok "FR2 — and a batched verify still returns a verdict per ticket"
else
  bad "0132 FR2 — the sprint skill does not say a batched verify returns one envelope entry per ticket; a single verdict over several ids is the halo this ticket exists to stop"
fi

# ------------------------------------------------------------------------------------------------
# 0134 — design sessions dispatched alongside develop.
#
# THREE KINDS OF CASE, honest about which is which. The prose cases prove a rule is written where a
# supervisor reads it, section-scoped as everything above is. The design-windows cases EXTRACT the
# check the skill prescribes and run it over authored run logs, the way AC25 runs the lock-age
# check — so FR2 and FR5 are enforced by a command the supervisor runs at dispatch rather than by
# guidance (AC2's red). The two backlog fixtures run the real scripts from skills/queue/templates:
# they pin the premises the prose rests on — that two writers who retry both land, and that
# `--drive --propose` names an out-of-scope design row as its escalation — and cannot see whether a
# session obeyed any of it.
#
# WIDENED BY 0188 on the user's call (2026-09-24): design may run beside develop, verify or design,
# under a file-conflict check `--drive` enforces, so the section is renamed and every guard below
# that pinned "only beside develop" is rewritten to the new rule rather than deleted.
DSEC="Design beside other stages"

echo "0134 FR1/AC1 — an in-scope design row is dispatched beside develop, and exit 4 there is not a halt"
if [ -n "$(section "$SKILL" "$DSEC")" ]; then
  ok "the skill carries a '## $DSEC' section"
else
  bad "0134 FR1 — the skill has no '## $DSEC' section; a design row still ends the run"
fi
if says "$SKILL" "$DSEC" 'a dispatch, not a halt'; then
  ok "exit 4 on an in-scope design row is a dispatch, not a halt"
else
  bad "0134 AC1 — the section does not say exit 4 on an in-scope design row is a dispatch rather than a halt"
fi
if says "$SKILL" "$DSEC" '/ai-building-tools:design <id>'; then
  ok "and names the command the design session is dispatched with"
else
  bad "0134 FR1 — the section names no /ai-building-tools:design dispatch"
fi
# A bare stage name is taken by a host command of the same name: `/design 0179` reached the host's
# built-in `/design` in run-20260924T050130Z and the stage did nothing. The supervisor copies the
# skill's examples, so no example may dispatch a stage by its bare name.
bare=$(grep -nE "['\`]/(queue|design|prototype|develop|verify|retro) (<id>|[0-9]{4})" "$SKILL" || true)
if [ -z "$bare" ]; then
  ok "no dispatch example names a stage without its plugin qualifier"
else
  bad "a dispatch example names a bare stage, which a host command can take: $bare"
fi
# REWRITTEN BY 0159. `--completed design:<id>` reached ./next's no-routing-rule ESCALATE branch, so
# 0134 forbade reporting a design finish that way; the route now exists, and the supervisor is told
# to use it. The guard asserts the live rule, and its absence would leave a finished design session
# unreported to the call that decides what happens next.
if says "$SKILL" "$DSEC" 'Report a design finish through `--completed design:<id>`'; then
  ok "a design finish is never reported through --completed"
else
  bad "0134 AC1 / 0159 FR5 — the section does not route a design finish through --completed design:<id>"
fi
# Rewritten by 0188: the rule was widened on the user's call (2026-09-24) from develop alone.
if says "$SKILL" "Step 8" 'except a design session beside a develop, verify or design session'; then
  ok "Step 8 names design beside develop, verify or design as the one exception to sequential stages"
else
  bad "0134 FR1 / 0188 AC15 — Step 8 does not name design beside a develop, verify or design session as the exception"
fi

echo "0188 AC13 — the section is renamed and states the widened rule"
if grep -qF 'Design alongside develop' "$SKILL"; then
  bad "0188 AC13 — a cross-reference still names the old 'Design alongside develop' section"
else
  ok "no cross-reference names the old section"
fi
if says "$SKILL" "$DSEC" 'may run beside `develop`, `verify` or `design`'; then
  ok "design may run beside develop, verify or design"
else
  bad "0188 AC13 — the section does not say design may run beside develop, verify or design"
fi
if says "$SKILL" "$DSEC" "a design row's \`expects:\` against a develop session's files" && \
   says "$SKILL" "$DSEC" '`--drive` enforces it'; then
  ok "the check is FR6's relation, and --drive enforces it"
else
  bad "0188 AC13 — the section does not state FR6's relation (a design row's expects: against a develop session's files) and that --drive enforces it"
fi
if says "$SKILL" "$DSEC" 'Retro and queue run alone'; then
  ok "retro and queue run alone"
else
  bad "0188 AC13 — the section does not say retro and queue run alone"
fi

echo "0188 AC12 — Step 2 routes exit 6"
if says "$SKILL" "Step 2" '`6` wait for the named design session' && \
   says "$SKILL" "Step 2" 'then re-call with `--completed`, never dispatch past it'; then
  ok "Step 2 routes 6: wait for the named session's outcome, then re-call with --completed"
else
  bad "0188 AC12 — Step 2 does not route exit 6: wait for the named design session's outcome, then re-call with --completed, never dispatch past it"
fi

echo "0134 FR2/FR3/FR4/FR6 — the three guards and the reason, stated where a supervisor reads them"
if says "$SKILL" "$DSEC" 'outside the confirmed scope is never dispatched'; then
  ok "FR3 — a design row outside the confirmed scope is never dispatched"
else
  bad "0134 AC3 — the section does not forbid dispatching design for a row the confirmed scope does not name"
fi
if says "$SKILL" "$DSEC" 'never beside `retro` or `queue`'; then
  ok "FR2 — design runs never beside retro or queue"
else
  bad "0134 FR2 — the section does not forbid design running beside the tail"
fi
if says "$SKILL" "Step 6" 'design-windows'; then
  ok "FR2 — Step 6 runs the design-windows check before dispatching the tail"
else
  bad "0134 AC2 — Step 6 dispatches the tail without the design-windows check, so FR2 is guidance rather than enforced at dispatch"
fi
# Narrowed by 0188 (widened rule, the user's call 2026-09-24): a related row the person confirmed is
# designed and then built in this sprint, so only an UNCONFIRMED designed ticket stays out of the gate.
if says "$SKILL" "$DSEC" 'the confirmed scope does not name is not added to the running gate'; then
  ok "FR4 — a ticket designed mid-sprint outside the confirmed scope is not added to the running gate"
else
  bad "0134 AC4 — the section does not stop a designed ticket being absorbed into the confirmed scope"
fi
if says "$SKILL" "Step 9" 'available for the next sprint'; then
  ok "FR4 — the report names designed tickets as available for the next sprint"
else
  bad "0134 AC4 — the report does not name tickets designed this run as available for the next sprint"
fi
if says "$SKILL" "$DSEC" 'disjoint' && says "$SKILL" "$DSEC" '0050'; then
  ok "FR6 — the permission rests on disjoint file kinds and cites 0050, which settled the general question"
else
  bad "0134 FR6 — the section does not state the disjoint-files reason and cite 0050"
fi
# The "names 0137" assertion was deleted by 0234 S6, which settles parallel develop in 0137's place
# and enforces it in ./claim and --drive (0234 AC27-AC30); per CLAUDE.md *Tests* a prose guard reding
# on a correct rewording is deleted, not re-anchored.
if says "$SKILL" "Step 5" 'its ticket id'; then
  ok "FR7 — a design dispatch event carries its ticket id in the run log"
else
  bad "0134 FR7 — Step 5 does not require a design dispatch to carry its ticket id; the ledger cannot pair its window"
fi

echo "0134 AC8/FR5 — the supervisor waits for the claim and never dispatches design twice for one id"
if says "$SKILL" "$DSEC" 'reads held'; then
  ok "the section waits until the design row reads held before re-calling --drive"
else
  bad "0134 AC8 — nothing says to wait for the design claim before re-calling --drive; the repeated exit 4 starts a second session"
fi
if says "$SKILL" "$DSEC" 'never a second design session'; then
  ok "and forbids a second design session for an id already dispatched"
else
  bad "0134 FR5 — the section does not forbid a second design session on one ticket"
fi

# The check itself, extracted from the skill's fenced block that carries the token.
dwcheck="$FIX/design-windows.sh"
awk -v tok='design-windows' '
  /^```/ {
    if (inside) { if (hit) { for (i = 0; i < n; i++) print buf[i]; exit } ; n = 0; hit = 0 }
    inside = !inside; next
  }
  inside { buf[n++] = $0; if (index($0, tok)) hit = 1 }
' "$SKILL" > "$dwcheck" 2>/dev/null || true
if [ -s "$dwcheck" ]; then
  ok "the skill prescribes a runnable design-windows check"
else
  bad "0134 AC2/AC8 — the skill carries no fenced design-windows check; FR2 and FR5 are prose only"
fi

# $1 fixture name, $2 the run log body. Prints what the prescribed check prints over it.
dw_run() {
  dw_dir="$FIX/dw-$1"
  mkdir -p "$dw_dir/.tickets/runs"
  printf '%s\n' "$2" > "$dw_dir/.tickets/runs/r-dw.jsonl"
  ( cd "$dw_dir" && RUN_ID=r-dw sh "$dwcheck" 2>&1 ) || true
}

# AC1's shape: a design session dispatched and not yet answered while develop runs.
dw_open="$(dw_run open '{"ts":"2026-09-12T09:00:00Z","run":"r-dw","event":"dispatch","stage":"develop","session_id":"s-dev","tickets":["0301"]}
{"ts":"2026-09-12T09:01:00Z","run":"r-dw","event":"dispatch","stage":"design","session_id":"s-des","tickets":["0302"]}')"
case "$dw_open" in
  *"open 0302"*) ok "a design session with no outcome reads open, so the tail waits and 0302 is not re-dispatched" ;;
  *) bad "0134 AC2/AC8 — the check did not report 0302 open; it printed [$dw_open]" ;;
esac
case "$dw_open" in
  *0301*) bad "0134 AC2 — the check reported the develop session as a design window: [$dw_open]" ;;
  *) ok "and a develop session is not reported as a design window" ;;
esac

# The tail's precondition met: the outcome closes the window, and an outcome carrying ticket
# OBJECTS closes it too, since both shapes appear in this suite's run logs.
dw_closed="$(dw_run closed '{"ts":"2026-09-12T09:01:00Z","run":"r-dw","event":"dispatch","stage":"design","session_id":"s-des","tickets":["0302"]}
{"ts":"2026-09-12T09:40:00Z","run":"r-dw","event":"outcome","stage":"design","session_id":"s-des","tickets":[{"id":"0302"}]}')"
case "$dw_closed" in
  *"closed 0302"*) ok "an answered design session reads closed, so the tail may be dispatched" ;;
  *) bad "0134 AC2 — the check did not report 0302 closed after its outcome; it printed [$dw_closed]" ;;
esac
case "$dw_closed" in
  *"open "*) bad "0134 AC2 — an answered design session still reads open, so the tail would wait forever: [$dw_closed]" ;;
  *) ok "and nothing reads open once every design session has answered" ;;
esac

# 0188 AC16 — a retro dispatched while a design window is open: the check still reports it open,
# which is the condition Step 6 refuses the tail on.
dw_retro="$(dw_run retro '{"ts":"2026-09-12T09:01:00Z","run":"r-dw","event":"dispatch","stage":"design","session_id":"s-des","tickets":["0003"]}
{"ts":"2026-09-12T09:05:00Z","run":"r-dw","event":"dispatch","stage":"retro","session_id":"s-ret","tickets":[]}')"
case "$dw_retro" in
  *"open 0003"*) ok "0188 AC16 — a design dispatch with no outcome, then a retro dispatch, reads open 0003" ;;
  *) bad "0188 AC16 — the check did not report 0003 open beside a retro dispatch; it printed [$dw_retro]" ;;
esac

echo "0134 AC5 — a design and a develop writer on one backlog both land, the busy one retrying"
if says "$SKILL" "$DSEC" 'retries'; then
  ok "the section says a writer meeting a busy lock retries rather than giving up"
else
  bad "0134 AC5 — the section does not say a busy lock is retried; ./claim refuses rather than waits"
fi

# mk_two_row_backlog <dir> — row 0001 at next: design, row 0002 at next: develop, the real
# claim/next/handoff scripts from the template every install scaffolds from.
mk_two_row_backlog() {
  tw="$1"
  rm -rf "$tw"; mkdir -p "$tw/.tickets/items"
  git -C "$tw" init -q -b main
  git -C "$tw" config user.email test@example.invalid
  git -C "$tw" config user.name "sprint test"
  {
    printf '# Backlog\n\n| ID | Title | Next | Status | Parent |\n|------|-------|------|--------|--------|\n'
    printf '| 0001 | A design row | design | ready |  |\n'
    printf '| 0002 | A develop row | develop | ready |  |\n'
  } > "$tw/.tickets/QUEUE.md"
  for tw_pair in 0001:design 0002:develop; do
    tw_id="${tw_pair%%:*}"; tw_next="${tw_pair#*:}"
    printf -- '---\nid: "%s"\ntitle: Fixture %s\ntype: feature\nnext: %s\nstatus: ready\nqa_level: unit\nsize: s\nparent:\nblocked_by: []\nexpects:\n  - src/%s.ts  # new\nclaimed_by:\nclaimed_at:\ntouches:\n---\n\n## Problem\n\nA fixture.\n' \
      "$tw_id" "$tw_id" "$tw_next" "$tw_id" > "$tw/.tickets/items/$tw_id-fixture.md"
  done
  for s in claim next handoff; do
    cp "$ROOT/skills/queue/templates/$s" "$tw/.tickets/$s"
    chmod +x "$tw/.tickets/$s"
  done
  git -C "$tw" add -A
  git -C "$tw" commit -q -m fixture
}

TW="$FIX/two-writer"
mk_two_row_backlog "$TW"
mkdir "$TW/.tickets/.lock"
printf 'claim 9999 by held\n' > "$TW/.tickets/.lock/held-by"

# The control AC5 warns about: one claim, no retry, against a busy lock refuses outright.
if ( cd "$TW" && .tickets/claim 0001 tokc ) >/dev/null 2>&1; then
  bad "0134 AC5 — ./claim took a busy lock; the fixture cannot model the retry it exists for"
else
  ok "control — a single ./claim against a busy lock refuses rather than waits"
fi

# claim_retrying <id> <token> — the writer AC5 describes: refused, it waits and tries again. The
# number of refusals is recorded so the case can show both writers really met the busy lock.
claim_retrying() {
  cr_n=0
  until ( cd "$TW" && .tickets/claim "$1" "$2" ) >/dev/null 2>&1; do
    cr_n=$((cr_n + 1))
    [ "$cr_n" -lt 150 ] || return 1
    sleep 0.1
  done
  printf '%s' "$cr_n" > "$FIX/tw-refusals-$2"
}
claim_retrying 0001 tokd & tw_p1=$!
claim_retrying 0002 toke & tw_p2=$!
sleep 1
rm -rf "$TW/.tickets/.lock"
tw_rc1=0; wait "$tw_p1" || tw_rc1=$?
tw_rc2=0; wait "$tw_p2" || tw_rc2=$?

if [ "$tw_rc1" = 0 ] && [ "$tw_rc2" = 0 ]; then
  ok "both writers land once the lock is free"
else
  bad "0134 AC5 — a retrying writer gave up (design rc $tw_rc1, develop rc $tw_rc2)"
fi
if [ "$(cat "$FIX/tw-refusals-tokd" 2>/dev/null || echo 0)" -ge 1 ] && [ "$(cat "$FIX/tw-refusals-toke" 2>/dev/null || echo 0)" -ge 1 ]; then
  ok "and both met the busy lock first, so the retry is what landed them"
else
  bad "0134 AC5 — a writer never met the busy lock; the case did not exercise the retry"
fi
if grep -q '^| 0001 | A design row | design | in-progress |' "$TW/.tickets/QUEUE.md" \
   && grep -q '^| 0002 | A develop row | develop | in-progress |' "$TW/.tickets/QUEUE.md"; then
  ok "both rows read in-progress — neither write was lost"
else
  bad "0134 AC5 — a row was lost: $(grep '^| 000' "$TW/.tickets/QUEUE.md" | tr '\n' ' ')"
fi
# `claim` writes the token quoted; either spelling is the same owner.
if grep -qE '^claimed_by: "?tokd"?$' "$TW/.tickets/items/0001-fixture.md" \
   && grep -qE '^claimed_by: "?toke"?$' "$TW/.tickets/items/0002-fixture.md"; then
  ok "and each item carries its own writer's token"
else
  bad "0134 AC5 — an item does not carry its own writer's token"
fi
tw_commits="$(git -C "$TW" log --oneline | grep -c 'Claim 000' || true)"
if [ "$tw_commits" = 2 ]; then
  ok "each claim landed as its own commit, taken under the lock"
else
  bad "0134 AC5 — expected 2 claim commits, got $tw_commits"
fi
if [ -z "$(git -C "$TW" status --porcelain -- .tickets/QUEUE.md .tickets/items)" ]; then
  ok "and nothing either writer touched is left uncommitted"
else
  bad "0134 AC5 — a write is left uncommitted: $(git -C "$TW" status --porcelain | tr '\n' ' ')"
fi

# Rewritten by 0188 on the user's call (2026-09-24): a design row no longer halts the run at the
# scope's edge. The proposal plans from the first develop-ready row and names the design rows taken.
echo "0134 AC9 / 0188 AC14 — the proposal plans from the first develop-ready row"
if says "$SKILL" "$PROPSEC" 'plan from the first develop-ready row' && \
   says "$SKILL" "$PROPSEC" "take the related design rows and the next sprint's head, nothing else"; then
  ok "the proposal plans from the first develop-ready row, taking the related design rows and the next head"
else
  bad "0188 AC14 — the proposal does not say to plan from the first develop-ready row and take the related design rows and the next sprint's head, nothing else"
fi
if says "$SKILL" "$PROPSEC" 'outranks the gate, name it as where the run will'; then
  bad "0188 AC14 — the proposal still names an outranking design row as where the run will stop"
else
  ok "and no longer names an outranking design row as where the run will stop"
fi
# The premise: the one --propose call already carries that row, so naming it costs no second read.
PR="$FIX/propose-edge"
mk_two_row_backlog "$PR"
pr_rc=0; pr_out="$( cd "$PR" && .tickets/next --drive --propose 2>&1 )" || pr_rc=$?
# REWRITTEN BY 0159: the row is now DISPATCHED rather than escalated, and refusing it as out of
# scope is the supervisor's job, not the script's. The premise is unchanged in substance — the one
# --propose call already names that row, so reporting it as the scope's edge costs no second read.
# 0188 (the user's call, 2026-09-24) keeps this premise: the decision line still names the design row,
# while the PROPOSE block plans from the develop head below it (tests/next-design.test.sh, 0188 AC1).
if [ "$pr_rc" = 0 ] && printf '%s' "$pr_out" | grep -q '^DISPATCH  design 0001'; then
  ok "premise — --drive --propose names the design row, from the call the proposal already makes"
else
  bad "0134 AC9 premise — --drive --propose over a design row above a develop row did not name 0001 (rc $pr_rc): $(printf '%s' "$pr_out" | tr '\n' ' ' | cut -c1-200)"
fi

echo "0154 AC1 — SKILL.md has a step instructing findings parking under the backlog lock"
if says "$SKILL" "Step 9" 'parks findings' || says "$SKILL" "Step 8" 'parks findings' || \
   grep -q 'parks findings under the' "$SKILL" 2>/dev/null; then
  ok "SKILL.md instructs the supervisor to park findings under the lock"
else
  bad "0154 AC1 — no instruction to park findings under the lock; sprint's own tooling discoveries are lost when the conversation ends"
fi

# Re-verification 2026-09-13: the parking paragraph said "append to FINDINGS.md" and cited no
# routing, so on any project but this one a sprint's findings about its own tooling land in the
# wrong buffer. Asserted on THAT paragraph, unwrapped, not the file: the conventions citation at
# the top of the skill is about resolving conventions and would satisfy a file-wide grep.
echo "0154 FR1 — the parking paragraph routes findings per references/CONVENTIONS.md"
PARK_PARA="$(awk '
  /^\*\*The supervisor parks findings/ { inside = 1 }
  inside && /^[[:space:]]*$/ { exit }
  inside { print }
' "$SKILL" 2>/dev/null | tr '\n' ' ' | tr -s ' ')"
case "$PARK_PARA" in
  *'`references/CONVENTIONS.md`, *Routing a finding to the repo it is about*'*) ok "the parking paragraph cites Routing a finding to the repo it is about" ;;
  *) bad "0154 FR1 — the parking paragraph does not route per references/CONVENTIONS.md, Routing a finding to the repo it is about: ${PARK_PARA:-no paragraph}" ;;
esac
case "$PARK_PARA" in
  *'tools.path'*) ok "and names tools.path as where a finding about the sprint's own tooling goes" ;;
  *) bad "0154 FR1 — the parking paragraph does not send tooling findings to the tools repo at tools.path" ;;
esac

echo "0154 FR2 — Steps 8 and 9 prohibitions name findings parking as permitted"
if section "$SKILL" "Step 8" | grep -qF 'findings'; then
  ok "Step 8 names findings parking as permitted"
else
  bad "0154 FR2 — Step 8 prohibitions carry no findings parking exemption; the two sections read as contradicting"
fi

echo "0153 AC1 — Step 1 staleness rule does not key on a pid being alive"
if section "$SKILL" "Step 1" | grep -qE 'pid.*alive|alive.*pid|pgrep|kill -0|\$\$.*alive|alive.*\$\$'; then
  bad "0153 AC1 — Step 1 still checks whether a pid is alive; a fresh-shell pid is always dead"
else
  ok "Step 1 staleness rule carries no pid-alive check"
fi

echo "0153 NFR — Step 1 says why a pid cannot serve, in one clause"
if section "$SKILL" "Step 1" | grep -qF 'pid cannot serve'; then
  ok "Step 1 names why a pid cannot serve"
else
  bad "0153 NFR — Step 1 has no clause explaining why a pid cannot serve; add it so the rule is not restored as tidying"
fi

# Re-verification 2026-09-13 found the first form of this guard satisfied by Step 3 merely NAMING
# `.active/` (mutation M4), and the rule itself refreshing only BEFORE the call: a stage waited on
# for longer than lock_stale_seconds (a queue stage took 860 s against 900) handed a live run to a
# second supervisor. So the claim is asserted on the code block that does the refreshing: a loop that
# writes held-by, running for the whole dispatch, at an interval well inside the stale age.
echo "0153 AC2 — Step 3 refreshes the liveness signal throughout the wait on a stage"
HEARTBEAT="$(awk '
  index($0, "## Step 3") == 1 { inside = 1; next }
  /^## / { inside = 0 }
  inside && /^```/ { if (infence) { if (body ~ /\.active\/held-by/) printf "%s", body; body = "" } infence = !infence; next }
  inside && infence { body = body $0 "\n" }
' "$SKILL" 2>/dev/null)"
# Three rounds of grepping the heartbeat's TEXT each left a shape green that refreshes nothing: a
# write aimed at `held-by.beat`, a literal timestamp, the write line commented out, the function
# defined and never started (M-target, M-notime, M-comment, M-nocall). AC2 is a claim about every way
# the block can fail to refresh, so the block is RUN rather than read: extracted as written, only the
# `sleep` shortened and the dispatch comment replaced by a stand-in that samples held-by each second.
# The samples must be the fixture run id with a UTC stamp, and the stamp must advance; after the
# block's own `kill`, the file must stop changing.
BEAT_DIR="$FIX/0153-heartbeat"
BEAT_HELD="$BEAT_DIR/.tickets/runs/.active/held-by"
mkdir -p "$BEAT_DIR/.tickets/runs/.active"
cat > "$BEAT_DIR/standin" <<'STANDIN'
for i in 1 2 3 4; do sleep 1; cat .tickets/runs/.active/held-by >> samples 2>/dev/null || echo MISSING >> samples; done
STANDIN
printf '%s' "$HEARTBEAT" | awk -v standin="$BEAT_DIR/standin" '
  /^#.*dispatch/ { while ((getline line < standin) > 0) print line; next }
  { gsub(/sleep [0-9]+/, "sleep 1"); print }
' > "$BEAT_DIR/beat.sh"
: > "$BEAT_DIR/samples"
(cd "$BEAT_DIR" && RUN_ID=run-fixture-0153-beat sh beat.sh >/dev/null 2>&1) || true
BEAT_STAMPS="$(grep -E '^run-fixture-0153-beat [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$' "$BEAT_DIR/samples" | cut -d' ' -f2 | uniq || true)"
BEAT_BAD="$(grep -cvE '^run-fixture-0153-beat [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$' "$BEAT_DIR/samples" || true)"
BEAT_DISTINCT="$(printf '%s\n' "$BEAT_STAMPS" | grep -c . || true)"
if [ "$BEAT_BAD" = 0 ] && [ "$BEAT_DISTINCT" -ge 2 ] && printf '%s\n' "$BEAT_STAMPS" | sort -c; then
  ok "run as written, the Step 3 heartbeat rewrites .tickets/runs/.active/held-by with an advancing UTC stamp ($BEAT_DISTINCT distinct) while the dispatch stands in"
else
  bad "0153 AC2 — run as written, the Step 3 heartbeat did not keep held-by advancing during the dispatch ($BEAT_DISTINCT distinct stamps, $BEAT_BAD bad samples); samples: $(tr '\n' '|' < "$BEAT_DIR/samples")"
fi
BEAT_AFTER="$(cat "$BEAT_HELD" 2>/dev/null || true)"
sleep 2
if [ "$BEAT_DISTINCT" -ge 2 ] && [ "$BEAT_AFTER" = "$(cat "$BEAT_HELD" 2>/dev/null || true)" ]; then
  ok "and once the block kills it, held-by stops changing"
else
  bad "0153 AC2 — held-by was not refreshed during the dispatch, or kept changing after the block killed the heartbeat"
fi
BEAT_SLEEP="$(printf '%s' "$HEARTBEAT" | sed -n 's/.*sleep \([0-9][0-9]*\).*/\1/p' | head -1)"
STALE_AGE="$(awk '/^lock_stale_seconds:/ { print $2 }' "$ROOT/.tickets/config.yml")"
if [ -n "$BEAT_SLEEP" ] && [ -n "$STALE_AGE" ] && [ $((BEAT_SLEEP * 5)) -le "$STALE_AGE" ]; then
  ok "the heartbeat interval (${BEAT_SLEEP}s) fits at least five times inside lock_stale_seconds (${STALE_AGE}s)"
else
  bad "0153 FR1 — heartbeat interval '${BEAT_SLEEP:-none}' does not fit five times inside lock_stale_seconds '${STALE_AGE:-none}'"
fi
if printf '%s' "$HEARTBEAT" | awk '/&[[:space:]]*[A-Za-z_]*=?\$!|& *$/{s=NR} /dispatch/{if (s) d=NR} /kill /{if (d) k=1} END{exit !k}'; then
  ok "the loop is started in the background before the dispatch and stopped after it"
else
  bad "0153 FR1 — the heartbeat is not backgrounded before the dispatch and killed after it, so it does not span the wait"
fi
if printf '%s' "$HEARTBEAT" | grep -qF 'kill -0 "$$"'; then
  ok "and it stops with the dispatching shell, so a dead supervisor's marker still ages"
else
  bad "0153 FR1 — the heartbeat does not stop when its shell dies; an orphaned loop would keep a dead run looking alive"
fi

# 0234 AC25 (was 0170 AC1) — `kill "$BEAT"` alone stops the loop's subshell and orphans the `sleep` it
# is blocked on (run-20260913T222409Z: a `sleep 60` with ppid 1 outliving its dispatch). The same
# extraction is RUN with a shortened interval, 9 s rather than the 1 s the 0153 run above uses, so an
# orphan outlives the block by seconds and the check is not a race against its natural end: the stand-in records the
# loop's children mid-dispatch, and once the block's own stop has run, none may remain. An empty
# record would make the check vacuous, so it is asserted non-empty first. Survivors are killed here
# either way, so a red leaves no process behind.
echo "0234 AC25/AC26 — the heartbeat's stop leaves no descendant alive, and the beat still advances"
KIDS_DIR="$FIX/0234-heartbeat-kids"
mkdir -p "$KIDS_DIR/.tickets/runs/.active"
case "$(uname -s)" in
MINGW*|MSYS*) skip "0234 AC25, 0247 AC3 — no pgrep, ps -o or zombies under Git Bash; the heartbeat stop is unverified on Windows" ;;
*)
cat > "$KIDS_DIR/standin" <<'STANDIN'
sleep 1; pgrep -P "$BEAT" > kids || true
STANDIN
printf '%s' "$HEARTBEAT" | awk -v standin="$KIDS_DIR/standin" '
  /^#.*dispatch/ { while ((getline line < standin) > 0) print line; next }
  { gsub(/sleep [0-9]+/, "sleep 9"); print }
' > "$KIDS_DIR/beat.sh"
: > "$KIDS_DIR/kids"
(cd "$KIDS_DIR" && RUN_ID=run-fixture-0234-kids sh beat.sh >/dev/null 2>&1) || true
KIDS_SEEN="$(grep -c . "$KIDS_DIR/kids" || true)"
# heartbeat_survivors <pid-file> — the pids listed in it that are still RUNNING after a 2 s settle.
# Running means present and not a zombie (0247 AC3, below): `kill -0` answers yes for a zombie, and
# the stop leaves one behind whenever it kills the loop before the loop reaps its `sleep`. The settle
# covers a SIGTERM still pending on a loaded machine; a real orphan sleeps 9 s, so it outlives it.
running_pid() {
  rp_stat="$(ps -o stat= -p "$1" 2>/dev/null)" || return 1
  case "$rp_stat" in *Z*|'') return 1 ;; esac
}
heartbeat_survivors() {
  hs_left=""
  for hs_pid in $(cat "$1"); do
    hs_n=0
    while running_pid "$hs_pid" && [ "$hs_n" -lt 20 ]; do sleep 0.1; hs_n=$((hs_n + 1)); done
    if running_pid "$hs_pid"; then hs_left="$hs_left $hs_pid"; fi
  done
  printf '%s' "$hs_left"
}
KIDS_LEFT="$(heartbeat_survivors "$KIDS_DIR/kids")"
for kid in $KIDS_LEFT; do kill "$kid" 2>/dev/null || true; done
if [ "$KIDS_SEEN" -ge 1 ] && [ -z "$KIDS_LEFT" ]; then
  ok "run as written, the Step 3 stop leaves none of the heartbeat's $KIDS_SEEN child process(es) alive"
else
  bad "0234 AC25 — after the Step 3 stop, heartbeat children survived (seen: $KIDS_SEEN, alive:${KIDS_LEFT:- none}); kill the loop's descendants (pkill -P \"\$BEAT\") before the loop itself"
fi

# 0247 AC3 — a ZOMBIE is not a survivor. The mechanism above this case's fix: `pkill -P "$BEAT"` kills
# the `sleep 9`, then `kill "$BEAT"` kills the loop before it reaps that sleep, so the sleep is left
# dead-but-unreaped and is re-parented to PID 1. `kill -0` SUCCEEDS on a zombie, so until PID 1 reaps
# it the check read a correctly stopped heartbeat as an orphan. Where PID 1 reaps late -- a container
# whose init is not a reaper, or any machine under load -- that is the intermittent `0234 AC25` red
# 0165's clean child copy hit (seen: 1, alive: <pid>), 1 run in 12 with three copies running at once.
# The zombie is FORCED here rather than waited for: a shell that backgrounds a `sleep 1` and then
# execs into a `sleep` never waits on it, so the dead child stays a zombie for as long as that sleep
# runs. It must die AFTER the exec: a `sleep 0` could die first, the shell then reaped it, and the
# case red on a macOS runner with no zombie to look at (2026-12-26). A live control beside it keeps the helper from passing by calling everything dead.
echo "0247 AC3 — the heartbeat survivor check counts a zombie as dead and a running process as alive"
ZDIR="$FIX/0247-zombie"
mkdir -p "$ZDIR"
sh -c 'sleep 1 & echo $! > "$1/zombie"; exec sleep 8' sh "$ZDIR" & Z_HOLDER=$!
sleep 8 & Z_LIVE=$!
z_n=0
until [ -s "$ZDIR/zombie" ] && ps -o stat= -p "$(cat "$ZDIR/zombie")" 2>/dev/null | grep -q Z; do
  z_n=$((z_n + 1))
  [ "$z_n" -lt 50 ] || break
  sleep 0.1
done
if ! { [ -s "$ZDIR/zombie" ] && ps -o stat= -p "$(cat "$ZDIR/zombie")" 2>/dev/null | grep -q Z; }; then
  bad "0247 AC3 — the fixture never produced a zombie, so the case below would prove nothing"
else
  cp "$ZDIR/zombie" "$ZDIR/pids"
  echo "$Z_LIVE" >> "$ZDIR/pids"
  Z_LEFT="$(heartbeat_survivors "$ZDIR/pids")"
  if [ "$Z_LEFT" = " $Z_LIVE" ]; then
    ok "a dead-but-unreaped child is not reported as surviving the stop, and a running one is"
  else
    bad "0247 AC3 — the survivor check reported '${Z_LEFT:-nothing}' for a zombie $(cat "$ZDIR/zombie") and a running $Z_LIVE; it must report only the running one"
  fi
fi
kill "$Z_HOLDER" "$Z_LIVE" 2>/dev/null || true
wait "$Z_HOLDER" "$Z_LIVE" 2>/dev/null || true
;;
esac
# 0234 AC26 (was 0170 AC2) — the stop must not cost the refresh. The 0153 AC2 run above is the same
# extraction, stop included, so its advancing stamps are this criterion's evidence too.
if [ "$BEAT_BAD" = 0 ] && [ "$BEAT_DISTINCT" -ge 2 ]; then
  ok "with that stop, held-by still advanced while the dispatch stood in ($BEAT_DISTINCT distinct stamps)"
else
  bad "0234 AC26 — with the Step 3 stop, held-by did not advance during the dispatch ($BEAT_DISTINCT distinct stamps, $BEAT_BAD bad samples)"
fi
if says "$SKILL" "Step 1" 'however long a stage runs'; then
  ok "Step 1 says the signal stays fresh however long a stage runs"
else
  bad "0153 FR1 — Step 1 does not say the signal stays fresh however long a stage runs"
fi

# run-20260913T034946Z: the dispatch named no model, so every stage ran on whatever the CLI
# defaulted to (claude-sonnet-4-6) and a verify closed four tickets with conventions_resolved null.
#
# 0187 AC8 moved the alias from the dispatch to the probe: the floor is now that the run's model is
# RESOLVED from `opus`, so the assertion is on the probe block, and the dispatch carries the id.
echo "run-20260913T034946Z — the run resolves its model from opus at the probe, and Step 3 says why"
nth_block() { # <file> <closing-fence line> — the body of the fenced block that closes there
  awk -v end="$2" '{ l[NR] = $0 } /^```/ && NR < end { s = NR } NR == end { for (i = s + 1; i < end; i++) print l[i]; exit }' "$1"
}
PROBE_BODY="$(for n in $(probe_blocks "$SKILL"); do nth_block "$SKILL" "$n"; done)"
if printf '%s\n' "$PROBE_BODY" | grep -qE -- '--model opus( |$)'; then
  ok "the step-1-probe passes --model opus, so the run's id is resolved from the Opus alias"
else
  bad "run-20260913T034946Z — the probe resolves no model from opus; stages run on the CLI default, which was claude-sonnet-4-6"
fi
if section "$SKILL" "Step 3" | grep -qF 'thinking work'; then
  ok "Step 3 says stages are thinking work, so the model is not downgraded as tidying"
else
  bad "run-20260913T034946Z — Step 3 carries no reason for --model opus; it will be dropped or downgraded for cost"
fi

# --- 0187 — the alias is resolved once per run and the concrete id is dispatched -----------------
# run-20260922T031109Z: `opus` resolved to claude-opus-5 for the gates and claude-opus-5-5 for the
# queue sweep, and the retro's resumed legs split 50/29 between them. Nothing in the log said which.
echo "0187 — a run pins the model its probe resolved, and its log names it per session"
DISPATCH_BODY="$(for n in $(dispatch_blocks "$SKILL"); do nth_block "$SKILL" "$n"; done)"
if printf '%s\n' "$DISPATCH_BODY" | grep -qF -- '--model "$RUN_MODEL"' && \
   ! printf '%s\n' "$DISPATCH_BODY" | grep -qE -- '--model opus( |$)'; then
  ok "0187 AC1 — Step 3's dispatch passes --model \"\$RUN_MODEL\", not --model opus"
else
  bad "0187 AC1 — Step 3's dispatch block does not pass --model \"\$RUN_MODEL\" in place of --model opus"
fi
if says "$SKILL" "Step 3" 'run-20260922T031109Z' && says "$SKILL" "Step 3" 'the alias moved between dispatches of one run'; then
  ok "0187 AC1 — Step 3 names run-20260922T031109Z and says the alias moved between dispatches of one run"
else
  bad "0187 AC1 — Step 3 does not name run-20260922T031109Z and say the alias moved between dispatches of one run"
fi
if printf '%s\n' "$PROBE_BODY" | grep -qF -- '--session-id'; then
  ok "0187 AC2 — the step-1-probe pre-assigns --session-id, so its transcript can be found"
else
  bad "0187 AC2 — the step-1-probe carries no --session-id; nothing locates the transcript the model is read from"
fi
if says "$SKILL" "Step 1" "the resolved id is read from the probe's transcript, not its stdout"; then
  ok "0187 AC2 — Step 1 says the resolved id is read from the probe's transcript, not its stdout"
else
  bad "0187 AC2 — Step 1 does not say the resolved id is read from the probe's transcript, not its stdout"
fi
if says "$SKILL" "Step 3" "passes the run's resolved id" && \
   says "$SKILL" "Step 3" 'a resumed leg cannot re-resolve the alias' && \
   says "$SKILL" "Step 3" '50 turns of `claude-opus-5-5` beside 29 of `claude-opus-5`'; then
  ok "0187 AC3 — Step 3 says a --resume passes the run's resolved id, citing the 50/29 retro split"
else
  bad "0187 AC3 — Step 3 does not say a --resume passes the run's resolved id so a resumed leg cannot re-resolve the alias (50 turns of claude-opus-5-5 beside 29 of claude-opus-5)"
fi
if says "$SKILL" "Step 5" '`scope_confirmed` also carries `model`' && \
   says "$SKILL" "Step 5" 'every `dispatch` event carries the `model` it passed'; then
  ok "0187 AC4 — Step 5 says scope_confirmed carries model and every dispatch event carries model"
else
  bad "0187 AC4 — Step 5 does not say scope_confirmed carries model and every dispatch event carries the model it passed"
fi
if says "$SKILL" "Step 1" 'names no model, or more than one' && says "$SKILL" "Step 1" 'stops the run before the first stage'; then
  ok "0187 AC6 — Step 1 says a probe transcript naming no model, or more than one, stops the run before the first stage"
else
  bad "0187 AC6 — Step 1 does not say a probe naming no model, or more than one, stops the run before the first stage"
fi
if printf '%s\n%s\n' "$DISPATCH_BODY" "$PROBE_BODY" | grep -qF 'claude-opus-'; then
  bad "0187 AC7 — a dispatch or probe block carries a literal claude-opus- id; the pinned id must come from the run"
else
  ok "0187 AC7 — no dispatch or probe block carries a literal claude-opus- id"
fi

# AC5 and FR3 -- the two reads the skill hands the supervisor, EXTRACTED and EXECUTED over authored
# fixtures: a read that prints the wrong field, or reports one model where the log names none,
# reads perfectly well as prose.
marked_block() { # <file> <marker> — the body of the fenced block whose first line is that marker
  awk -v m="$2" '
    /^```/ { if (infence) { if (first == m) { printf "%s", body; exit }
                            infence = 0; body = ""; first = "" }
             else { infence = 1; first = "" } ; next }
    infence { if (first == "") first = $0; body = body $0 "\n" }
  ' "$1" 2>/dev/null || true
}
MPS="$(marked_block "$SKILL" '# model-per-session')"
LOG187="$FIX/run-fixture187.jsonl"
cat > "$LOG187" <<'EOF'
{"event":"scope_confirmed","run":"run-FIXTURE187","model":"fixture-model-alpha"}
{"event":"dispatch","run":"run-FIXTURE187","stage":"develop","session_id":"fixture-session-aaaa","tickets":["FIXTURE-A"],"model":"fixture-model-alpha"}
{"event":"outcome","run":"run-FIXTURE187","stage":"develop","session_id":"fixture-session-aaaa"}
{"event":"dispatch","run":"run-FIXTURE187","stage":"verify","session_id":"fixture-session-bbbb","tickets":["FIXTURE-A"],"model":"fixture-model-beta"}
EOF
if [ -z "$MPS" ]; then
  bad "0187 AC5 — Step 5 carries no '# model-per-session' block; there is no read to run"
else
  rc187=0; out187="$(printf '%s' "$MPS" | RUN_LOG="$LOG187" sh 2>&1)" || rc187=$?
  if [ "$rc187" = 0 ] && \
     printf '%s\n' "$out187" | grep -q 'fixture-session-aaaa.*fixture-model-alpha' && \
     printf '%s\n' "$out187" | grep -q 'fixture-session-bbbb.*fixture-model-beta' && \
     [ "$(printf '%s\n' "$out187" | grep -c 'fixture-session-')" = 2 ]; then
    ok "0187 AC5 — the model-per-session read prints two distinct models, one per session id"
  else
    bad "0187 AC5 — the model-per-session read over a two-model log printed (rc $rc187): $out187"
  fi
  grep -v '"event":"scope_confirmed"' "$LOG187" | sed 's/,"model":"[^"]*"//' > "$LOG187.stripped"
  rc187=0; out187="$(printf '%s' "$MPS" | RUN_LOG="$LOG187.stripped" sh 2>&1)" || rc187=$?
  if [ "$rc187" != 0 ] && ! printf '%s\n' "$out187" | grep -q 'fixture-model-'; then
    ok "0187 AC5 — with the model fields removed the read fails rather than reporting one model"
  else
    bad "0187 AC5 — with the model fields removed the read exited $rc187 and printed: $out187"
  fi
fi

RRM="$(marked_block "$SKILL" '# resolve-run-model')"
H187="$FIX/home187"
mkdir -p "$H187/.claude/projects/fixture-project"
probe187() { # <transcript lines…> — writes the probe transcript, runs the block, prints rc:output
  printf '%s\n' "$@" > "$H187/.claude/projects/fixture-project/fixture-probe-uuid.jsonl"
  # Python on Windows reads USERPROFILE, not HOME.
  r=0; o="$(printf '%s' "$RRM" | HOME="$H187" USERPROFILE="$H187" RUN_PROBE_UUID=fixture-probe-uuid sh 2>&1)" || r=$?
  printf '%s:%s' "$r" "$o"
}
if [ -z "$RRM" ]; then
  bad "0187 FR3 — Step 1 carries no '# resolve-run-model' block; nothing reads the id from the transcript"
else
  A='{"type":"assistant","message":{"role":"assistant","model":"fixture-model-alpha"}}'
  B='{"type":"assistant","message":{"role":"assistant","model":"fixture-model-beta"}}'
  U='{"type":"user","message":{"role":"user","content":"x"}}'
  case "$(probe187 "$U" "$A" "$A")" in
    0:fixture-model-alpha) ok "0187 FR3 — a probe transcript naming one model resolves to that id" ;;
    *) bad "0187 FR3 — a one-model probe transcript did not resolve to its id: $(probe187 "$U" "$A" "$A")" ;;
  esac
  case "$(probe187 "$A" "$B")" in
    0:*) bad "0187 AC6 — a probe transcript naming two models resolved anyway: $(probe187 "$A" "$B")" ;;
    *) ok "0187 AC6 — a probe transcript naming two models fails the resolution" ;;
  esac
  case "$(probe187 "$U")" in
    0:*) bad "0187 AC6 — a probe transcript naming no model resolved anyway: $(probe187 "$U")" ;;
    *) ok "0187 AC6 — a probe transcript naming no model fails the resolution" ;;
  esac
fi

# The same run: an account session limit stopped develop mid-gate, and `claude -p --resume` on the
# same session id finished it with a valid outcome. Here that stop is routine, not a recovery.
echo "run-20260913T034946Z — Step 7 resumes a stage stopped by a session limit"
S7="$(section "$SKILL" "Step 7")"
case "$S7" in
  *'session limit'*'--resume'*|*'--resume'*'session limit'*) ok "Step 7 resumes a session-limit stop with --resume" ;;
  *) bad "run-20260913T034946Z — Step 7 has no session-limit case; a routine stop reads as a human's recovery and the run halts" ;;
esac
case "$S7" in
  *'what that session has left'*) ok "Step 7 caps a resume at what the stopped session has left" ;;
  *) bad "run-20260913T034946Z — Step 7 does not size a resume's cap from what the session has left; a fresh base cap double-grants it" ;;
esac
case "$S7" in
  *limit_hit*resumed*) ok "Step 7 logs limit_hit and resumed events, so the wait is separable from the work" ;;
  *) bad "run-20260913T034946Z — Step 7 logs no limit_hit/resumed events; wall-clock counts the wait as work (646 min recorded)" ;;
esac

# --- 0163 AC3 — the run log names the session the bound is computed over ------------------------
# Without the id in the log, `harvest-usage.sh --run` has nothing to narrow by and reports the whole
# transcript directory under a heading naming one run: 4,249 turns for run-20260913T034946Z.
echo "0163 AC3 — Step 5's scope_confirmed carries the supervisor's own session id"
if section "$SKILL" "Step 5" | grep -qF 'supervisor_session'; then
  ok "Step 5 records supervisor_session on scope_confirmed"
else
  bad "0163 AC3 — Step 5 names no supervisor_session; --run has nothing to bound by and spans the whole store"
fi
if section "$SKILL" "Step 5" | grep -qF 'CLAUDE_CODE_SESSION_ID'; then
  ok "and says where the id comes from, so it is not left to the supervisor to invent"
else
  bad "0163 AC3 — Step 5 does not name CLAUDE_CODE_SESSION_ID as the source of supervisor_session"
fi

echo "run-20260913T034946Z — Step 5 marks a rerun supervised from a conversation that drove an earlier run"
if section "$SKILL" "Step 5" | grep -qF 'supervisor_context'; then
  ok "Step 5 records supervisor_context on scope_confirmed"
else
  bad "run-20260913T034946Z — Step 5 has no supervisor_context marker; a rerun's inflated supervisor figures read as comparable"
fi

# The 2026-09-13 retro landed these from FINDINGS.md entries parked by run-20260913T151122Z and
# run-20260913T222409Z. Presence greps, and honest about it: each proves the lesson is written in the
# section a supervisor or verify session reads at that moment, never that a session obeyed it.
VERIFY_SKILL="$ROOT/skills/verify/SKILL.md"
guard_says() { # <file> <section> <phrase> <ok text> <bad text>
  if says_ci "$1" "$2" "$3"; then ok "$4"; else bad "$5"; fi
}
echo "retro 2026-09-13 — lessons from the September sprint runs"
# 0182 FR7 reversed the write-channel text these guards held (0176): the refusal is the harness's
# protected `.claude` path segment, so "heredoc, else `cp` it into place" was disproved (cp was
# refused 2026-10-10) and "not predictable by command shape" was explained. The rules now live once,
# in CONCURRENCY.md *When a backlog write is refused* (tests/backlog-location.test.sh AC6); Step 3
# cites them. What stays here is what Step 3 itself must still say.
echo "0182 — Step 3 cites the shared refused-write section and keeps its own two rules"
guard_says "$SKILL" "Step 3" '*When a backlog write is refused*' \
  "0182 FR7 — Step 3 cites *When a backlog write is refused*" \
  "0182 FR7 — Step 3 does not cite the shared section; an unattended stage refused a write has no rule"
guard_says "$SKILL" "Step 3" 'never leave the lock held' \
  "0176 AC6 — Step 3 still rules that a refused release is never taken at face value" \
  "0176 AC6 — Step 3 does not forbid accepting a refused release; a stage stops politely and blocks every claim and close in the repository"
guard_says "$SKILL" "Step 3" 'says so in its stdout' \
  "0176 Observability NFR — a stage that falls back reports the fallback" \
  "0176 Observability NFR — Step 3 lets a stage fall back silently; the refused command is unexplained in the stdout capture"
# 0176 AC3's prose guard ('Do not re-probe these') was deleted by 0265: re-probing is now a
# cost-reasoned default with an exception, so the guard red on the correct rewording (CLAUDE.md,
# *Tests*: deleted, not re-anchored).
if section "$ROOT/references/CONCURRENCY.md" "When a backlog write is refused" | grep -qF 'shutil.rmtree'; then
  ok "0176 AC5 — the shared section names the fallback form for a refused lock release"
else
  bad "0176 AC5 — no release fallback is named; a stage refused on removing the lock leaves it held"
fi

guard_says "$SKILL" "Step 3" 'outlive the supervisor' \
  "Step 3 captures stage stdout where it outlives the supervisor" \
  "retro 2026-09-13 — Step 3 does not place stage stdout beside the run log; a scratchpad capture was withdrawn mid-run"
guard_says "$SKILL" "Step 3" 'repo-relative' \
  "Step 3 tells a stage its evidence carries repo-relative paths" \
  "retro 2026-09-13 — Step 3's dispatch prompt rule names no repo-relative paths; a verify copied an absolute home path into public QA evidence"
guard_says "$SKILL" "Step 4" "wrapper's exit" \
  "Step 4 does not route on a background wrapper's exit" \
  "retro 2026-09-13 — Step 4 does not say a detached wrapper's exit is not the stage's; a finished stage escalates"
guard_says "$SKILL" "Step 7" 'host kill' \
  "Step 7 resumes a host kill that left a clean tree and a held claim" \
  "retro 2026-09-13 — Step 7 has no host-kill case; a low-memory kill reads as a cap kill and halts the run"
guard_says "$VERIFY_SKILL" "Step 5" 'execute the snippet' \
  "verify Step 5 names execution as the constraint for a guarded executable snippet" \
  "retro 2026-09-13 — verify Step 5 dictates grep shapes for an executable snippet; 0153 bounced three rounds"
guard_says "$VERIFY_SKILL" "Step 7" 'repo-relative' \
  "verify Step 7 writes QA evidence with repo-relative paths" \
  "retro 2026-09-13 — verify Step 7 allows an absolute path into QA evidence; measurement.test.sh's privacy NFR reds after the suite already ran"

# --- 0158 AC7 — a join decides batching, never selection ----------------------------------------
# The script-side rule is pinned by tests/next-proposal.test.sh; this is the prose half. Both files are read
# by a session deciding what goes into one gate, and prose that still reads as "a join selects" is
# how the rule gets widened back the next time the walk is edited.
DEVELOP_SKILL="$ROOT/skills/develop/SKILL.md"
echo "0158 AC7 — develop and sprint each say a join never selects over rank"
if grep -qF 'never selection' "$DEVELOP_SKILL"; then
  ok "skills/develop/SKILL.md states that a join decides batching and never selection"
else
  bad "skills/develop/SKILL.md does not say 'never selection' — 0158 FR4's gate sentence is gone"
fi
if says "$SKILL" "The proposal — what a person confirms before any stage runs" 'never selection'; then
  ok "sprint's proposal section states that a join decides batching and never selection"
else
  bad "sprint's proposal section does not say 'never selection' — 0158 FR4"
fi

# --- 0178 AC12 — a gate is bounded by gate_max_rows, not by rank adjacency -----------------------
# 0178 superseded 0158's contiguity bound. The 'never selection' guards above stay, because that
# sentence is still true — selection is the lead. What changed is the sentence after it, and a site
# left asserting adjacency beside a site asserting the cap is two rules standing at once. Each
# phrase is matched within ONE line, deliberately unflattened: the AC asks that the cap and its
# citation sit together, and a flattened section would pass them paragraphs apart.
# The lines of the `## <heading>` section in $1, unflattened.
section_lines() {
  awk -v want="$2" '
    index($0, "## " want) == 1 { inside = 1; next }
    /^## / { inside = 0 }
    inside
  ' "$1"
}
cap_cited_on_one_line() { grep -F 'gate_max_rows' | grep -qF '0178'; }

echo "0178 AC12 — each gate paragraph names gate_max_rows and 0178 on one line"
if section_lines "$SKILL" "The proposal — what a person confirms before any stage runs" | cap_cited_on_one_line; then
  ok "sprint's proposal section cites the cap and 0178 together"
else
  bad "sprint's proposal section has no line naming gate_max_rows with 0178"
fi
if awk '/^\*\*The dispatch unit is a gate/ { inside = 1 } inside && /^$/ { exit } inside' "$SKILL" \
  | cap_cited_on_one_line; then
  ok "sprint's 'dispatch unit is a gate' paragraph cites the cap and 0178 together"
else
  bad "sprint's 'dispatch unit is a gate' paragraph has no line naming gate_max_rows with 0178"
fi
if awk '/^\*\*A join decides batching and never selection/ { inside = 1 } inside && /^$/ { exit } inside' \
  "$DEVELOP_SKILL" | cap_cited_on_one_line; then
  ok "develop's gate definition cites the cap and 0178 together"
else
  bad "develop's gate definition has no line naming gate_max_rows with 0178"
fi
for skill_file in "$SKILL" "$DEVELOP_SKILL"; do
  for old in 'rank-adjacent' 'adjacent in rank' 'RANK CONTIGUITY'; do
    if grep -qF -- "$old" "$skill_file"; then
      bad "${skill_file#"$ROOT"/} still says '$old' — 0158's superseded bound"
    else
      ok "${skill_file#"$ROOT"/} no longer says '$old'"
    fi
  done
done

# --- 0168 AC7 — the tail waits for the end of confirmed scope ------------------------------------
# The script defers the gate; this is the half a supervisor reads. Step 6's old instruction was to
# start no further stage session the moment the gate crossed, which is the behaviour the user's rule
# reverses — prose left as it was would have a supervisor stopping a run the script is still
# dispatching.
echo "0168 AC7 — sprint no longer stops dispatch on a crossed gate, and passes the scope"
if grep -qF 'start no further stage session' "$SKILL"; then
  bad "sprint still says to start no further stage session — 0168 FR5's reversal is gone"
else
  ok "sprint does not tell a supervisor to stop dispatching on a crossed gate"
fi
# Bound to the COMMAND, not to Step 2. The section also EXPLAINS `--scope` in prose, so a
# section-scoped grep is satisfied by the explanation and stays green with the flag deleted from the
# command it documents — which is what a mutation of this guard showed it doing.
drive_cmd="$(awk '/^\.tickets\/next --drive/ { c = 1 } c { print; if ($0 !~ /\\$/) exit }' "$SKILL" | tr '\n' ' ')"
if printf '%s\n' "$drive_cmd" | grep -qF -- '--scope'; then
  ok "Step 2's --drive command passes --scope"
else
  bad "Step 2's --drive command does not pass --scope — the gate cannot see confirmed scope"
fi

# --- 0159 AC7 — no sprint sentence describes a ready design row as an escalation -----------------
# The script dispatches design now; prose left behind would have a supervisor halting a run the
# script is routing. Presence and absence are asserted separately, because adding the new sentence
# while leaving the old one is how one file comes to say both.
echo "0159 AC7 — sprint reads a DISPATCH  design line, and no longer exit 4"
if grep -qF 'DISPATCH  design' "$SKILL"; then
  ok "sprint names the design dispatch line"
else
  bad "0159 AC7 — sprint does not name 'DISPATCH  design'; the section still reads as an escalation"
fi
if grep -qF 'Exit 4 on an in-scope design row' "$SKILL"; then
  bad "0159 AC7 — sprint still calls an in-scope design row exit 4"
else
  ok "sprint no longer calls an in-scope design row exit 4"
fi
# SUBSTITUTED CHECK, recorded in 0159's notes. The criterion named the absence of `needs a person."*`,
# which was written against the depth example when its row was `next: design`. That example now names
# a `next: queue` row, which DOES need a person — so the check as specified reds a correct sentence.
# What it was for is the pairing, so the pairing is what is asserted: no line says `next: design` and
# `a person` together.
if grep -F 'next: design' "$SKILL" | grep -q 'a person'; then
  bad "0159 AC7 — a sprint line still pairs 'next: design' with a person's call: $(grep -F 'next: design' "$SKILL" | grep 'a person' | head -1)"
else
  ok "no sprint line describes a next: design row as a person's call"
fi

# --- 0160 — a verify pass nobody can trust is refused before it closes ---------------------------
# A verify session closed four tickets returning `conventions_resolved: null`, a placeholder
# `session_id`, and per-ticket test files in place of config's `unit` command. Three gaps, each
# independently sufficient; these are the two the supervisor owns, plus verify's own level row.
# 0179 superseded 0160 AC1's session-id comparison: the outcome carries no id to compare, so the
# guard now asserts the comparison is gone and the untrusted-pass paragraph names the two triggers
# that remain.
echo "0160 AC2 / 0179 AC3 — Step 4 compares no session id and names untrusted closes for re-verification"
if says "$SKILL" "Step 4 — Read the outcome, and nothing else" 'not the dispatched' \
   || says "$SKILL" "Step 4 — Read the outcome, and nothing else" 'session_id'; then
  bad "0179 AC3 — Step 4 still reads a session_id out of the outcome; the stage is never given one to report"
else
  ok "Step 4 reads no session_id from the outcome"
fi
if says "$SKILL" "Step 4 — Read the outcome, and nothing else" 'A malformed outcome, or one returning `conventions_resolved: null`, having reported'; then
  ok "the untrusted-pass paragraph names the malformed outcome and conventions_resolved: null as its triggers"
else
  bad "0179 AC3 — the untrusted-pass paragraph does not name its two triggers (malformed outcome, conventions_resolved: null)"
fi
echo "0179 AC2 — the Step 1 probe asks the model for no session_id"
# The probe runs against the real schema, which now refuses the property; a prompt still asking for
# it would have the model return an envelope the probe then rejects, and the host reads as broken.
probe_text="$(awk '/^```/ { if (infence) { if (body ~ /step-1-probe/) print body; infence = 0; body = "" } else { infence = 1 }; next } infence { body = body "\n" $0 }' "$SKILL")"
if [ -z "$probe_text" ]; then
  bad "0179 AC2 — no step-1-probe block found in the skill to read"
elif printf '%s' "$probe_text" | grep -q 'session_id'; then
  bad "0179 AC2 — the Step 1 probe prompt still names session_id: $(printf '%s' "$probe_text" | grep 'session_id' | head -1)"
else
  ok "the Step 1 probe prompt names no session_id"
fi
echo "0179 AC4 — Step 5's outcome event takes its session_id from the dispatch, never from stdout"
if grep -F 'dispatched UUID, written by the supervisor' "$SKILL" | grep -qF "never read from the stage's stdout"; then
  ok "the outcome event's session_id is written by the supervisor from its dispatch"
else
  bad "0179 AC4 — Step 5 does not say, on one line, that the outcome event's session_id is the dispatched UUID written by the supervisor and never read from stdout"
fi
if says "$SKILL" "Step 4 — Read the outcome, and nothing else" 're-verification'; then
  ok "Step 4 names ids closed on an untrusted pass as due for re-verification"
else
  bad "0160 AC2 — Step 4 names no ids for re-verification; a closed ticket has no path back to verify"
fi

echo "0160 AC5 — verify's unit row runs the project's configured command"
# Bound to the ROW, not to the file: `scoped to the change` is a phrase the skill may legitimately
# use elsewhere, and `commands.unit` appears in its own right further up.
unit_row="$(grep -F '| `unit` |' "$VERIFY_SKILL" | head -1)"
if [ -z "$unit_row" ]; then
  bad "0160 AC5 — verify's level table has no unit row to read"
else
  if printf '%s\n' "$unit_row" | grep -qF 'commands.unit'; then
    ok "the unit row names config.yml's commands.unit"
  else
    bad "0160 AC5 — verify's unit row does not name commands.unit: $unit_row"
  fi
  if printf '%s\n' "$unit_row" | grep -qF 'scoped to the change'; then
    bad "0160 AC5 — verify's unit row still says 'scoped to the change', which reads as permission to narrow"
  else
    ok "and no longer reads as permission to narrow"
  fi
fi

echo "0160 FR3 — verify writes the resolved conventions into the QA evidence close depends on"
if grep -qF 'Conventions: <resolved path>' "$VERIFY_SKILL"; then
  ok "verify names the Conventions: line close refuses without"
else
  bad "0160 FR3 — verify does not tell a session to write 'Conventions: <resolved path>'; close's refusal has nothing to read"
fi

# --- 0180 — a red baseline blocks the proposal, and a red no ticket owns gets a row --------------
# run-20260922T031109Z dispatched a six-ticket gate over a red nobody had noticed, and the repair
# then landed off the books as da524ce under 0176's claim. Presence greps, one phrase per case and
# each scoped to the section a session reads at that moment, so removing any one phrase reds
# exactly one line (AC1's "removing any one of them turns it red").
PROPOSAL="The proposal — what a person confirms before any stage runs"
CONFIG="$ROOT/.tickets/config.yml"
echo "0180 AC1 — Step 1 runs the unit suite at HEAD in a throwaway worktree, before the proposal"
guard_says "$SKILL" "Step 1" 'the baseline' \
  "0180 AC1 — Step 1 names the baseline check" \
  "0180 AC1 — Step 1 names no baseline check; a run can confirm a gate over a red it never looked at"
guard_says "$SKILL" "Step 1" 'at `HEAD`' \
  "0180 AC1 — the baseline runs at HEAD" \
  "0180 AC1 — the baseline names no commit; an untracked file another window is writing reads as the baseline"
guard_says "$SKILL" "Step 1" 'git worktree add --detach' \
  "0180 AC1 — the baseline runs in a throwaway worktree, never the shared tree" \
  "0180 AC1 — the baseline runs on the shared working tree"
guard_says "$SKILL" "Step 1" 'removed in the same turn' \
  "0180 AC1 — and the worktree is removed in the same turn" \
  "0180 AC1 — the baseline worktree is never removed"
guard_says "$SKILL" "Step 1" 'commands.unit_by_file' \
  "0180 AC1 — the baseline prefers commands.unit_by_file" \
  "0180 AC1 — the baseline names no per-file command; a fail-fast run stops at the first red file"
guard_says "$SKILL" "Step 1" 'lower bound' \
  "0180 FR1 — a fail-fast fallback's tally is labelled a lower bound" \
  "0180 FR1 — a fail-fast tally is presented as the whole count"
guard_says "$SKILL" "Step 1" 'on the depth line' \
  "0180 AC1 — the tally is reported on the depth line" \
  "0180 AC1 — the tally is not reported on the depth line"
guard_says "$SKILL" "Step 1" 'never pipe it' \
  "0180 FR1 — the baseline's output is redirected to a file, not piped" \
  "0180 FR1 — nothing stops the baseline being piped; a timed-out pipe delivers nothing"
# Round 5's clause table (develop 9849): each phrase below stayed green with only itself deleted,
# and was then absent from its section — the gap test verify Step 3 defines.
guard_says "$SKILL" "Step 1" 'the unit suite' \
  "0180 AC1 — the baseline runs the unit suite" \
  "0180 AC1 — the baseline names no suite; a worktree with nothing run in it reads as green"
guard_says "$SKILL" "Step 1" 'in a throwaway worktree' \
  "0180 AC1 — the worktree is named throwaway" \
  "0180 AC1 — the baseline's worktree is not called throwaway; it can be read as one to keep"
guard_says "$SKILL" "Step 1" 'where it is unset, run `commands.unit`' \
  "0180 AC1 — commands.unit is only the fallback, so unit_by_file is preferred" \
  "0180 AC1 — nothing orders the two commands; the fail-fast one can be run where the per-file one is set"
guard_says "$SKILL" "Step 1" 'report the tally' \
  "0180 AC1 — the baseline reports its tally" \
  "0180 AC1 — the baseline names no tally to report"

echo "0180 AC2 — a red baseline blocks the proposal, offers four answers, and records a waiver"
guard_says "$SKILL" "$PROPOSAL" 'blocks the proposal' \
  "0180 AC2 — a red baseline blocks the proposal" \
  "0180 AC2 — nothing says a red baseline blocks the proposal"
guard_says "$SKILL" "$PROPOSAL" 'does not end the run' \
  "0180 AC2 — and does not end the run" \
  "0180 AC2 — nothing says the red leaves the run alive; ending it sends the fix off the books"
guard_says "$SKILL" "$PROPOSAL" 'repair first' \
  "0180 AC2 — repair first is offered" \
  "0180 AC2 — repair first is not offered"
guard_says "$SKILL" "$PROPOSAL" 'repair first** — recommended' \
  "0180 AC2 — and is the recommended default" \
  "0180 AC2 — repair first is offered but not recommended"
guard_says "$SKILL" "$PROPOSAL" '**waive**' \
  "0180 AC2 — waive is offered" \
  "0180 AC2 — waive is not offered"
guard_says "$SKILL" "$PROPOSAL" '`baseline_red`' \
  "0180 AC2 — a waiver is recorded as baseline_red" \
  "0180 AC2 — a waiver is not recorded as baseline_red; a new red cannot be told from the old"
guard_says "$SKILL" "$PROPOSAL" 'in `scope_confirmed`' \
  "0180 AC2 — in the scope_confirmed event" \
  "0180 AC2 — the waiver is not written into scope_confirmed"
# The whole bullet, not `**decline**`: the three-answer list above already offers decline, so a
# guard on the word alone stays green with the red-baseline list's third bullet deleted (verify, 1b52).
guard_says "$SKILL" "$PROPOSAL" '**amend** or **decline**, as above' \
  "0180 AC2 — the red-baseline list also offers amend and decline" \
  "0180 AC2 — the red-baseline list drops amend and decline; the person is left repair or waive"
guard_says "$SKILL" "$PROPOSAL" 'a red baseline' \
  "0180 AC2 — the rule is scoped to a red baseline" \
  "0180 AC2 — the blocking rule names no condition; nothing says it is the red baseline that blocks"
guard_says "$SKILL" "$PROPOSAL" 'the waiver is recorded' \
  "0180 AC2 — the waiver is recorded" \
  "0180 AC2 — baseline_red is named but nothing says the waiver is written down"
guard_says "$SKILL" "$PROPOSAL" 'git log -1 -- <path>' \
  "0180 FR2 — each red's owner is found with git log" \
  "0180 FR2 — the proposal lists the reds with no owner"

echo "0180 AC3 — every dispatch in a waived run says the baseline red is not the stage's own"
guard_says "$SKILL" "Step 3" 'baseline red at <sha>, not yours' \
  "0180 AC3 — Step 3's dispatch prompt quotes the waived list" \
  "0180 AC3 — Step 3 does not carry the waived list; each stage re-separates the old red from its own"
# The SHA guard above leaves the list itself free to go: deleting it stayed green (verify, eb65).
guard_says "$SKILL" "Step 3" 'with the `baseline_red` case list from `scope_confirmed`' \
  "0180 AC3 — and quotes the baseline_red case list itself" \
  "0180 AC3 — the prompt carries the SHA but not the case list; a stage cannot tell which reds were waived"
guard_says "$SKILL" "Step 3" 'whose baseline red was waived' \
  "0180 AC3 — the quote is scoped to a run whose red was waived" \
  "0180 AC3 — the quote names no condition; every run's prompts could carry a baseline_red line"
guard_says "$SKILL" "Step 3" 'every stage prompt quotes it' \
  "0180 AC3 — every stage prompt carries it" \
  "0180 AC3 — nothing says which prompts carry the waived list"
# Round 6: a Given row is the AC's whole Given clause, verbatim. `whose baseline red was waived`
# restates it; this is the AC's own words.
guard_says "$SKILL" "Step 3" 'a waived red' \
  "0180 AC3 — Step 3 names the AC's Given, a waived red" \
  "0180 AC3 — Step 3 never says a waived red; the AC's Given is only restated"

echo "0180 AC4 — repair first mints a row through queue, runs it alone, and re-checks"
guard_says "$SKILL" "$PROPOSAL" 'one `queue` session' \
  "0180 AC4 — repair first dispatches one queue session" \
  "0180 AC4 — repair first names no queue dispatch; the row has no writer"
guard_says "$SKILL" "$PROPOSAL" 'rank first' \
  "0180 AC4 — and its prompt says rank first" \
  "0180 AC4 — the repair row is not ranked first"
# Three clauses verify eb65 found unguarded: each of these stayed green with only its clause deleted.
guard_says "$SKILL" "$PROPOSAL" 'mints a `type: bug` row' \
  "0180 AC4 — the queue session mints a row" \
  "0180 AC4 — the queue session is dispatched but mints nothing; the repair has no row"
guard_says "$SKILL" "$PROPOSAL" 'as its own gate' \
  "0180 AC4 — the repair row runs as its own gate" \
  "0180 AC4 — the repair row can batch with confirmed scope"
guard_says "$SKILL" "$PROPOSAL" 'to `next: done`' \
  "0180 AC4 — and runs to next: done" \
  "0180 AC4 — the repair row's gate has no end; scope can resume with the fix unverified"
guard_says "$SKILL" "$PROPOSAL" 'runs the baseline again' \
  "0180 AC4 — and the baseline is re-run" \
  "0180 AC4 — nothing re-checks the baseline after the repair"
guard_says "$SKILL" "$PROPOSAL" 'nothing else in the confirmed scope is dispatched until it is green' \
  "0180 AC4 — nothing else is dispatched until the re-run is green" \
  "0180 AC4 — the re-run is not a gate; confirmed scope can dispatch over a still-red baseline"
# The Step 8 'one exception' guard was deleted by 0234 (FR9): Step 8 now names two exceptions, the
# rewording that guard reddened on, and a prose guard that reds on a correct rewording is deleted,
# not re-anchored (CLAUDE.md, Tests). repair first's dispatch is still guarded by the proposal rows above.
# Round 5's clause table: the unowned Given (verify 391b), and the Step 8 rule and what its
# exception is, each green with only itself deleted.
guard_says "$SKILL" "$PROPOSAL" 'a red no open ticket owns' \
  "0180 AC4 — the mint is scoped to a red no open ticket owns" \
  "0180 AC4 — the mint names no condition; an owned red could be minted a row"
# Round 6: the Given's second conjunct, verbatim. `On repair first` passed round 5 only because
# `repair first` survives elsewhere in the section.
guard_says "$SKILL" "$PROPOSAL" 'the answer repair first' \
  "0180 AC4 — the mint is scoped to the answer repair first" \
  "0180 AC4 — the mint names no answer; it could follow waive"
# The 'or writes a ticket' guard was deleted by 0265, which reworded that rule as a default
# (dispatch `queue` rather than write a ticket); deleted, not re-anchored (CLAUDE.md, Tests).
guard_says "$SKILL" "Step 8" "the proposal's repair first" \
  "0180 AC4 — and the exception is the proposal's repair first" \
  "0180 AC4 — Step 8's exception does not say it is repair first"

echo "0180 AC5 — a red an open ticket owns names that ticket and mints no row"
guard_says "$SKILL" "$PROPOSAL" 'belongs to an open ticket' \
  "0180 AC5 — the owned case is stated" \
  "0180 AC5 — nothing separates a red an open ticket owns"
# Round 6 (verify 3d48): the whole Given clause. The guard above leaves `introducing commit` free
# to go, and without it the sentence no longer says what makes the red owned.
guard_says "$SKILL" "$PROPOSAL" 'a red whose introducing commit belongs to an open ticket' \
  "0180 AC5 — ownership is decided by the introducing commit" \
  "0180 AC5 — the owned case does not say what makes the red owned"
guard_says "$SKILL" "$PROPOSAL" 'mints no row' \
  "0180 AC5 — and mints no row for it" \
  "0180 AC5 — an owned red can be minted a duplicate row"
guard_says "$SKILL" "$PROPOSAL" 'the proposal names that ticket' \
  "0180 AC5 — and the proposal names the owning ticket" \
  "0180 AC5 — an owned red is not attributed; the person cannot tell whose red they would waive"

echo "0180 AC6 — develop never fixes a red no ticket owns under the claim it holds"
guard_says "$DEVELOP_SKILL" "Step 5" 'never fixed under the claim you hold' \
  "0180 AC6 — develop Step 5 forbids fixing an unowned red under the held claim" \
  "0180 AC6 — develop Step 5 lets an unowned red be fixed under the held claim"
guard_says "$DEVELOP_SKILL" "Step 5" 'da524ce' \
  "0180 AC6 — and cites da524ce" \
  "0180 AC6 — the rule names no failure"
guard_says "$DEVELOP_SKILL" "Step 5" 'still needs a row' \
  "0180 AC6 — the red goes to a FINDINGS.md 'still needs a row' entry" \
  "0180 AC6 — the red has no durable record"
# The phrase above guards the entry's wording, not where it goes (verify, eb65).
guard_says "$DEVELOP_SKILL" "Step 5" 'Park a `FINDINGS.md` entry' \
  "0180 AC6 — and that entry is parked in FINDINGS.md" \
  "0180 AC6 — the 'still needs a row' entry names no destination"
guard_says "$DEVELOP_SKILL" "Step 5" '`escalation`' \
  "0180 AC6 — and to the outcome's escalation" \
  "0180 AC6 — the supervisor is never told"
# Round 5's clause table: the rule's subject (verify 391b) and whose escalation it is.
guard_says "$DEVELOP_SKILL" "Step 5" 'a red no ticket owns is never fixed' \
  "0180 AC6 — the rule is scoped to a red no ticket owns" \
  "0180 AC6 — the rule names no subject; it no longer says which red may not be fixed"
guard_says "$DEVELOP_SKILL" "Step 5" "the outcome's \`escalation\`" \
  "0180 AC6 — the escalation is the outcome's field" \
  "0180 AC6 — escalation is named but not as the outcome's field"

echo "0180 AC7 — config.yml carries the per-file form beside the unchanged fail-fast one"
if grep -qxF '  unit_by_file: tools/run-suite' "$CONFIG" && [ -x "$ROOT/tools/run-suite" ]; then
  ok "0180 AC7 — commands.unit_by_file holds the per-file form"
else
  bad "0180 AC7 — commands.unit_by_file is missing or not the per-file form"
fi
if grep -qF 'unit: for t in tests/*.test.sh; do "$t" || exit 1; done' "$CONFIG"; then
  ok "0180 AC7 — commands.unit keeps its fail-fast form for the release gate"
else
  bad "0180 AC7 — commands.unit changed; tools/release's gate reads it"
fi
if grep -qF 'commands.unit_by_file' "$VERIFY_SKILL"; then
  ok "0180 AC7 — verify names the key where it spoke of 'the reporting form'"
else
  bad "0180 AC7 — verify still describes the reporting form without naming its key"
fi
# The key alone can move out of the reporting-form sentence and stay green (round 5's clause table).
if grep -qF 'the reporting form as `commands.unit_by_file`' "$VERIFY_SKILL"; then
  ok "0180 AC7 — and names it where it speaks of the reporting form"
else
  bad "0180 AC7 — verify names the key but not where it says 'the reporting form'"
fi

# --- 0165 AC1/AC2 — a failing case is attributable from the last lines of a filtered read --------
#
# The property under test is THIS FILE'S OWN OUTPUT, so these two cases run a copy of it. Two
# things the copy needs, and both are load-bearing:
#
#   A ROOT that resolves to the real repo.  ROOT is "$0's parent's parent", so a copy dropped in a
#   bare temp directory resolves ROOT to the temp directory and every case fails for the wrong
#   reason. The copy therefore goes in <fixture>/tests/ beside symlinks to every top-level entry of
#   the real repo -- read-only, and nothing here writes through them.
#
#   SPRINT_TEST_CHILD, which stops the copy reaching this block.  Without it each generation spawns
#   another and the file does not terminate.
#
# The copy is NOT placed in the real tests/ directory: the project's suite is the glob
# `for t in tests/*.test.sh`, so a second .test.sh file there would be picked up by every later run.
#
# WHY THE CLEAN COPY WENT RED WHEN THE PARENT DID NOT (0247). Not the fixture: the copy's failing case
# was `0234 AC25` (seen: 1, alive: <pid>), a timing race that either generation can lose and the copy
# simply lost more often, running last and under the load of whatever else was running. The heartbeat
# stop kills the loop's `sleep` and then the loop before it reaps it, so the sleep is a ZOMBIE until
# PID 1 reaps it, and the check asked `kill -0`, which answers yes for a zombie. Reproduced 1 run in 12
# with three copies at once, in a container whose PID 1 reaps late; `ps` showed every "survivor" as
# `Z`. The fix is at that case (heartbeat_survivors: running means present and not a zombie, after a
# short settle) and 0247 AC3 forces a zombie to hold it. The copy's own FAIL line is now carried into
# this file's FAIL, so the next such red names its case instead of reading as "the flake".
if [ -n "${SPRINT_TEST_CHILD:-}" ]; then
  : # a child copy asserts nothing about its own children
else
  echo "0165 AC1/AC2 — a FAIL line survives a read that keeps only the tally"

  CHILDROOT="$FIX/childrepo"
  mkdir -p "$CHILDROOT/tests"
  # COPIED, not symlinked, and `.git` aside that is the whole repo (~5 MB, well under a second).
  # Two fixture-shaped failures came out of the symlinked version, both of which said nothing about
  # the property under test: dotted entries are easy to miss from a glob, so `.claude-plugin/` was
  # absent and took four cases with it; and FR13's `grep -rl "$ROOT/skills"` finds nothing when that
  # argument is a symlink, because BSD grep does not descend into one. A real tree has neither
  # problem, and no guard here behaves differently because of how the fixture was built.
  #
  # `.tickets/runs/` IS PRUNED, and that is 0165 FR3 rather than tidiness. Any live sprint
  # writes there continuously, and `cp -R` exits non-zero when a file it has already enumerated is
  # deleted before it is read -- which under `set -eu` kills this whole file, printing no tally and
  # no FAIL line at all. Measured, with a loop writing there: 6 aborts in 32 runs. Nothing in this
  # file reads runs/, so the directory is skipped rather than raced. Anything else added under
  # .tickets/ that a sprint writes belongs in the same prune list.
  copy_into() { # <destination-dir> <source-entry>... — copy each entry, keeping its basename.
    dest="$1"; shift
    mkdir -p "$dest"
    for src in "$@"; do
      [ -e "$src" ] || continue
      cp -R "$src" "$dest/$(basename "$src")"
    done
  }
  for entry in "$ROOT"/* "$ROOT"/.[!.]*; do
    [ -e "$entry" ] || continue
    case "$(basename "$entry")" in
      tests|.git) continue ;;
      .claude)
        copy_into "$CHILDROOT/.claude" "$ROOT"/.claude/settings*.json
        continue ;;
      .tickets)
        for sub in "$ROOT"/.tickets/*; do
          case "$(basename "$sub")" in runs) continue ;; esac
          copy_into "$CHILDROOT/.tickets" "$sub"
        done
        continue ;;
    esac
    cp -R "$entry" "$CHILDROOT/$(basename "$entry")"
  done
  CHILD="$CHILDROOT/tests/child.test.sh"

  # AC1 — one case forced to fail, read through `tail -5` the way a filtering pass reads it.
  # The `bad` call is injected immediately after the helper definitions, so it runs as an ordinary
  # case rather than as anything this block special-cases.
  awk '{ print } /^skip\(\) \{/ { print "bad \"INJECTED-0165 forced failure fixture\"" }' \
    "$0" > "$CHILD"
  chmod +x "$CHILD"
  if ! grep -qF 'INJECTED-0165' "$CHILD"; then
    bad "0165 AC1 — the injection did not apply; the case below would pass against an unmodified copy"
  else
    # SPRINT_SKIP_PROBE, because AC22's nested `claude -p` dispatch is the parent's job: the child
    # exists to produce OUTPUT SHAPE, and running the probe in it would triple a paid CLI call (~9 s
    # each) for no added signal. It skips loudly, as AC22's own design requires.
    SPRINT_TEST_CHILD=1 SPRINT_SKIP_PROBE=1 "$CHILD" > "$FIX/injected.out" 2>&1 || true
    if tail -5 "$FIX/injected.out" | grep -qF 'INJECTED-0165'; then
      ok "a forced failure names its case within the last 5 lines of the run"
    else
      bad "0165 AC1 — the forced FAIL line is not in the last 5 lines; a pass filtering to the tally cannot attribute the failure, which is how a real red gets waved off as the flake"
    fi
  fi

  # AC2 — no forced failure: no re-print block, and the tally's shape is unchanged.
  #
  # The clean copy is only a witness for "green implies no block" WHEN IT IS GREEN, and it is a copy
  # of the working tree -- so any unrelated red anywhere in this file would otherwise surface here as
  # a confusing 0165 failure. Say which of the two happened rather than folding them together.
  # report_clean_copy <child-output> — that verdict, as an ok or a bad in this file's own tally.
  report_clean_copy() {
    rcc_tally="$(tail -1 "$1")"
    case "$rcc_tally" in
      *' 0 failed, '*)
        if grep -qF 'FAIL lines, re-printed' "$1"; then
          bad "0165 AC2 — a green run prints the re-print block anyway; it must appear only when something failed"
        else
          ok "a green run prints no re-print block"
        fi ;;
      *)
        # The copy's FAIL lines exist only in its output, which the fixture cleanup discards, so they
        # are carried into this file's own FAIL (0247 FR1): from the copy's re-print block, or, if it
        # died before printing one, its last lines.
        rcc_named="$(awk '
          reprint && /^  (FAIL|HARNESS) / { sub(/^  /, ""); printf "%s%s", sep, $0; sep = " | " }
          /^--- [0-9]+ FAIL lines, re-printed ---$/ { reprint = 1 }
        ' "$1")"
        [ -n "$rcc_named" ] || rcc_named="no re-print block; its last lines: $(tail -3 "$1" | tr '\n' ' ')"
        bad "0165 AC2 — the clean copy was not green ($rcc_tally), so 'a green run prints no block' went untested; the copy's own failure: $rcc_named" ;;
    esac
  }

  # 0247 AC1 — the not-green branch is run over an authored child output, in a subshell so its `bad`
  # is counted there and read back rather than reddening this file.
  printf '  ok   x\n  FAIL X-0247-authored-case\n\n--- 1 FAIL lines, re-printed ---\n  FAIL X-0247-authored-case\n\n9 passed, 1 failed, 0 skipped\n' \
    > "$FIX/0247-red.out"
  RCC_FAIL="$(FAIL=0; report_clean_copy "$FIX/0247-red.out" >/dev/null; printf '%s' "$FAIL")"
  RCC_LINES="$(FAILED_LINES=""; report_clean_copy "$FIX/0247-red.out" >/dev/null; printf '%s' "$FAILED_LINES")"
  if [ "$RCC_FAIL" = 1 ] && printf '%s' "$RCC_LINES" | grep -qF 'X-0247-authored-case'; then
    ok "a red clean copy is a FAIL here, and that FAIL names the copy's own failing case"
  else
    bad "0247 AC1 — over a red child output naming X-0247-authored-case, the report counted $RCC_FAIL failure(s) and recorded: $(printf '%s' "$RCC_LINES" | tr '\n' ' ')"
  fi

  cp "$0" "$CHILD"
  chmod +x "$CHILD"
  SPRINT_TEST_CHILD=1 SPRINT_SKIP_PROBE=1 "$CHILD" > "$FIX/clean.out" 2>&1 || true
  CLEAN_TALLY="$(tail -1 "$FIX/clean.out")"
  report_clean_copy "$FIX/clean.out"
  if printf '%s\n' "$CLEAN_TALLY" | grep -qE '^[0-9]+ passed, [0-9]+ failed, [0-9]+ skipped$'; then
    ok "and its tally line keeps its shape, which every tally-reading loop depends on"
  else
    bad "0165 AC2 — the tally line changed shape: $CLEAN_TALLY"
  fi
fi

echo "0184 — the supervisor commits its park by pathspec before it releases the lock"
echo "0185 — runs/ is machine-local: never committed, and ignored by the marker block that creates it"
# 0185 (decided 2026-09-24): runs/ is ignored WHOLE. Its captures are unfiltered stage output and
# this repo is public, so the decision is a publication one; the ledger is the committed record.
# AC1 -- stated where the run log is first described, not only in this repo's .gitignore, because
# the plugin drives projects whose .gitignore this repo cannot edit.
if says "$SKILL" "Step 5 — The run log" '`runs/` is machine-local and never committed — logs, captures and hand-written files alike — and `LEDGER.md` is the committed record' && \
   says "$SKILL" "Step 5 — The run log" 'the captures are unfiltered stage output'; then
  ok "Step 5 says runs/ is machine-local and never committed, why the captures are not, and that the ledger is the committed record"
else
  bad "0185 AC1 — Step 5 does not state that runs/ is machine-local and never committed (logs, captures and hand-written files alike), with LEDGER.md the committed record and the captures unfiltered stage output"
fi

# AC2 -- the fenced block Step 1 actually tells the supervisor to run, EXTRACTED and EXECUTED, not
# grepped: an echo that writes the wrong contents or clobbers on a second run reads fine as prose.
marker_block() {
  awk '
    /^```/ { if (infence) { if (body ~ /mkdir \.tickets\/runs\/\.active/) { printf "%s", body; exit }
                            infence = 0; body = "" }
             else { infence = 1 } ; next }
    infence { body = body $0 "\n" }
  ' "$1" 2>/dev/null || true
}
MB="$(marker_block "$SKILL")"
REPO185="$FIX/repo185"
mkdir -p "$REPO185/.tickets"
git -C "$REPO185" init -q -b main
if [ -z "$MB" ]; then
  bad "0185 AC2 — no fenced block in the skill takes the .active marker; nothing to run"
elif [ -e "$REPO185/.tickets/runs" ]; then
  bad "0185 AC2 — the fixture is wrong: runs/ exists before the block runs, so this case proves nothing"
else
  (cd "$REPO185" && printf '%s' "$MB" | sh) >/dev/null 2>&1 || true
  RIGN="$REPO185/.tickets/runs/.gitignore"
  if [ -f "$RIGN" ] && [ "$(cat "$RIGN")" = '*' ]; then
    ok "the marker block writes runs/.gitignore containing *"
  else
    bad "0185 AC2 — after Step 1's marker block, runs/.gitignore is missing or does not contain exactly *"
  fi
  printf '{}\n' > "$REPO185/.tickets/runs/run-X.jsonl"
  if [ -z "$(git -C "$REPO185" status --porcelain)" ]; then
    ok "a run log written into runs/ afterwards is invisible to git status"
  else
    bad "0185 AC2 — git status shows runs/ content after the marker block: $(git -C "$REPO185" status --porcelain | tr '\n' ' ')"
  fi
  printf 'hand-edited\n' > "$RIGN"
  rm -rf "$REPO185/.tickets/runs/.active"
  (cd "$REPO185" && printf '%s' "$MB" | sh) >/dev/null 2>&1 || true
  if [ "$(cat "$RIGN" 2>/dev/null)" = 'hand-edited' ]; then
    ok "running the block a second time leaves an existing runs/.gitignore unchanged"
  else
    bad "0185 AC2 — a second run of the marker block rewrote runs/.gitignore; it is not idempotent"
  fi
fi

# AC3 -- this repo. The root line is asserted as well as check-ignore, because a machine that has
# run a sprint also carries runs/.gitignore, which would keep check-ignore green with the root line gone.
# The two git cases need a work tree, and 0165's child copy (and any tarball install) has none: there
# check-ignore fails on a correct .gitignore and ls-files answers empty for the wrong reason, so they
# SKIP LOUDLY rather than red or pass vacuously.
if [ "$(git -C "$ROOT" rev-parse --is-inside-work-tree 2>/dev/null)" != true ]; then
  skip "0185 AC3 — $ROOT is not a git work tree, so what git ignores and tracks here cannot be asked"
else
  if git -C "$ROOT" check-ignore -q .tickets/runs/run-X.jsonl && \
     grep -qx '\.tickets/runs/' "$ROOT/.gitignore"; then
    ok "this repo ignores .tickets/runs/ whole"
  else
    bad "0185 AC3 — .tickets/runs/ is not ignored whole by this repo's .gitignore"
  fi
  if [ -z "$(git -C "$ROOT" ls-files .tickets/runs)" ]; then
    ok "nothing under runs/ is tracked"
  else
    bad "0185 AC3 — files under .tickets/runs are tracked: $(git -C "$ROOT" ls-files .tickets/runs | tr '\n' ' ')"
  fi
fi
if grep -qx '\.tickets/runs/\.active/' "$ROOT/.gitignore" || grep -qF 'the run logs beside it' "$ROOT/.gitignore"; then
  bad "0185 AC3 — .gitignore still carries the .active/-only line or the comment implying the run logs are for commit"
elif grep -qF 'machine-local' "$ROOT/.gitignore" && grep -qF 'LEDGER.md' "$ROOT/.gitignore"; then
  ok ".gitignore's comment says runs/ is machine-local and the ledger is the committed record"
else
  bad "0185 FR2 — .gitignore's comment on runs/ does not say why: machine-local provenance, LEDGER.md the committed record"
fi

# AC4 -- scoped to the "One fact crosses runs" paragraph, which is where findings_max_sprints is named.
CROSS="$(section "$SKILL" "Step 5 — The run log" | awk '{
  s = index($0, "One fact crosses runs"); if (s == 0) exit
  rest = substr($0, s); e = index(rest, "A supervisor killed mid-cycle")
  print (e ? substr(rest, 1, e - 1) : rest) }')"
if printf '%s' "$CROSS" | grep -qF 'completed sprints on this machine' && \
   printf '%s' "$CROSS" | grep -qF 'a fresh clone starts at zero completed sprints' && \
   printf '%s' "$CROSS" | grep -qF 'fires later, never earlier'; then
  ok "findings_max_sprints is stated per machine, a fresh clone at zero, the age half firing later, never earlier"
else
  bad "0185 AC4 — Step 5's 'One fact crosses runs' paragraph does not say the count is per machine, that a fresh clone starts at zero completed sprints, and that the age half fires later, never earlier"
fi

# A ticket the report names is a link (the user's request, 2026-10-10). A bare id costs the person a
# search for every ticket whose AC the report names; the item's path with the AC's line is what the
# terminal opens on a click. Greps the rule's two load-bearing halves: the path, and the AC line.
echo "Step 9 — every ticket a report names is a clickable path to its item, at the AC's line"
if says "$SKILL" "Step 9" 'Every ticket the report names is a link' && \
   says "$SKILL" "Step 9" 'with `:<line>` of the AC'; then
  ok "Step 9 names tickets as item-file paths, at the AC's line where an AC is named"
else
  bad "Step 9 does not require ticket references to be item-file paths with the AC's line; a bare id sends the person searching for the ticket"
fi

# --- 0175 — one sprint across a suspension: the run id decides, before the marker's age ----------
# run-20260920T222013Z resumed across a date boundary: the heartbeat lives inside one Bash call, so
# an overnight gap aged the supervisor's OWN marker past lock_stale_seconds and it read itself as a
# stale run to take over. The claim is about what the block DOES, so it is run, not read: the
# `# step-1-marker` block is extracted as written and driven against fixture backlogs.
MARKER_BLOCK="$(awk '
  index($0, "## Step 1") == 1 { inside = 1; next }
  /^## / { inside = 0 }
  inside && /^```/ { if (infence && body ~ /# step-1-marker/) printf "%s", body; body = ""; infence = !infence; next }
  inside && infence { body = body $0 "\n" }
' "$SKILL" 2>/dev/null)"
ago_stamp() { date -u -v-"$1"H +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -d "$1 hours ago" +%Y-%m-%dT%H:%M:%SZ; }
marker_fixture() { # <dir> <held run id or empty> <held stamp>
  rm -rf "$1"; mkdir -p "$1/.tickets/runs"
  printf 'project: fixture\nlock_stale_seconds: 900\n' > "$1/.tickets/config.yml"
  printf '{"event":"scope_confirmed","at":"%s","run":"run-fx-0175r"}\n' "$3" > "$1/.tickets/runs/run-fx-0175r.jsonl"
  [ -z "$2" ] && return 0
  mkdir "$1/.tickets/runs/.active"
  printf '%s %s\n' "$2" "$3" > "$1/.tickets/runs/.active/held-by"
}
run_marker() { # <dir> <RUN_ID> — the block's stdout and stderr, then its exit status on the last line
  printf '%s' "$MARKER_BLOCK" > "$1/marker.sh"
  # `&& ... ||` rather than `; echo rc=$?`: under `set -e` a refusing block would end this file.
  (cd "$1" && { RUN_ID="$2" sh marker.sh 2>&1 && echo "rc=0" || echo "rc=$?"; })
}
MK="$FIX/0175-marker"
OLD175="$(ago_stamp 10)"
if [ -z "$MARKER_BLOCK" ]; then
  bad "0175 FR4 — Step 1 carries no '# step-1-marker' block; the busy branch is prose a session re-derives"
fi

echo "0175 AC3 — a marker naming the supervisor's own run id is retaken whatever its age"
marker_fixture "$MK" run-fx-0175r "$OLD175"
OUT175="$(run_marker "$MK" run-fx-0175r)"
HELD175="$(cat "$MK/.tickets/runs/.active/held-by" 2>/dev/null || true)"
case "$OUT175" in
  *"rc=0") ok "the block exits 0 for its own run's 10-hour-old marker" ;;
  *) bad "0175 AC3 — the block refused its own run's marker: $(printf '%s' "$OUT175" | tr '\n' '|')" ;;
esac
case "$HELD175" in
  "run-fx-0175r $OLD175"|"") bad "0175 AC3 — held-by was not rewritten with a fresh stamp: '${HELD175}'" ;;
  "run-fx-0175r "*) ok "held-by still names run-fx-0175r, with a rewritten stamp" ;;
  *) bad "0175 AC3 — held-by names another run after a retake: '$HELD175'" ;;
esac
RES175="$(grep '"supervisor_resumed"' "$MK/.tickets/runs/run-fx-0175r.jsonl" || true)"
if printf '%s' "$RES175" | grep -qF "\"suspended_at\":\"$OLD175\"" && printf '%s' "$RES175" | grep -qF '"resumed_at":"'; then
  ok "the run log gains supervisor_resumed with suspended_at at the old stamp, and resumed_at"
else
  bad "0175 AC3 — no supervisor_resumed event with suspended_at $OLD175 and resumed_at: '${RES175}'"
fi
if grep -qF 'sprint_ended' "$MK/.tickets/runs/run-fx-0175r.jsonl"; then
  bad "0175 AC3 — retaking its own marker ended its own run"
else
  ok "and its own run is not ended"
fi

echo "0175 AC4 — a stale marker naming another run is taken over, ending that run once as superseded"
marker_fixture "$MK" run-fx-0175r "$OLD175"
OUT175="$(run_marker "$MK" run-fx-0175n)"
case "$(cat "$MK/.tickets/runs/.active/held-by" 2>/dev/null || true)" in
  "run-fx-0175n "*) ok "the stale marker is taken: held-by names run-fx-0175n" ;;
  *) bad "0175 AC4 — the stale marker was not taken over: $(printf '%s' "$OUT175" | tr '\n' '|')" ;;
esac
ENDED175="$(grep -c '"sprint_ended"' "$MK/.tickets/runs/run-fx-0175r.jsonl" || true)"
if [ "$ENDED175" = 1 ] && grep '"sprint_ended"' "$MK/.tickets/runs/run-fx-0175r.jsonl" | grep -qF '"reason":"superseded"' && \
   grep '"sprint_ended"' "$MK/.tickets/runs/run-fx-0175r.jsonl" | grep -qF '"by":"run-fx-0175n"'; then
  ok "the superseded run's log gains exactly one sprint_ended, reason superseded, by run-fx-0175n"
else
  bad "0175 AC4 — the superseded log holds $ENDED175 sprint_ended events, or the one it holds names no reason superseded by run-fx-0175n"
fi
printf 'run-fx-0175r %s\n' "$OLD175" > "$MK/.tickets/runs/.active/held-by"
run_marker "$MK" run-fx-0175m >/dev/null
if [ "$(grep -c '"sprint_ended"' "$MK/.tickets/runs/run-fx-0175r.jsonl" || true)" = 1 ]; then
  ok "a second supersession of an already-ended run appends no second sprint_ended"
else
  bad "0175 FR6 — a log already holding sprint_ended gained another"
fi
marker_fixture "$MK" run-fx-0175r "$(ago_stamp 0)"
OUT175="$(run_marker "$MK" run-fx-0175n)"
case "$OUT175" in
  *"rc=0") bad "0175 AC4/0153 — a FRESH marker naming another run was taken over" ;;
  *) if grep -qF 'sprint_ended' "$MK/.tickets/runs/run-fx-0175r.jsonl"; then
       bad "0175 AC4/0153 — refusing a fresh marker still ended the run it names"
     else ok "0153 unchanged: a fresh marker naming another run is refused and ends nothing"; fi ;;
esac

echo "0175 AC5 — a run whose log already carries sprint_ended is refused, and nothing is taken"
marker_fixture "$MK" "" "$OLD175"
printf '{"event":"sprint_ended","at":"%s","run":"run-fx-0175r","reason":"completed"}\n' "$OLD175" \
  >> "$MK/.tickets/runs/run-fx-0175r.jsonl"
OUT175="$(run_marker "$MK" run-fx-0175r)"
case "$OUT175" in
  *"rc=0") bad "0175 AC5 — resuming an ended run was allowed" ;;
  *) if [ -d "$MK/.tickets/runs/.active" ]; then bad "0175 AC5 — refused, but the marker was taken anyway"
     else ok "resuming an ended run is refused before the marker is taken, so nothing is dispatched"; fi ;;
esac
if says "$SKILL" "Step 1" 'refuses a run whose log already carries `sprint_ended`, and dispatches nothing'; then
  ok "Step 1 says the refusal dispatches nothing"
else
  bad "0175 AC5 — Step 1 does not say a refused resume dispatches nothing"
fi

echo "0175 AC8 — Step 1, Step 6 and Step 7 state the run identity, its ending and the resume cap"
if says "$SKILL" "Step 1" 'run-$(date -u +%Y%m%dT%H%M%SZ)'; then
  ok "Step 1 names the run id format"
else
  bad "0175 AC8/FR3 — Step 1 does not name how the run id is minted"
fi
OWN_LINE="$(printf '%s' "$MARKER_BLOCK" | grep -n '"$RUN_ID"' | grep -F 'held_run' | head -1 | cut -d: -f1)"
AGE_LINE="$(printf '%s' "$MARKER_BLOCK" | grep -n 'lock_stale_seconds' | head -1 | cut -d: -f1)"
if [ -n "$OWN_LINE" ] && [ -n "$AGE_LINE" ] && [ "$OWN_LINE" -lt "$AGE_LINE" ]; then
  ok "the marker block checks the own run id (line $OWN_LINE) before the age (line $AGE_LINE)"
else
  bad "0175 AC8/FR4 — the marker block does not check the own run id before the age (own '${OWN_LINE}', age '${AGE_LINE}')"
fi
if says "$SKILL" "Step 1" '/sprint resume <run-id>' && says "$SKILL" "Step 1" 'reuses that id and that run log'; then
  ok "Step 1 says a continuing supervisor reuses the id and log, and /sprint resume <run-id> adopts it"
else
  bad "0175 AC8/FR3 — Step 1 does not say how a run is continued under its own id"
fi
for reason in '`completed`' '`stopped`' '`superseded`'; do
  if says "$SKILL" "Step 6" "$reason"; then ok "Step 6 names sprint_ended reason $reason"
  else bad "0175 AC8/FR5 — Step 6 does not name sprint_ended reason $reason"; fi
done
if says "$SKILL" "Step 6" 'never at a suspension'; then
  ok "Step 6 says sprint_ended is never written at a suspension"
else
  bad "0175 AC8/FR5 — Step 6 does not say sprint_ended is written only at a terminal end"
fi
if says "$SKILL" "Step 6" 'replaces its own block' && says "$SKILL" "Step 6" 'the latest call wins'; then
  ok "Step 6 says record replaces its own block, so it may be called at any foreseen halt"
else
  bad "0175 AC8/FR7-FR8 — Step 6 does not say record replaces its own block and the latest call wins"
fi
for word in '`repaid`' '`repay_next`'; do
  if says "$SKILL" "Step 7" "$word"; then ok "Step 7 names $word"
  else bad "0175 AC8/FR1 — Step 7 does not name $word"; fi
done

# --- 0253 AC5 -- `record`'s invocation names the split time flags ------------------------------
# A flag in a shell invocation the supervisor copies, not prose: `record` refuses an unknown flag,
# so an invocation still passing --estimate-wall would refuse at the end of every sprint.
echo "0253 AC5 — the record invocation passes --estimate-active and no --estimate-wall"
if grep -qF -- '--estimate-active' "$SKILL"; then
  ok "skills/sprint/SKILL.md passes --estimate-active"
else
  bad "0253 AC5 — skills/sprint/SKILL.md does not pass --estimate-active"
fi
if grep -qF -- '--estimate-wall' "$SKILL"; then
  bad "0253 AC5 — skills/sprint/SKILL.md still passes --estimate-wall, which record now refuses"
else
  ok "and no longer passes --estimate-wall"
fi

# 0165 FR1 — every FAIL line again, immediately above the tally.
#
# A pass that filters this file to its tally sees "1 failed" with the FAIL line hundreds of lines
# above it, and the failure is unattributable -- which is how a real red gets waved off as "the
# flake" (0165's Problem: a control run printed `231 passed, 1 failed` and nothing recorded which
# case it was). Accumulated in a SHELL VARIABLE rather than a temp file deliberately: it shares
# scope with PASS/FAIL/SKIP, so the re-print and the tally can never disagree about what failed.
# A subshell loses both together, never one of them.
if [ "$FAIL" != 0 ]; then
  printf '\n--- %s FAIL lines, re-printed ---\n' "$FAIL"
  printf '%s' "$FAILED_LINES"
fi
printf '\n%s passed, %s failed, %s skipped\n' "$PASS" "$FAIL" "$SKIP"
TALLIED=1
[ "$FAIL" = 0 ]
