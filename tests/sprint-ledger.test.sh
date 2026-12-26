#!/bin/sh
#
# Guard for the sprint estimate ledger (0135).
#
# WHY THIS EXISTS:
#
# Every cost figure in this repo is an ACTUAL. An estimate that is never scored against an outcome
# cannot improve, so the proposal `0130` introduced would have stayed a guess indefinitely. This
# ticket adds the other half -- an estimate recorded BEFORE the work, paired with the actual, and
# read back to derive the next estimate -- and this guard is what keeps the pairing honest.
#
# WHAT IT CHECKS, AND WHAT EACH CHECK CANNOT SEE:
#
#   arithmetic  tools/sprint-ledger.sh is fed GENERATED fixtures -- a run log with known UTC
#               timestamps and a transcript store with known token counts -- and the derived
#               figures are asserted exactly. Fixtures are authored, never a copy of the live
#               ledger (testing-conventions.md, the fixture rule), so a live run cannot turn an
#               assertion green by accident.
#
#   the pairing  a recorded sprint block must hold an ESTIMATE and an ACTUAL for all four figures.
#               Anchored to the row, not to the document: "tickets" and "usd" both occur in the
#               ledger's own preamble, so a document-wide grep for either is satisfied by prose
#               that survives the block being deleted.
#
#   provenance   every figure carries the source it was read from and the stamp it was true at,
#               and both sides of every ratio carry one. Checked structurally -- a RATIO line must
#               be followed by a numerator and a denominator line, each carrying an `@` stamp --
#               because the failure this repairs is a pinned numerator over a live denominator,
#               which is invisible to any check on the ratio's own line.
#
#   Blind spot: nothing here can tell a CORRECT prior from a plausible one. What is checkable is
#   that a figure with no prior is LABELLED, and that is anchored to the label rather than to the
#   number, so a future prior for wall-clock turns this red rather than silently passing.
#
# Usage:  tests/sprint-ledger.test.sh
#
# Requires: sh, grep, awk, python3. No runner -- this project has none.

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
TOOL="$ROOT/tools/sprint-ledger.sh"
HARVEST="$ROOT/tools/harvest-usage.sh"
LEDGER="$ROOT/.tickets/LEDGER.md"
SKILL="$ROOT/skills/sprint/SKILL.md"
MEAS="$ROOT/MEASUREMENT.md"
CONF="$ROOT/.tickets/config.yml"

PASS=0
FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }

FIX=""
cleanup() { [ -n "$FIX" ] && rm -rf "$FIX"; return 0; }
trap 'announce_abort cleanup' EXIT
trap cleanup INT TERM
FIX="$(mktemp -d)"

# says <file> <section> <fixed-string> -- the section unwrapped to one logical line, so an
# assertion about a CLAIM is not broken by where the prose happens to wrap. `tests/batching.test.sh`
# learned this the hard way: a line-based grep makes every rewrap a breaking change.
says() {
  awk -v s="## $2" '
    index($0, s) == 1 { inw = 1; next }
    inw && /^## / { exit }
    inw { printf "%s ", $0 }
  ' "$1" | grep -qF -- "$3"
}

# ---------------------------------------------------------------------------------------------
echo "the tool is committed and runnable"
if [ -x "$TOOL" ]; then
  ok "tools/sprint-ledger.sh exists and is executable"
else
  bad "no executable script at tools/sprint-ledger.sh"
fi

echo "the ledger file exists and is the one the skill names"
if [ -f "$LEDGER" ]; then
  ok ".tickets/LEDGER.md is committed"
else
  bad "no ledger at .tickets/LEDGER.md"
fi

# --- the fixtures -----------------------------------------------------------------------------
# A run log whose UTC timestamps bracket the run at exactly five hours, carrying two stage
# sessions: a develop gate of three tickets and one batched verify over the same three. The
# timestamps are the ONLY source of wall-clock (FR2, no new instrumentation), so the fixture pins
# a figure nothing else in the repo can produce.
RUNLOG="$FIX/r-fixture.jsonl"
SID_DEV="aaaaaaaa-0000-0000-0000-000000000000"
SID_VER="bbbbbbbb-0000-0000-0000-000000000000"
cat > "$RUNLOG" <<JSON
{"ts":"2026-09-06T09:00:00Z","run":"r-fixture","event":"run_started"}
{"ts":"2026-09-06T09:01:00Z","run":"r-fixture","event":"scope_confirmed","tickets":["0101","0102","0103"]}
{"ts":"2026-09-06T09:02:00Z","run":"r-fixture","event":"dispatch","stage":"develop","session_id":"$SID_DEV","tickets":["0101","0102","0103"]}
{"ts":"2026-09-06T11:00:00Z","run":"r-fixture","event":"outcome","stage":"develop","session_id":"$SID_DEV","findings_parked":3,"tickets":[{"id":"0101"},{"id":"0102"},{"id":"0103"}]}
{"ts":"2026-09-06T11:05:00Z","run":"r-fixture","event":"dispatch","stage":"verify","session_id":"$SID_VER","tickets":["0101","0102","0103"]}
{"ts":"2026-09-06T13:55:00Z","run":"r-fixture","event":"outcome","stage":"verify","session_id":"$SID_VER","findings_parked":2,"tickets":[{"id":"0101"},{"id":"0102"},{"id":"0103"}]}
{"ts":"2026-09-06T14:00:00Z","run":"r-fixture","event":"sprint_ended"}
JSON

# Two transcript sessions with known token counts, priced at the Opus 5 rates harvest-usage.sh
# states. Output-only turns keep the arithmetic readable: 25.00 USD per million output tokens.
#   develop session: 400,000 output tokens -> USD 10.00, context 0
#   verify  session: 240,000 output tokens -> USD  6.00, context 0
# A THIRD session sits in the same store and belongs to NO run. It is what makes FR3's claim
# falsifiable: a date window would sweep it in, an id set does not.
mkdir -p "$FIX/store"
u() { printf '{"input_tokens":0,"cache_read_input_tokens":0,"cache_creation_input_tokens":0,"output_tokens":%s}' "$1"; }
mk_session() {
  printf '{"type":"user","timestamp":"2026-09-06T09:02:00.000Z","message":{"role":"user","content":"<command-name>/ai-building-tools:%s</command-name>"}}\n' "$2"
  printf '{"type":"assistant","timestamp":"2026-09-06T09:03:00.000Z","message":{"id":"msg_%s","model":"claude-opus-5","content":[{"type":"text","text":"SENTINELPROSE the quick brown fox"}],"usage":%s}}\n' "$2" "$(u "$3")"
}
mk_session "$SID_DEV" develop 400000 > "$FIX/store/$SID_DEV.jsonl"
mk_session "$SID_VER" verify  240000 > "$FIX/store/$SID_VER.jsonl"
mk_session "cccccccc-0000-0000-0000-000000000000" queue 800000 > "$FIX/store/cccccccc-0000-0000-0000-000000000000.jsonl"

# --- FR3 -- the harvest selects by session id, never by a date window --------------------------
echo "FR3 -- token and dollar actuals are read over a session-id set, not a date window"
if [ -x "$HARVEST" ]; then
  H_ALL="$("$HARVEST" "$FIX/store" 2>&1 || true)"
  H_SEL="$("$HARVEST" "$FIX/store" --session "$SID_DEV" --session "$SID_VER" 2>&1 || true)"
else
  H_ALL=""; H_SEL=""
fi
case "$H_ALL" in
  *"36.00"*) ok "the whole store totals USD 36.00, so the unrelated session is really in it" ;;
  *) bad "FR3 -- fixture store did not total 36.00; got: $(printf '%s' "$H_ALL" | tr '\n' ' ' | cut -c1-200)" ;;
esac
case "$H_SEL" in
  *"16.00"*) ok "--session over the run's two ids totals USD 16.00, excluding the third session" ;;
  *) bad "FR3 -- --session did not select the id set; expected 16.00, got: $(printf '%s' "$H_SEL" | tr '\n' ' ' | cut -c1-200)" ;;
esac
case "$H_SEL" in
  *"36.00"*) bad "FR3 -- --session was accepted and ignored: the unrelated session is still counted" ;;
  *) ok "the unrelated session does not reach the selected total" ;;
esac

# --- AC2 -- the first sprint's wall-clock figure is labelled as having no prior ----------------
echo "AC2 -- a figure with no prior is labelled rather than presented as derived"
EMPTY="$FIX/empty-ledger.md"
printf '# Sprint ledger\n\nNo sprint has been recorded yet.\n' > "$EMPTY"
if [ -x "$TOOL" ]; then
  EST1="$("$TOOL" estimate --ledger "$EMPTY" --measurement "$MEAS" --config "$CONF" --tickets 3 --develop-gates 1 --verify-sessions 1 2>&1 || true)"
else
  EST1=""
fi
WALLLINE="$(printf '%s\n' "$EST1" | grep '^ESTIMATE  *active_min' || true)"
if [ -n "$WALLLINE" ]; then
  ok "the estimate names an active_min figure"
else
  bad "AC2 -- no active_min line in the estimate; got: $(printf '%s' "$EST1" | tr '\n' ' ' | cut -c1-200)"
fi
case "$WALLLINE" in
  *"no prior"*) ok "and marks it as having no prior when no sprint has been recorded" ;;
  *) bad "AC2 -- the wall-clock figure is not marked as having no prior: $WALLLINE" ;;
esac
# The dollar figure DOES have a prior, and the criterion is that the two are distinguishable.
USDLINE="$(printf '%s\n' "$EST1" | grep '^ESTIMATE  *usd' || true)"
case "$USDLINE" in
  *"no prior"*) bad "AC2 -- the dollar figure is marked as having no prior; MEASUREMENT.md is its prior" ;;
  *MEASUREMENT.md*) ok "while the dollar figure cites MEASUREMENT.md, so the two are distinguishable" ;;
  *) bad "AC2 -- the dollar figure names no source: $USDLINE" ;;
esac

# --- AC3 -- with a history, the estimate comes from the ledger and not from the priors ---------
echo "AC3 -- the third sprint's estimate is derived from two recorded actuals"
HIST="$FIX/two-sprints.md"
cat > "$HIST" <<'MD'
# Sprint ledger

## sprint r-one -- ended 2026-09-01T14:00:00Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 2 | 2 | confirmed scope @ 2026-09-01T09:00:00Z |
| wall_clock_min | no prior | 200 | none @ 2026-09-01T09:00:00Z |
| tokens | 1000000 | 1200000 | MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-09-01T09:00:00Z |
| usd | 10.00 | 12.00 | MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-09-01T09:00:00Z |

## sprint r-two -- ended 2026-09-03T14:00:00Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 2 | 2 | confirmed scope @ 2026-09-03T09:00:00Z |
| wall_clock_min | no prior | 400 | none @ 2026-09-03T09:00:00Z |
| tokens | 1000000 | 800000 | MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-09-03T09:00:00Z |
| usd | 10.00 | 8.00 | MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-09-03T09:00:00Z |
MD
if [ -x "$TOOL" ]; then
  EST3="$("$TOOL" estimate --ledger "$HIST" --measurement "$MEAS" --config "$CONF" --tickets 2 --develop-gates 1 --verify-sessions 1 2>&1 || true)"
else
  EST3=""
fi
# 0253 FR3: these legacy blocks' wall_clock_min reads back as elapsed_min.
W3="$(printf '%s\n' "$EST3" | grep '^ESTIMATE  *elapsed_min' || true)"
case "$W3" in
  *"no prior"*) bad "AC3 -- wall-clock still has no prior after two recorded sprints: $W3" ;;
  *LEDGER*|*ledger*) ok "elapsed_min is now derived from the ledger rather than labelled unsourced" ;;
  *) bad "AC3 -- elapsed_min names no ledger source after two sprints: $W3" ;;
esac
# 200 and 400 minutes over two ticket-pairs is 150 minutes per ticket; two tickets is 300.
case "$W3" in
  *" 300 "*|*" 300"*) ok "and its value is the recorded mean per ticket, 300 minutes for two" ;;
  *) bad "AC3 -- wall-clock was not derived from the recorded actuals (expected 300): $W3" ;;
esac
U3="$(printf '%s\n' "$EST3" | grep '^ESTIMATE  *usd' || true)"
case "$U3" in
  *LEDGER*|*ledger*) ok "and the dollar estimate is taken from the ledger, not from MEASUREMENT.md" ;;
  *) bad "AC3 -- the ledger is written but never read; the dollar estimate still cites the priors: $U3" ;;
esac

# --- record ------------------------------------------------------------------------------------
OUTLEDGER="$FIX/out-ledger.md"
cp "$EMPTY" "$OUTLEDGER"
# One string, so the refusal cases below feed `record` exactly what the happy path feeds it and a
# difference between the two cannot be what makes a case pass. It carries an `@` stamp because FR8
# requires one and `paired()` now asserts it.
EST_SOURCE="MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-09-06T09:01:00Z"
if [ -x "$TOOL" ]; then
  REC="$("$TOOL" record --ledger "$OUTLEDGER" --run "$RUNLOG" --transcripts "$FIX/store" \
         --measurement "$MEAS" --config "$CONF" --estimate-tickets 3 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
         --estimate-tokens 1200000 --estimate-usd 20.00 \
         --estimate-source "$EST_SOURCE" 2>&1 || true)"
else
  REC=""
fi
BLOCK="$FIX/block"
awk '/^## sprint /{s=1} s' "$OUTLEDGER" > "$BLOCK" 2>/dev/null || : > "$BLOCK"

echo "AC1 -- the recorded sprint holds an estimate AND an actual for all four figures"
if [ -s "$BLOCK" ]; then
  ok "record appended a sprint block to the ledger"
else
  bad "AC1 -- no '## sprint ' block in the ledger after record; got: $(printf '%s' "$REC" | tr '\n' ' ' | cut -c1-200)"
fi
# Anchored to the ROW and to both cells being populated: a document-wide grep for "tickets" is
# satisfied by the ledger's own preamble and survives the whole block being deleted.
#
# AND ANCHORED TO THE SOURCE COLUMN, which is the half a default cannot forge. "The cell is
# populated" is not "a figure was estimated": defaulting --estimate-usd to 0.0 leaves every
# populated-cell assertion green while the estimate column holds a figure nobody supplied. FR8's
# actual claim is that every figure carries the source it was read from AND the stamp it was true
# at, so the fourth cell must carry an `@` stamp -- which `unsourced`, the string that default
# once wrote, does not and cannot.
paired() {
  if grep -qE "^\|[[:space:]]*$1[[:space:]]*\|[^|]*[^|[:space:]][^|]*\|[^|]*[0-9][^|]*\|[^|]*@[^|]*\|" "$BLOCK"; then
    ok "$1 carries an estimate, an actual, and a stamped estimate source"
  else
    bad "AC1/FR8 -- $1 has no row carrying an estimate, a numeric actual and an @-stamped source: $(grep -E "^\|[[:space:]]*$1[[:space:]]*\|" "$BLOCK" || echo 'no such row')"
  fi
}
paired tickets
paired active_min
paired elapsed_min
paired interruptions
paired tokens
paired usd

# --- AC1/FR8 -- `record` REFUSES a missing estimate rather than defaulting one -------------------
# The red AC1 names and `paired()` above cannot see: `parse()` once defaulted --estimate-usd to
# 0.0 and --estimate-source to the literal `unsourced`, so an omitted flag appended a committed
# block reading `| usd | 0.00 | 16.00 | unsourced |` -- a figure nobody estimated, a source that is
# an admission of having none, and no stamp -- and exited 0. `paired()` is green on that, because
# a populated cell is not an estimated figure.
#
# THE SUBJECT LIST IS DERIVED FROM THE TOOL, never enumerated here: a fifth estimate figure added
# to `parse()`'s defaults joins this list the day it is added, which is the moment the rule most
# needs a guard (`testing-conventions.md`, a guard that enumerates its own subjects cannot notice
# a new one). The three time flags (0253) are subtracted deliberately and that exception is pinned
# by its own case below: their default `no prior` is the explicit declaration AC2 asks for.
REQUIRED_EST="$(sed -n '/^def parse(/,/^    i = 0$/p' "$TOOL" \
  | grep -o '"estimate_[a-z_]*"' | tr -d '"' | sort -u \
  | grep -vE '^estimate_(active|elapsed|interruptions)$' | sed 's/^estimate_/--estimate-/')"

echo "AC1/FR8 -- record refuses an omitted estimate flag instead of defaulting it"
if [ -n "$REQUIRED_EST" ]; then
  ok "the required-estimate list was derived from the tool ($(printf '%s' "$REQUIRED_EST" | tr '\n' ' '))"
else
  bad "AC1/FR8 -- the derivation over parse()'s defaults matched nothing, so every case below would loop zero times and pass"
fi

# A value per flag. An unrecognised one is a LOUD failure rather than a skip: a new estimate figure
# whose fixture value nobody supplied is exactly the case the derivation exists to surface.
est_value() {
  case "$1" in
    --estimate-tickets) printf '3' ;;
    --estimate-active|--estimate-elapsed|--estimate-interruptions) printf 'no-prior' ;;
    --estimate-tokens)  printf '1200000' ;;
    --estimate-usd)     printf '20.00' ;;
    --estimate-source)  printf '%s' "$EST_SOURCE" ;;
    *) return 1 ;;
  esac
}

# `record` over the standard fixtures with $1 and its value left out. Every other flag is passed,
# so a refusal naming a flag other than $1 is a failure of this case and not a pass by luck.
record_without() {
  rw_drop="$1"
  rw_out="$FIX/refuse-ledger.md"
  cp "$EMPTY" "$rw_out"
  set -- record --ledger "$rw_out" --run "$RUNLOG" --transcripts "$FIX/store" \
      --measurement "$MEAS" --config "$CONF"
  for rw_f in $REQUIRED_EST --estimate-active --estimate-elapsed --estimate-interruptions; do
    [ "$rw_f" = "$rw_drop" ] && continue
    set -- "$@" "$rw_f" "$(est_value "$rw_f")"
  done
  "$TOOL" "$@" 2>&1
}

for f in $REQUIRED_EST; do
  if ! est_value "$f" >/dev/null; then
    bad "AC1/FR8 -- no fixture value for the derived flag $f; this guard cannot exercise it"
    continue
  fi
  OUT="$(record_without "$f" || true)"
  RC=0; record_without "$f" >/dev/null 2>&1 || RC=$?
  # The message, not the status: `exits non-zero` is satisfied by a silent refusal, which is the
  # half of this rule a reader cannot act on (`testing-conventions.md`).
  if [ "$RC" -ne 0 ]; then
    ok "record without $f exits non-zero"
  else
    bad "AC1/FR8 -- record without $f exited 0; a figure nobody estimated was appended to the ledger"
  fi
  case "$OUT" in
    *"$f"*) ok "and the refusal names $f" ;;
    *)      bad "AC1/FR8 -- record without $f refused without naming it; got: $(printf '%s' "$OUT" | tr '\n' ' ' | cut -c1-160)" ;;
  esac
  # And nothing was appended. A tool that dies AFTER writing has already committed the fabrication.
  if grep -q '^## sprint ' "$FIX/refuse-ledger.md"; then
    bad "AC1/FR8 -- record without $f appended a sprint block before refusing"
  else
    ok "and appended no sprint block"
  fi
done

# THE EXCEPTION, pinned so it cannot be widened by drift. A time flag omitted is accepted, and the
# figure is LABELLED `no prior` rather than given a number: there is no prior to read, which is a
# different fact from an estimate the caller failed to supply.
echo "AC2/FR8 -- the time estimates are the flags whose omission is a declaration"
for tf in active_min:--estimate-active elapsed_min:--estimate-elapsed interruptions:--estimate-interruptions; do
  tfig="${tf%%:*}"; tflag="${tf#*:}"
  OUT="$(record_without "$tflag" 2>&1 || true)"
  RC=0; record_without "$tflag" >/dev/null 2>&1 || RC=$?
  if [ "$RC" -eq 0 ]; then
    ok "record without $tflag is accepted"
  else
    bad "AC2/FR8 -- record refused an omitted $tflag; its default is an explicit declaration, not a forged figure. Got: $(printf '%s' "$OUT" | tr '\n' ' ' | cut -c1-160)"
  fi
  if grep -qE "^\|[[:space:]]*$tfig[[:space:]]*\|[[:space:]]*no prior[[:space:]]*\|" "$FIX/refuse-ledger.md"; then
    ok "and the $tfig estimate reads 'no prior'"
  else
    bad "AC2/FR8 -- an omitted $tflag did not record 'no prior'; got: $(grep -E "^\|[[:space:]]*$tfig" "$FIX/refuse-ledger.md" || echo "no $tfig row")"
  fi
done

# --- 0260 -- `--no-estimate '<reason>'` records the actuals of a run that logged no estimate -----
# A sprint that skipped the estimate at scope confirmation once ended with no ledger entry at all,
# and its measured actuals were lost to every later estimate. The declaration keeps them, and it is
# a DECLARATION: the omitted-flag refusal above still stands for a record that makes none (AC2,
# pinned by the AC1/FR8 loop above, which passes no --no-estimate), and nothing here defaults a
# figure -- an absent estimate reads `absent`, never a number, `0`, or `no prior` (0135, 0253).
echo "0260 AC1 -- record --no-estimate writes six 'absent' estimates beside the same actuals"
NE_REASON="resumed without the proposal"
NE_LEDGER="$FIX/noest-ledger.md"
cp "$EMPTY" "$NE_LEDGER"
NE_RC=0
NE_OUT="$("$TOOL" record --ledger "$NE_LEDGER" --run "$RUNLOG" --transcripts "$FIX/store" \
  --measurement "$MEAS" --config "$CONF" --no-estimate "$NE_REASON" 2>&1)" || NE_RC=$?
if [ "$NE_RC" -eq 0 ]; then
  ok "record --no-estimate with no --estimate-* flag exits 0"
else
  bad "0260 AC1 -- record --no-estimate exited $NE_RC: $(printf '%s' "$NE_OUT" | tr '\n' ' ' | cut -c1-200)"
fi
NE_BLOCK="$FIX/noest-block"
awk '/^## sprint /{s=1} s' "$NE_LEDGER" > "$NE_BLOCK" 2>/dev/null || : > "$NE_BLOCK"
# cells <block file> <figure> -> "estimate|actual|source", each trimmed
cells() {
  awk -F'|' -v f="$2" '{ g = $2; gsub(/^ +| +$/, "", g) }
    g == f { e = $3; a = $4; s = $5; gsub(/^ +| +$/, "", e); gsub(/^ +| +$/, "", a)
             gsub(/^ +| +$/, "", s); print e "|" a "|" s; exit }' "$1"
}
for fig in tickets active_min elapsed_min interruptions tokens usd; do
  ne_row="$(cells "$NE_BLOCK" "$fig")"
  if [ -z "$ne_row" ]; then
    bad "0260 AC1 -- the --no-estimate block has no $fig row"
    continue
  fi
  ne_est="${ne_row%%|*}"; ne_rest="${ne_row#*|}"; ne_act="${ne_rest%%|*}"; ne_src="${ne_rest#*|}"
  # Red if the Estimate cell holds a number, `0`, or `no prior`: only the exact word passes.
  if [ "$ne_est" = "absent" ]; then
    ok "$fig estimate reads 'absent'"
  else
    bad "0260 AC1 -- the $fig estimate reads '$ne_est', not 'absent'"
  fi
  case "$ne_src" in
    *"absent — $NE_REASON"*) ok "$fig source carries 'absent — $NE_REASON'" ;;
    *) bad "0260 AC1 -- the $fig source does not carry the declared reason: $ne_src" ;;
  esac
  # The same Actual cell a with-estimate record of the same log wrote ($BLOCK, above).
  we_row="$(cells "$BLOCK" "$fig")"; we_rest="${we_row#*|}"; we_act="${we_rest%%|*}"
  if [ -n "$we_act" ] && [ "$ne_act" = "$we_act" ]; then
    ok "$fig actual matches the with-estimate record ($ne_act)"
  else
    bad "0260 AC1 -- the $fig actual is '$ne_act' where the with-estimate record wrote '$we_act'"
  fi
done

echo "0260 AC3 -- --no-estimate refuses an --estimate-* flag beside it, and an empty reason"
# Every estimate flag, the three time ones included: each is a figure the declaration denies.
for nf in --estimate-tickets --estimate-active --estimate-elapsed --estimate-interruptions \
          --estimate-tokens --estimate-usd --estimate-source ''; do
  nr_ledger="$FIX/noest-refuse.md"
  cp "$EMPTY" "$nr_ledger"
  if [ -n "$nf" ]; then
    nr_label="--no-estimate with $nf"
    set -- --no-estimate "$NE_REASON" "$nf" "$(est_value "$nf")"
  else
    nr_label="--no-estimate ''"
    set -- --no-estimate ''
  fi
  NR_RC=0
  NR_OUT="$("$TOOL" record --ledger "$nr_ledger" --run "$RUNLOG" --transcripts "$FIX/store" \
    --measurement "$MEAS" --config "$CONF" "$@" 2>&1)" || NR_RC=$?
  if [ "$NR_RC" -ne 0 ]; then
    ok "$nr_label exits non-zero"
  else
    bad "0260 AC3 -- $nr_label exited 0"
  fi
  case "$NR_OUT" in
    *"--no-estimate"*) ok "and its message names --no-estimate" ;;
    *) bad "0260 AC3 -- $nr_label refused without naming --no-estimate: $(printf '%s' "$NR_OUT" | tr '\n' ' ' | cut -c1-160)" ;;
  esac
  if grep -q '^## sprint ' "$nr_ledger"; then
    bad "0260 AC3 -- $nr_label appended a sprint block"
  else
    ok "and appended no sprint block"
  fi
done

# A reason is written into a table cell, so a `|` in it would end the row early and drop the figures
# after it from every later read: refused like an empty reason, before anything is appended.
cp "$EMPTY" "$FIX/noest-pipe.md"
NP_RC=0
NP_OUT="$("$TOOL" record --ledger "$FIX/noest-pipe.md" --run "$RUNLOG" --transcripts "$FIX/store" \
  --measurement "$MEAS" --config "$CONF" --no-estimate 'a | b' 2>&1)" || NP_RC=$?
if [ "$NP_RC" -ne 0 ] && ! grep -q '^## sprint ' "$FIX/noest-pipe.md"; then
  case "$NP_OUT" in
    *"--no-estimate"*) ok "a reason holding '|' is refused, naming --no-estimate, and nothing appended" ;;
    *) bad "0260 -- the '|' refusal does not name --no-estimate: $NP_OUT" ;;
  esac
else
  bad "0260 -- a reason holding '|' was accepted (exit $NP_RC) or appended a block"
fi

echo "0260 AC4 -- estimate reads a --no-estimate block's actuals like any other"
# Two blocks with DIFFERENT actuals, so a mean that skipped either one differs from the mean over
# both: the --no-estimate run stops after its develop gate (USD 10.00, not 16.00).
MIX_LEDGER="$FIX/mixed-ledger.md"
{ printf '# Sprint ledger\n\n'; cat "$BLOCK"; } > "$MIX_LEDGER"
NE_RUN2="$FIX/r-noest.jsonl"
sed -n '1,4p' "$RUNLOG" | sed 's/"r-fixture"/"r-noest"/' > "$NE_RUN2"
printf '{"ts":"2026-09-06T11:10:00Z","run":"r-noest","event":"sprint_ended"}\n' >> "$NE_RUN2"
"$TOOL" record --ledger "$MIX_LEDGER" --run "$NE_RUN2" --transcripts "$FIX/store" \
  --measurement "$MEAS" --config "$CONF" --no-estimate "$NE_REASON" >/dev/null 2>&1 || true
MIX_BLOCKS="$(grep -c '^## sprint ' "$MIX_LEDGER" || true)"
if [ "$MIX_BLOCKS" = "2" ]; then
  ok "the mixed ledger holds two blocks, one of them --no-estimate"
else
  bad "0260 AC4 -- the mixed ledger holds $MIX_BLOCKS blocks, not 2"
fi
MIX_EST="$("$TOOL" estimate --ledger "$MIX_LEDGER" --measurement "$MEAS" --config "$CONF" \
  --tickets 3 --develop-gates 1 --verify-sessions 1 2>&1 || true)"
# The expected means are computed here from both blocks' own Actual cells, never written as literals.
for fig in usd tokens elapsed_min active_min; do
  want="$(awk -F'|' -v f="$fig" '{ g = $2; gsub(/ /, "", g); a = $4; gsub(/ /, "", a) }
    g == "tickets" { t += a } g == f && a ~ /^[0-9.]+$/ { v += a; n++ }
    END { if (n == 2 && t > 0) printf "%.4f", v / t * 3 }' "$MIX_LEDGER")"
  got="$(printf '%s\n' "$MIX_EST" | awk -v f="$fig" '$1=="ESTIMATE" && $2==f {print $3; exit}')"
  if [ -n "$want" ] && [ -n "$got" ] \
     && python3 -c "import sys; sys.exit(0 if abs(float('$got') - float('$want')) <= 0.51 else 1)" 2>/dev/null; then
    ok "$fig estimate $got is the mean over both blocks ($want)"
  else
    bad "0260 AC4 -- the $fig estimate is '$got' where both blocks' actuals give '$want'"
  fi
done
case "$(printf '%s\n' "$MIX_EST" | grep '^ESTIMATE  *usd' || true)" in
  *"LEDGER.md 2 recorded sprint(s)"*) ok "and the label counts two blocks" ;;
  *) bad "0260 AC4 -- the label does not count two blocks: $(printf '%s\n' "$MIX_EST" | grep '^ESTIMATE  *usd')" ;;
esac

# --- AC1/FR8 -- `record` REFUSES a failed harvest rather than recording its silence as zero ------
# harvest() once ran harvest-usage.sh with `check=False`, read only stdout, and returned (0.0, 0)
# when no TOTAL line matched. So `record` against a transcripts directory that does not exist
# exited 0 and appended `| usd | 20.00 | 0.00 | MEASUREMENT.md ... @ <stamp> |` -- a FALSE CITATION,
# a source named for a number that source never produced. That is worse than the `unsourced`
# default the block above guards: `unsourced` was at least an admission of having none.
#
# THE FAILURE IS NOT WIDENED TO THE EMPTY STORE, and the second case below is what pins that. A
# real directory holding none of the run's sessions makes harvest-usage.sh exit 0 with a TOTAL line
# reading 0.00 -- a MEASURED zero, which must keep recording as one. Without that case a later
# session reading "validate inputs at the top" would widen the refusal and turn a real measurement
# into an error.
echo "AC1/FR8 -- record refuses a failed harvest instead of recording a fabricated zero"
record_over() {
  ro_ledger="$1"; ro_store="$2"
  "$TOOL" record --ledger "$ro_ledger" --run "$RUNLOG" --transcripts "$ro_store" \
    --measurement "$MEAS" --config "$CONF" --estimate-tickets 3 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
    --estimate-tokens 1200000 --estimate-usd 20.00 --estimate-source "$EST_SOURCE" 2>&1
}

# The expected exit status and stderr are DERIVED by running harvest-usage.sh over the same bad
# path, never written here as literals: a guard restating the message it checks for moves with any
# edit to it and can never separate the two (`testing-conventions.md`).
# The path as a native program prints it: Git Bash hands Python `C:/...` for `/tmp/...`.
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "$1"; fi; }
MISSING_STORE="$(native "$FIX/store-that-does-not-exist")"
H_RC=0; H_ERR="$("$HARVEST" "$MISSING_STORE" 2>&1 >/dev/null)" || H_RC=$?
if [ "$H_RC" -ne 0 ] && [ -n "$H_ERR" ]; then
  ok "harvest-usage.sh itself refuses the missing store (exit $H_RC), so the swallow is on the ledger side"
else
  bad "AC1/FR8 -- harvest-usage.sh did not refuse a missing transcripts directory, so this case cannot exercise the swallow"
fi

HF_LEDGER="$FIX/harvest-fail-ledger.md"
cp "$EMPTY" "$HF_LEDGER"
HF_RC=0; HF_OUT="$(record_over "$HF_LEDGER" "$MISSING_STORE")" || HF_RC=$?
if [ "$HF_RC" -ne 0 ]; then
  ok "record over a missing transcripts directory exits non-zero"
else
  bad "AC1/FR8 -- record over a missing transcripts directory exited 0; an actual nobody measured was recorded"
fi
# The message, not the status: `exits non-zero` is satisfied by the silent refusal the rule exists
# to forbid. It must carry the subprocess's own stderr and its exit status, the way read_run and
# read_config already name the input they refused.
case "$HF_OUT" in
  *"$H_ERR"*) ok "and the refusal carries harvest-usage.sh's own stderr" ;;
  *) bad "AC1/FR8 -- the refusal does not carry the harvest stderr ($H_ERR); got: $(printf '%s' "$HF_OUT" | tr '\n' ' ' | cut -c1-200)" ;;
esac
# Anchored to `exit <n>`, never to the bare number: a lone "2" is satisfied by any figure the
# block happens to print, and this assertion was observed passing against the UNFIXED tool for
# exactly that reason.
case "$HF_OUT" in
  *"exit $H_RC"*) ok "and names its exit status" ;;
  *) bad "AC1/FR8 -- the refusal does not name the harvest exit status as 'exit $H_RC'; got: $(printf '%s' "$HF_OUT" | tr '\n' ' ' | cut -c1-200)" ;;
esac
if grep -q '^## sprint ' "$HF_LEDGER"; then
  bad "AC1/FR8 -- record appended a sprint block before refusing the harvest; the fabrication is already committed"
else
  ok "and appended no sprint block"
fi

# THE SECOND SWALLOW, which the exit-status case above cannot reach. harvest() also returned
# (0.0, 0) when the subprocess exited 0 but stdout carried no parsable TOTAL line -- a format
# change or a truncated run, recorded as a measurement of zero under the same false citation.
# Exercised against a COPY of the tool placed beside a stub harvest-usage.sh, because HARVEST is
# resolved relative to the tool's own directory. The copy is made fresh from $TOOL on every run,
# so it cannot drift from the subject under test.
echo "AC1/FR8 -- record refuses a harvest that exits 0 with no parsable TOTAL line"
mkdir -p "$FIX/bin"
cp "$TOOL" "$FIX/bin/sprint-ledger.sh"
cat > "$FIX/bin/harvest-usage.sh" <<'STUB'
#!/bin/sh
echo "HARVEST of 0 sessions"
echo "this build prints no TOTAL line at all"
exit 0
STUB
chmod +x "$FIX/bin/harvest-usage.sh" "$FIX/bin/sprint-ledger.sh"
NT_LEDGER="$FIX/no-total-ledger.md"
cp "$EMPTY" "$NT_LEDGER"
NT_RC=0
NT_OUT="$("$FIX/bin/sprint-ledger.sh" record --ledger "$NT_LEDGER" --run "$RUNLOG" \
  --transcripts "$FIX/store" --measurement "$MEAS" --config "$CONF" \
  --estimate-tickets 3 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior --estimate-tokens 1200000 \
  --estimate-usd 20.00 --estimate-source "$EST_SOURCE" 2>&1)" || NT_RC=$?
if [ "$NT_RC" -ne 0 ]; then
  ok "record refuses a harvest whose stdout carries no TOTAL line"
else
  bad "AC1/FR8 -- a harvest exiting 0 with no TOTAL line was recorded as a measurement of zero"
fi
# Anchored to the stdout the stub actually printed, so the message is shown to carry what it
# refused rather than merely to have refused.
case "$NT_OUT" in
  *"no TOTAL line at all"*) ok "and the refusal quotes the unparsable output" ;;
  *) bad "AC1/FR8 -- the refusal does not carry the output it could not parse; got: $(printf '%s' "$NT_OUT" | tr '\n' ' ' | cut -c1-200)" ;;
esac
if grep -q '^## sprint ' "$NT_LEDGER"; then
  bad "AC1/FR8 -- record appended a sprint block before refusing the unparsable harvest"
else
  ok "and appended no sprint block"
fi

# THE EXCEPTION, pinned so the refusal above cannot be widened onto a real measurement.
echo "AC1/FR8 -- an empty store is a measured zero, not a harvest failure"
mkdir -p "$FIX/store-empty"
EZ_LEDGER="$FIX/empty-store-ledger.md"
cp "$EMPTY" "$EZ_LEDGER"
EZ_RC=0; EZ_OUT="$(record_over "$EZ_LEDGER" "$FIX/store-empty")" || EZ_RC=$?
if [ "$EZ_RC" -eq 0 ]; then
  ok "record over a real but empty store is accepted"
else
  bad "AC1/FR8 -- record refused an EMPTY store; harvest-usage.sh exits 0 with TOTAL 0.00 there, which is a measurement and not a failure. Got: $(printf '%s' "$EZ_OUT" | tr '\n' ' ' | cut -c1-200)"
fi
if grep -qE "^\|[[:space:]]*usd[[:space:]]*\|[^|]*\|[[:space:]]*0\.00[[:space:]]*\|" "$EZ_LEDGER"; then
  ok "and the measured zero is recorded as the usd actual"
else
  bad "AC1/FR8 -- an empty store did not record 0.00 as the usd actual; got: $(grep -E '^\|[[:space:]]*usd' "$EZ_LEDGER" || echo 'no usd row')"
fi

echo "FR2 -- wall-clock is derived from the run log's own UTC timestamps"
# 09:00:00Z to 14:00:00Z is 300 minutes, and nothing else in the repo emits it.
if grep -qE "^\|[[:space:]]*elapsed_min[[:space:]]*\|[^|]*\|[[:space:]]*300[[:space:]]*\|" "$BLOCK"; then
  ok "the actual elapsed time is 300 minutes, bracketed by the log's first and last event"
else
  bad "FR2 -- elapsed actual is not 300: $(grep elapsed_min "$BLOCK" | tr '\n' ' ' | cut -c1-160)"
fi

echo "FR3/AC1 -- the dollar actual is the run's own sessions, not the whole store"
if grep -qE "^\|[[:space:]]*usd[[:space:]]*\|[^|]*\|[[:space:]]*16\.00[[:space:]]*\|" "$BLOCK"; then
  ok "the actual spend is USD 16.00 -- the run's two sessions, not the store's 36.00"
else
  bad "FR3 -- the dollar actual is not 16.00: $(grep '| usd' "$BLOCK" | tr '\n' ' ' | cut -c1-160)"
fi

echo "AC4 -- a multi-ticket develop gate records the predicted cost beside the observed one"
GATELINE="$(grep '^GATE ' "$BLOCK" || true)"
if [ -n "$GATELINE" ]; then
  ok "the block carries a GATE line for the develop gate"
else
  bad "AC4 -- no GATE line; the linear model in config.yml stays unfalsifiable"
fi
case "$GATELINE" in
  *predicted*) ok "and it names a predicted cost" ;;
  *) bad "AC4 -- the GATE line records no prediction: $GATELINE" ;;
esac
case "$GATELINE" in
  *observed*) ok "beside the observed cost" ;;
  *) bad "AC4 -- the GATE line records no observed cost: $GATELINE" ;;
esac
# config.yml's model is base + per_extra x (n-1): 3.59 + 1.39 x 2 = 6.37 for three tickets.
case "$GATELINE" in
  *"predicted USD 6.37 "*) ok "and the prediction is config.yml's model evaluated at three tickets, 6.37" ;;
  *) bad "AC4 -- the prediction is not config.yml's model at n=3 (expected 6.37): $GATELINE" ;;
esac
case "$GATELINE" in
  *10.00*) ok "against the gate session's observed USD 10.00" ;;
  *) bad "AC4 -- the observed gate cost is not the develop session's 10.00: $GATELINE" ;;
esac

echo "FR7 -- verify cost per ticket is recorded for a batched session"
VLINE="$(grep '^RATIO  *verify_usd_per_ticket' "$BLOCK" || true)"
if [ -n "$VLINE" ]; then
  ok "the block carries a verify cost-per-ticket ratio"
else
  bad "FR7 -- no verify_usd_per_ticket ratio; 0132's performance claim stays unmeasured"
fi
case "$VLINE" in
  *batched*) ok "and says whether the session was batched" ;;
  *) bad "FR7 -- the ratio does not distinguish batched from unbatched: $VLINE" ;;
esac
case "$VLINE" in
  *2.00*) ok "USD 6.00 over three tickets is 2.00 each" ;;
  *) bad "FR7 -- the per-ticket figure is not 2.00: $VLINE" ;;
esac

echo "FR5 -- findings parked per sprint, and what the retro consumed against what it produced"
if grep -q '^FINDINGS ' "$BLOCK"; then ok "the block records findings parked"; else bad "FR5 -- no FINDINGS line"; fi
case "$(grep '^FINDINGS ' "$BLOCK" || true)" in
  *" 5"*) ok "and the count is the run's own outcomes summed, 3 plus 2" ;;
  *) bad "FR5 -- findings parked is not 5: $(grep '^FINDINGS ' "$BLOCK" || true)" ;;
esac

echo "AC6/FR8 -- every ratio carries a source and a stamp on BOTH sides"
# Structural, not vocabulary: a RATIO line must be followed by a numerator line and a denominator
# line, each carrying an `@` stamp. The defect this repairs -- a pinned numerator over a live
# denominator -- is invisible to any assertion made on the ratio's own line.
#
# REPORTED FROM A FLUSH, never from inside the denominator rule. The first version printed only
# when a `denominator ` line arrived, so a RATIO with a numerator and NO denominator at all ran
# nothing and printed nothing -- the guard was green on the shape that satisfies "Red if either is
# bare" least of all. A pending ratio is now reported when the next RATIO anchor or EOF arrives.
ratio_bad() {
  awk '
    function flush() { if (r != "" && (!n || !d)) print r; r = ""; n = 0; d = 0 }
    /^RATIO /         { flush(); r = $0; next }
    /^ *numerator /   { if (r != "" && index($0, "@")) n = 1; next }
    /^ *denominator / { if (r != "" && index($0, "@")) d = 1; flush(); next }
    END               { flush() }
  ' "$1"
}

# The guard is checked against its own four defect shapes before it is trusted on the real block.
# Without this, "every ratio is stamped" and "this awk cannot see the defect" are the same green
# (`testing-conventions.md`, a guard only ever seen passing is indistinguishable from one wired to
# nothing).
ratio_case() {
  rc_name="$1"; rc_want="$2"; rc_file="$FIX/ratiocase"
  cat > "$rc_file"
  rc_got="$(ratio_bad "$rc_file" || true)"
  if [ "$rc_want" = report ] && [ -n "$rc_got" ]; then
    ok "the ratio guard reports $rc_name"
  elif [ "$rc_want" = silent ] && [ -z "$rc_got" ]; then
    ok "the ratio guard passes $rc_name"
  else
    bad "AC6 -- the ratio guard is wrong about $rc_name (wanted $rc_want, got: ${rc_got:-nothing})"
  fi
}
ratio_case "a fully stamped ratio" silent <<'RC'
RATIO verify_usd_per_ticket batched = 2.00
  numerator USD 6.00 (run log @ 2026-09-06T14:00:00Z)
  denominator 3 tickets (run log @ 2026-09-06T14:00:00Z)
RC
ratio_case "an unstamped denominator" report <<'RC'
RATIO verify_usd_per_ticket batched = 2.00
  numerator USD 6.00 (run log @ 2026-09-06T14:00:00Z)
  denominator 3 tickets
RC
ratio_case "an unstamped numerator" report <<'RC'
RATIO verify_usd_per_ticket batched = 2.00
  numerator USD 6.00
  denominator 3 tickets (run log @ 2026-09-06T14:00:00Z)
RC
ratio_case "a MISSING denominator line, which the first version could not see" report <<'RC'
RATIO verify_usd_per_ticket batched = 2.00
  numerator USD 6.00 (run log @ 2026-09-06T14:00:00Z)
RC
ratio_case "a missing denominator followed by another ratio, so EOF is not what catches it" report <<'RC'
RATIO verify_usd_per_ticket batched = 2.00
  numerator USD 6.00 (run log @ 2026-09-06T14:00:00Z)
RATIO develop_usd_per_ticket = 4.03
  numerator USD 12.09 (run log @ 2026-09-06T14:00:00Z)
  denominator 3 tickets (run log @ 2026-09-06T14:00:00Z)
RC

RATIOBAD="$(ratio_bad "$BLOCK" || true)"
NRATIO="$(grep -c '^RATIO ' "$BLOCK" || true)"
if [ "$NRATIO" -ge 1 ]; then
  ok "the block carries at least one ratio to check"
else
  bad "AC6 -- no RATIO line in the block, so the provenance rule has nothing to bind to"
fi
if [ -z "$RATIOBAD" ]; then
  ok "every ratio carries a stamped numerator and a stamped denominator"
else
  bad "AC6 -- a ratio is missing a stamped side: $RATIOBAD"
fi
# And every figure line names a source. Anchored to the absence of a source, not to a vocabulary.
NOSRC="$(grep -E '^(GATE|DESIGN|FINDINGS|RETRO) ' "$BLOCK" | grep -v '@' || true)"
if [ -z "$NOSRC" ]; then
  ok "every derived line carries an as-at stamp"
else
  bad "FR8 -- a derived line carries no stamp: $NOSRC"
fi

echo "AC5/privacy -- the ledger holds aggregates only"
if grep -q 'SENTINELPROSE' "$OUTLEDGER"; then
  bad "AC5 -- message text from the fixture transcript reached the ledger"
else
  ok "the fixture's message text is absent from the ledger"
fi
# Every generated line inside the aggregate character set. Prose fails this long before it says
# anything; the preamble is authored and is excluded by scoping to the block.
BADLINE="$(grep -vn '^[A-Za-z0-9 .,%|:@/_#()=-]*$' "$BLOCK" | head -1 || true)"
if [ -z "$BADLINE" ]; then
  ok "every generated ledger line is within the aggregate-figures character set"
else
  bad "AC5 -- generated ledger line outside the aggregate-figures character set: $BADLINE"
fi

# --- the skill says so where a supervisor reads it ---------------------------------------------
echo "the sprint skill carries the loop, where a supervisor reads it"
if says "$SKILL" "The proposal — what a person confirms before any stage runs" 'LEDGER.md'; then
  ok "the proposal section names the ledger it derives the estimate from"
else
  bad "FR4 -- the proposal section never names the ledger; the estimate cannot improve"
fi
if says "$SKILL" "Step 5 — The run log" 'LEDGER.md'; then
  ok "the run-log section names the ledger as the durable record"
else
  bad "FR1 -- the run log section does not distinguish the deletable log from the durable ledger"
fi
if grep -qF 'tools/sprint-ledger.sh' "$SKILL"; then
  ok "the skill names the tool that writes and reads it"
else
  bad "FR1 -- the skill names no tool; the ledger would be written by hand or not at all"
fi
# Anchored to the ESTIMATE being written first, never to the phrase "before the first dispatch",
# which the proposal section already carries about a different event -- scope_confirmed. That
# looser assertion was green before a line of this ticket was written.
if says "$SKILL" "The proposal — what a person confirms before any stage runs" 'estimate is written to the ledger before the first dispatch'; then
  ok "the estimate is written to the ledger before the first stage runs"
else
  bad "FR1 -- nothing says the estimate is written before the work, which is what makes it an estimate"
fi
if says "$SKILL" "Step 6 — The findings gate, and the end of the run" 'sprint-ledger.sh record'; then
  ok "and the actuals are recorded against it before the run ends"
else
  bad "FR1 -- the run can end without ever scoring its estimate; an unscored estimate never improves"
fi

# --- 0134 FR7/FR8 -- one DESIGN line per design session the sprint dispatched --------------------
# A design session run alongside develop is claimed to cost no more than one run after it. That
# claim is only checkable if every such session is priced AND classified, and the classification
# comes from the run log's own windows -- never from a flag the supervisor sets about itself.
#
# FOUR design sessions, one per shape the overlap rule has to get right:
#   0202  dispatched and finished INSIDE the develop window          -> concurrent
#   0205  dispatched inside it and finished AFTER it                -> concurrent (partial overlap)
#   0203  dispatched after the develop outcome                      -> sequential
#   0204  dispatched and never answered -- a killed session         -> not measured (AC7)
# The partial overlap is what reds an implementation that only asks whether one window CONTAINS
# the other.
echo "0134 AC6/AC7 -- a DESIGN line per design session, classified from the run log's windows"
DRUN="$FIX/r-design.jsonl"
SID_DDEV="dddddddd-0000-0000-0000-000000000000"
SID_DA="eeeeeeee-0000-0000-0000-000000000000"
SID_DD="abababab-0000-0000-0000-000000000000"
SID_DB="ffffffff-0000-0000-0000-000000000000"
SID_DC="99999999-0000-0000-0000-000000000000"
cat > "$DRUN" <<JSON
{"ts":"2026-09-12T09:00:00Z","run":"r-design","event":"run_started"}
{"ts":"2026-09-12T09:01:00Z","run":"r-design","event":"scope_confirmed","tickets":["0201","0202","0203","0204","0205"]}
{"ts":"2026-09-12T09:02:00Z","run":"r-design","event":"dispatch","stage":"develop","session_id":"$SID_DDEV","tickets":["0201"]}
{"ts":"2026-09-12T09:10:00Z","run":"r-design","event":"dispatch","stage":"design","session_id":"$SID_DA","tickets":["0202"]}
{"ts":"2026-09-12T10:00:00Z","run":"r-design","event":"outcome","stage":"design","session_id":"$SID_DA","findings_parked":0,"tickets":[{"id":"0202"}]}
{"ts":"2026-09-12T10:30:00Z","run":"r-design","event":"dispatch","stage":"design","session_id":"$SID_DD","tickets":["0205"]}
{"ts":"2026-09-12T11:00:00Z","run":"r-design","event":"outcome","stage":"develop","session_id":"$SID_DDEV","findings_parked":0,"tickets":[{"id":"0201"}]}
{"ts":"2026-09-12T11:20:00Z","run":"r-design","event":"outcome","stage":"design","session_id":"$SID_DD","findings_parked":0,"tickets":[{"id":"0205"}]}
{"ts":"2026-09-12T11:30:00Z","run":"r-design","event":"dispatch","stage":"design","session_id":"$SID_DB","tickets":["0203"]}
{"ts":"2026-09-12T12:00:00Z","run":"r-design","event":"outcome","stage":"design","session_id":"$SID_DB","findings_parked":0,"tickets":[{"id":"0203"}]}
{"ts":"2026-09-12T12:10:00Z","run":"r-design","event":"dispatch","stage":"design","session_id":"$SID_DC","tickets":["0204"]}
{"ts":"2026-09-12T12:30:00Z","run":"r-design","event":"sprint_ended"}
JSON
mkdir -p "$FIX/dstore"
mk_session "$SID_DDEV" develop 400000 > "$FIX/dstore/$SID_DDEV.jsonl"
mk_session "$SID_DA"   design   40000 > "$FIX/dstore/$SID_DA.jsonl"     # USD 1.00
mk_session "$SID_DD"   design  160000 > "$FIX/dstore/$SID_DD.jsonl"     # USD 4.00
mk_session "$SID_DB"   design   80000 > "$FIX/dstore/$SID_DB.jsonl"     # USD 2.00
mk_session "$SID_DC"   design  120000 > "$FIX/dstore/$SID_DC.jsonl"     # USD 3.00

# The prediction is DERIVED from MEASUREMENT.md's design row -- cost over sessions -- never written
# here as a literal, which would pin a figure the ticket itself says is a prior of one session.
PRED_DESIGN="$(awk -F'|' '$2 ~ /^ *design *$/ { c = $5; s = $3; gsub(/[ $,]/, "", c); gsub(/[ ,]/, "", s); printf "%.2f", c / s; exit }' "$MEAS")"
if [ -n "$PRED_DESIGN" ]; then
  ok "MEASUREMENT.md carries a design per-session mean to predict from (USD $PRED_DESIGN)"
else
  bad "0134 FR7 -- no design row in MEASUREMENT.md's per-skill table; the prediction has no source"
fi

DLEDGER="$FIX/design-ledger.md"
cp "$EMPTY" "$DLEDGER"
DREC="$("$TOOL" record --ledger "$DLEDGER" --run "$DRUN" --transcripts "$FIX/dstore" \
  --measurement "$MEAS" --config "$CONF" --estimate-tickets 5 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
  --estimate-tokens 1200000 --estimate-usd 20.00 --estimate-source "$EST_SOURCE" 2>&1 || true)"
DBLOCK="$FIX/dblock"
awk '/^## sprint /{s=1} s' "$DLEDGER" > "$DBLOCK" 2>/dev/null || : > "$DBLOCK"

NDESIGN="$(grep -c '^DESIGN ' "$DBLOCK" || true)"
if [ "$NDESIGN" = 4 ]; then
  ok "four design sessions produce four DESIGN lines"
else
  bad "0134 AC6 -- expected 4 DESIGN lines, got ${NDESIGN:-0}; record said: $(printf '%s' "$DREC" | tr '\n' ' ' | cut -c1-240)"
fi

design_line() { grep "^DESIGN $1 " "$DBLOCK" || true; }
# $1 ticket, $2 the classification it must carry, $3 the observed USD
design_case() {
  dc_line="$(design_line "$1")"
  case "$dc_line" in
    *" $2:"*) ok "$1 is classified $2" ;;
    *) bad "0134 AC6/AC7 -- $1 is not classified '$2': ${dc_line:-no DESIGN line}" ;;
  esac
  case "$dc_line" in
    *"observed USD $3 ("*) ok "and observes its own session's USD $3" ;;
    *) bad "0134 FR7 -- $1 does not observe USD $3 over its one session: ${dc_line:-no DESIGN line}" ;;
  esac
  case "$dc_line" in
    *"predicted USD $PRED_DESIGN (MEASUREMENT.md"*) ok "and predicts MEASUREMENT.md's design mean, USD $PRED_DESIGN" ;;
    *) bad "0134 FR7 -- $1 does not predict MEASUREMENT.md's design mean USD $PRED_DESIGN: ${dc_line:-no DESIGN line}" ;;
  esac
  # Both sides carry their own source AND stamp: an `@` inside the predicted clause, before the word
  # `observed`, and another after it. Anchored to ORDER rather than to parentheses, because the
  # harvest source reads `id(s)` and a `[^)]*` source pattern cannot match across it.
  case "$dc_line" in
    *"predicted "*"@ "*" observed USD "*"@ "*) ok "and both figures carry their own source and stamp" ;;
    *) bad "0134 FR7 -- $1's predicted and observed figures do not each carry an @-stamped source: ${dc_line:-no DESIGN line}" ;;
  esac
}
design_case 0202 concurrent 1.00
design_case 0205 concurrent 4.00
design_case 0203 sequential 2.00
design_case 0204 "concurrency not measured" 3.00

# AC7's red is a GUESS, and a guess can be either word. Asserted separately from the label above so
# a line reading "concurrency not measured: sequential" cannot pass on the label alone.
case "$(design_line 0204)" in
  *" concurrent"*|*sequential*) bad "0134 AC7 -- the unpaired window was classified anyway: $(design_line 0204)" ;;
  *) ok "the unpaired window is classified as neither concurrent nor sequential" ;;
esac

# The design sessions are not develop gates and not verify batches, so they add no GATE or RATIO
# line of their own -- one develop session means one GATE line.
NGATE="$(grep -c '^GATE ' "$DBLOCK" || true)"
if [ "$NGATE" = 1 ]; then
  ok "the design sessions add no GATE line beside the one develop gate"
else
  bad "0134 FR7 -- expected exactly 1 GATE line, got ${NGATE:-0}"
fi

# The privacy assertion covers the new line too: the fixture transcripts carry the same sentinel.
if grep -q 'SENTINELPROSE' "$DLEDGER"; then
  bad "0134 privacy -- message text from a design fixture transcript reached the ledger"
else
  ok "no design transcript text reaches the ledger"
fi
DBAD="$(grep -vn '^[A-Za-z0-9 .,%|:@/_#()=-]*$' "$DBLOCK" | head -1 || true)"
if [ -z "$DBAD" ]; then
  ok "every generated line, DESIGN lines included, is within the aggregate-figures character set"
else
  bad "0134 privacy -- a generated line is outside the aggregate-figures character set: $DBAD"
fi

# The other half of AC7's rule. A develop session that never answered may have run past the design
# session's end, so the answer is unknown -- reading it as `sequential` would put a data point in the
# comparison that it never was, exactly as a killed design session would.
echo "0134 AC7 -- an unanswered develop window that could overlap makes the answer unknown"
URUN="$FIX/r-unanswered.jsonl"
cat > "$URUN" <<JSON
{"ts":"2026-09-12T09:00:00Z","run":"r-unanswered","event":"dispatch","stage":"develop","session_id":"$SID_DDEV","tickets":["0301"]}
{"ts":"2026-09-12T09:10:00Z","run":"r-unanswered","event":"dispatch","stage":"design","session_id":"$SID_DA","tickets":["0302"]}
{"ts":"2026-09-12T10:00:00Z","run":"r-unanswered","event":"outcome","stage":"design","session_id":"$SID_DA","tickets":[{"id":"0302"}]}
JSON
ULEDGER="$FIX/unanswered-ledger.md"
cp "$EMPTY" "$ULEDGER"
"$TOOL" record --ledger "$ULEDGER" --run "$URUN" --transcripts "$FIX/dstore" \
  --measurement "$MEAS" --config "$CONF" --estimate-tickets 2 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
  --estimate-tokens 1200000 --estimate-usd 20.00 --estimate-source "$EST_SOURCE" >/dev/null 2>&1 || true
ULINE="$(grep '^DESIGN 0302 ' "$ULEDGER" || true)"
case "$ULINE" in
  *" concurrency not measured:"*) ok "a design session beside an unanswered develop window is not measured" ;;
  *) bad "0134 AC7 -- a design session beside an unanswered develop window was classified: ${ULINE:-no DESIGN line}" ;;
esac

echo "0134 -- LEDGER.md explains the DESIGN line where a reader learns to read a block"
if says "$LEDGER" "How to read a block" '`DESIGN'; then
  ok "How to read a block names the DESIGN line"
else
  bad "0134 FR7 -- LEDGER.md's How to read a block does not describe the DESIGN line"
fi

# --- 0152 AC1 -- estimate with --queue returns non-zero USD citing MEASUREMENT.md ---------------
echo "0152 AC1 -- estimate with --queue --retro --tickets 0 returns non-zero USD with source"
TAIL_EST="$("$TOOL" estimate --ledger "$EMPTY" --measurement "$MEAS" --config "$CONF" \
  --tickets 0 --develop-gates 0 --verify-sessions 0 --retro --queue 2>&1 || true)"
TAIL_USD="$(printf '%s' "$TAIL_EST" | grep '^ESTIMATE  usd' || true)"
case "$TAIL_USD" in
  "")
    bad "0152 AC1 -- estimate produced no usd line for a tail-only run; got: $(printf '%s' "$TAIL_EST" | tr '\n' ' ' | cut -c1-200)"
    ;;
  *" 0.00 "*)
    bad "0152 AC1 -- tail estimate returned USD 0.00; --queue flag is missing or queue has no MEASUREMENT.md row: $TAIL_USD"
    ;;
  *MEASUREMENT*|*LEDGER*)
    ok "tail-only estimate is non-zero and cites its source"
    ;;
  *)
    bad "0152 AC1 -- tail estimate does not cite its source: $TAIL_USD"
    ;;
esac

# --- 0152 AC2 -- config.yml stage_budget_usd has a queue key -----------------------------------
echo "0152 AC2 -- config.yml stage_budget_usd has a queue key"
if grep -qE '^\s+queue:' "$CONF"; then
  ok "config.yml stage_budget_usd has a queue cap"
else
  bad "0152 AC2 -- config.yml has no queue cap under stage_budget_usd; add queue: 6.36  # 4.24 x 1.5"
fi

# --- 0152 AC3 -- tail-cap scales above base cap at 9x threshold --------------------------------
echo "0152 AC3 -- tail-cap with findings=9x threshold exceeds base cap"
THRESHOLD="$(sed -n 's/^findings_threshold: *//p' "$CONF")"
if [ -z "$THRESHOLD" ]; then
  bad "0152 AC3 -- could not read findings_threshold from config.yml"
else
  FINDINGS_9X="$((THRESHOLD * 9))"
  BASE_CAP="$(grep -A30 'stage_budget_usd:' "$CONF" | grep -E '^\s+queue:' | sed 's/.*queue: *//' | cut -d'#' -f1 | tr -d ' \t')"
  if [ -z "$BASE_CAP" ]; then
    bad "0152 AC3 -- no queue cap in config.yml to compare against"
  else
    SCALED="$("$TOOL" tail-cap --findings "$FINDINGS_9X" --threshold "$THRESHOLD" --base-cap "$BASE_CAP" 2>&1 || true)"
    if python3 -c "import sys; f,b=float('$SCALED'),float('$BASE_CAP'); sys.exit(0 if f>b else 1)" 2>/dev/null; then
      ok "at 9x threshold (findings=$FINDINGS_9X), scaled cap ($SCALED) exceeds base cap ($BASE_CAP)"
    else
      bad "0152 AC3 -- scaled cap does not exceed base cap at 9x threshold: scaled=${SCALED:-empty} base=$BASE_CAP"
    fi
  fi
fi

# --- 0152 re-verification -- queue is priced on its own, and the tail survives a ledger history --
# The first AC1 guard stayed green with queue pricing deleted, because --retro alone keeps the
# figure non-zero (mutation M1a). And with LEDGER.md holding history the tail was dropped outright:
# `tokens 0 source: LEDGER.md` for a run dispatching two stages. Figures are compared, never pinned,
# so a re-recorded MEASUREMENT.md cannot turn these red.
est_field() { printf '%s\n' "$1" | awk -v f="$2" '$1=="ESTIMATE" && $2==f {print $3; exit}'; }
est_line()  { printf '%s\n' "$1" | awk -v f="$2" '$1=="ESTIMATE" && $2==f {print; exit}'; }
gt() { python3 -c "import sys; sys.exit(0 if float('$1') > float('$2') else 1)" 2>/dev/null; }
near() { python3 -c "import sys; sys.exit(0 if abs(float('$1') - float('$2')) <= $3 else 1)" 2>/dev/null; }

echo "0152 FR1 -- --queue adds the queue session to a --retro estimate"
R_ONLY="$("$TOOL" estimate --ledger "$EMPTY" --measurement "$MEAS" --config "$CONF" \
  --tickets 0 --develop-gates 0 --verify-sessions 0 --retro 2>&1 || true)"
RQ="$("$TOOL" estimate --ledger "$EMPTY" --measurement "$MEAS" --config "$CONF" \
  --tickets 0 --develop-gates 0 --verify-sessions 0 --retro --queue 2>&1 || true)"
for figure in usd tokens; do
  if gt "$(est_field "$RQ" "$figure")" "$(est_field "$R_ONLY" "$figure")"; then
    ok "$figure with --retro --queue exceeds --retro alone"
  else
    bad "0152 FR1 -- --queue added nothing to $figure: retro+queue=$(est_field "$RQ" "$figure") retro=$(est_field "$R_ONLY" "$figure")"
  fi
done

echo "0152 FR1 -- a tail-only run on a ledger with history is still priced from MEASUREMENT.md"
HIST_TAIL="$("$TOOL" estimate --ledger "$HIST" --measurement "$MEAS" --config "$CONF" \
  --tickets 0 --develop-gates 0 --verify-sessions 0 --retro --queue 2>&1 || true)"
for figure in usd tokens; do
  if near "$(est_field "$HIST_TAIL" "$figure")" "$(est_field "$RQ" "$figure")" 1; then
    ok "$figure for a tail-only run is the same whatever LEDGER.md holds"
  else
    bad "0152 FR1 -- tail-only $figure on a history ledger is $(est_field "$HIST_TAIL" "$figure"), on an empty one $(est_field "$RQ" "$figure")"
  fi
  case "$(est_line "$HIST_TAIL" "$figure")" in
    *MEASUREMENT.md*) ok "and the tail-only $figure cites MEASUREMENT.md" ;;
    *) bad "0152 NFR -- tail-only $figure does not cite the source it was derived from: $(est_line "$HIST_TAIL" "$figure")" ;;
  esac
done

echo "0152 FR1 -- tickets plus a tail on a history ledger is the ledger's tickets plus the tail sessions"
HIST_T2="$("$TOOL" estimate --ledger "$HIST" --measurement "$MEAS" --config "$CONF" \
  --tickets 2 --develop-gates 1 --verify-sessions 1 2>&1 || true)"
HIST_T2Q="$("$TOOL" estimate --ledger "$HIST" --measurement "$MEAS" --config "$CONF" \
  --tickets 2 --develop-gates 1 --verify-sessions 1 --retro --queue 2>&1 || true)"
for figure in usd tokens; do
  WANT="$(python3 -c "print(float('$(est_field "$HIST_T2" "$figure")') + float('$(est_field "$RQ" "$figure")'))" 2>/dev/null || echo none)"
  if near "$(est_field "$HIST_T2Q" "$figure")" "$WANT" 1; then
    ok "$figure is the ledger's two tickets plus the tail sessions ($WANT)"
  else
    bad "0152 FR1 -- $figure with tickets and a tail is $(est_field "$HIST_T2Q" "$figure"), expected ledger + tail = $WANT"
  fi
  case "$(est_line "$HIST_T2Q" "$figure")" in
    *LEDGER.md*MEASUREMENT.md*|*MEASUREMENT.md*LEDGER.md*) ok "and $figure names both sources it was derived from" ;;
    *) bad "0152 NFR -- $figure mixes ledger and MEASUREMENT.md figures but does not name both: $(est_line "$HIST_T2Q" "$figure")" ;;
  esac
done

echo "0152 -- tail-cap refuses a zero threshold rather than tracing back"
ZT_OUT="$("$TOOL" tail-cap --findings 3 --threshold 0 --base-cap 6.36 2>&1)" && ZT_RC=0 || ZT_RC=$?
case "$ZT_RC:$ZT_OUT" in
  0:*) bad "0152 -- tail-cap accepted --threshold 0: $ZT_OUT" ;;
  *Traceback*) bad "0152 -- tail-cap --threshold 0 crashed with a traceback instead of a message" ;;
  *threshold*) ok "tail-cap --threshold 0 exits non-zero naming the threshold" ;;
  *) bad "0152 -- tail-cap --threshold 0 failed without naming the threshold: $ZT_OUT" ;;
esac

# --- 0162 — an unpriced harvest is never recorded as a measured zero ----------------------------
#
# harvest() parsed only the TOTAL row, and a turn on a model with no published rate contributes
# nothing to it -- so an all-unpriced harvest reads as USD 0.00 over 0 tokens, which is
# indistinguishable from a measured zero and then feeds the per-ticket mean of every later
# estimate. run-20260913T034946Z recorded exactly that for two sessions that committed real work.
echo "0162 AC1 — an all-unpriced harvest records 'unpriced', not 0.00"

# Same two run sessions, same token counts, on a model id RATES does not carry.
mkdir -p "$FIX/store-unpriced"
mk_unpriced() { # <session-id> <skill> <output-tokens>
  printf '{"type":"user","timestamp":"2026-09-06T09:02:00.000Z","message":{"role":"user","content":"<command-name>/ai-building-tools:%s</command-name>"}}\n' "$2"
  printf '{"type":"assistant","timestamp":"2026-09-06T09:03:00.000Z","message":{"id":"msg_unpriced_%s","model":"claude-no-such-model-0","content":[{"type":"text","text":"SENTINELPROSE"}],"usage":%s}}\n' "$2" "$(u "$3")"
}
mk_unpriced "$SID_DEV" develop 400000 > "$FIX/store-unpriced/$SID_DEV.jsonl"
mk_unpriced "$SID_VER" verify  240000 > "$FIX/store-unpriced/$SID_VER.jsonl"

UP_LEDGER="$FIX/unpriced-ledger.md"
cp "$EMPTY" "$UP_LEDGER"
UP_OUT="$("$TOOL" record --ledger "$UP_LEDGER" --run "$RUNLOG" --transcripts "$FIX/store-unpriced" \
       --measurement "$MEAS" --config "$CONF" --estimate-tickets 3 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
       --estimate-tokens 1200000 --estimate-usd 20.00 \
       --estimate-source "$EST_SOURCE" 2>&1 || true)"
UP_USD="$(grep -E '^\|[[:space:]]*usd[[:space:]]*\|' "$UP_LEDGER" || true)"
UP_TOK="$(grep -E '^\|[[:space:]]*tokens[[:space:]]*\|' "$UP_LEDGER" || true)"

case "$UP_USD" in
  *unpriced*) ok "the usd row's Actual reads unpriced" ;;
  "") bad "0162 AC1 — no usd row was recorded at all; got: $(printf '%s' "$UP_OUT" | tr '\n' ' ' | cut -c1-200)" ;;
  *) bad "0162 AC1 — the usd Actual is not 'unpriced': $UP_USD" ;;
esac
# Anchored on the ACTUAL cell, not the line: the estimate column legitimately carries 20.00, so a
# whole-line search for a figure would pass on a row whose actual still read 0.00.
UP_USD_ACTUAL="$(printf '%s\n' "$UP_USD" | awk -F'|' '{gsub(/^[ \t]+|[ \t]+$/,"",$4); print $4}')"
case "$UP_USD_ACTUAL" in
  *0.00*) bad "0162 AC1 — the usd Actual still reads a measured 0.00: $UP_USD" ;;
  *) ok "and carries no 0.00 in the Actual column" ;;
esac
case "$UP_TOK" in
  *unpriced*) ok "the tokens row's Actual reads unpriced too" ;;
  *) bad "0162 AC1 — the tokens Actual is not 'unpriced': $UP_TOK" ;;
esac
# The SOURCE cell, and matched on "unpriced: 2" rather than on a bare 2 — the estimate column
# holds 20.00, so a whole-row search for the digit passes with nothing implemented at all.
UP_USD_SRC="$(printf '%s\n' "$UP_USD" | awk -F'|' '{gsub(/^[ \t]+|[ \t]+$/,"",$5); print $5}')"
case "$UP_USD_SRC" in
  *"unpriced: 2"*) ok "and its source cell names the 2 turns that went unpriced" ;;
  *) bad "0162 FR2 — the usd row's source cell does not name the unpriced turn count: $UP_USD_SRC" ;;
esac

echo "0162 AC2 — a partly-priced harvest keeps its figures and says so"
mkdir -p "$FIX/store-partial"
# One priced turn (USD 10.00) and one unpriced, in the two sessions the run names.
mk_session  "$SID_DEV" develop 400000 > "$FIX/store-partial/$SID_DEV.jsonl"
mk_unpriced "$SID_VER" verify  240000 > "$FIX/store-partial/$SID_VER.jsonl"
PA_LEDGER="$FIX/partial-ledger.md"
cp "$EMPTY" "$PA_LEDGER"
PA_OUT="$("$TOOL" record --ledger "$PA_LEDGER" --run "$RUNLOG" --transcripts "$FIX/store-partial" \
       --measurement "$MEAS" --config "$CONF" --estimate-tickets 3 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
       --estimate-tokens 1200000 --estimate-usd 20.00 \
       --estimate-source "$EST_SOURCE" 2>&1 || true)"
PA_USD="$(grep -E '^\|[[:space:]]*usd[[:space:]]*\|' "$PA_LEDGER" || true)"
case "$PA_USD" in
  *"10.00"*) ok "the priced turn's USD 10.00 is still recorded" ;;
  "") bad "0162 AC2 — no usd row recorded; got: $(printf '%s' "$PA_OUT" | tr '\n' ' ' | cut -c1-200)" ;;
  *) bad "0162 AC2 — the priced figure was lost: $PA_USD" ;;
esac
case "$PA_USD" in
  *"partial: 1 unpriced turn(s)"*) ok "and the row is labelled 'partial: 1 unpriced turn(s)'" ;;
  *) bad "0162 AC2/FR3 — the partial label is missing: $PA_USD" ;;
esac

echo "0162 AC3 — the estimate skips an unpriced block rather than reading it as zero"
# Two recorded sprints: 3 tickets whose usd was never priced, and 2 tickets costing USD 10.00.
# The per-ticket mean must be 10.00/2, never 10.00/5 -- the latter is the unpriced block silently
# voting zero, which is the whole harm this ticket exists to stop.
AC3_LEDGER="$FIX/ac3-ledger.md"
cat > "$AC3_LEDGER" <<'MD'
# Sprint ledger

## sprint r-one -- ended 2026-09-01T00:00:00Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 3 | 3 | fixture |
| usd | 9.00 | unpriced | fixture |

## sprint r-two -- ended 2026-09-02T00:00:00Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 2 | 2 | fixture |
| usd | 9.00 | 10.00 | fixture |
MD
AC3_OUT="$("$TOOL" estimate --ledger "$AC3_LEDGER" --measurement "$MEAS" --config "$CONF" \
           --tickets 1 --develop-gates 1 --verify-sessions 1 2>&1 || true)"
case "$AC3_OUT" in
  *"5.00"*) ok "the usd estimate is 5.00 — 10.00 over the 2 tickets that were actually priced" ;;
  *"2.00"*) bad "0162 AC3 — the estimate is 2.00: the unpriced block was counted as a zero over 5 tickets" ;;
  *) bad "0162 AC3 — expected a 5.00 usd estimate; got: $(printf '%s' "$AC3_OUT" | tr '\n' ' ' | cut -c1-240)" ;;
esac

# --- 0166 — tail cost is recorded apart, counted once, and never overstated in a label ----------
#
# `estimate` adds retro and queue from MEASUREMENT.md on top of the ledger's per-ticket mean, but
# `record` summed EVERY session in the run log into that mean, tail included -- so a sprint that ran
# a tail paid for it twice in the next estimate, and the arithmetic stayed plausible throughout.
echo "0166 AC1 — record splits tail sessions out of the usd and tokens actuals"

# Four sessions of known, distinct usage. Priced at the Opus 5 rates: in 5.00, out 25.00 per million.
#   develop in 200,000 -> 1.00  out 400,000 -> 10.00  = 11.00, context 200,000
#   verify  in 100,000 -> 0.50  out 240,000 ->  6.00  =  6.50, context 100,000
#   retro   in  40,000 -> 0.20  out  80,000 ->  2.00  =  2.20, context  40,000
#   queue   in  20,000 -> 0.10  out  40,000 ->  1.00  =  1.10, context  20,000
# core = 17.50 over 300,000 | tail = 3.30 over 60,000. Today's script records 20.80 over 360,000.
SID_RET="dddddddd-0000-0000-0000-000000000000"
SID_QUE="eeeeeeee-0000-0000-0000-000000000000"
TAILLOG="$FIX/r-tail.jsonl"
cat > "$TAILLOG" <<JSON
{"ts":"2026-09-07T09:00:00Z","run":"r-tail","event":"run_started"}
{"ts":"2026-09-07T09:01:00Z","run":"r-tail","event":"scope_confirmed","tickets":["0201","0202"]}
{"ts":"2026-09-07T09:02:00Z","run":"r-tail","event":"dispatch","stage":"develop","session_id":"$SID_DEV","tickets":["0201","0202"]}
{"ts":"2026-09-07T10:00:00Z","run":"r-tail","event":"outcome","stage":"develop","session_id":"$SID_DEV","tickets":[{"id":"0201"},{"id":"0202"}]}
{"ts":"2026-09-07T10:05:00Z","run":"r-tail","event":"dispatch","stage":"verify","session_id":"$SID_VER","tickets":["0201","0202"]}
{"ts":"2026-09-07T11:00:00Z","run":"r-tail","event":"outcome","stage":"verify","session_id":"$SID_VER","tickets":[{"id":"0201"},{"id":"0202"}]}
{"ts":"2026-09-07T11:05:00Z","run":"r-tail","event":"dispatch","stage":"retro","session_id":"$SID_RET","tickets":[]}
{"ts":"2026-09-07T11:30:00Z","run":"r-tail","event":"outcome","stage":"retro","session_id":"$SID_RET","tickets":[]}
{"ts":"2026-09-07T11:35:00Z","run":"r-tail","event":"dispatch","stage":"queue","session_id":"$SID_QUE","tickets":[]}
{"ts":"2026-09-07T12:00:00Z","run":"r-tail","event":"outcome","stage":"queue","session_id":"$SID_QUE","tickets":[]}
{"ts":"2026-09-07T12:05:00Z","run":"r-tail","event":"sprint_ended"}
JSON

mkdir -p "$FIX/store-tail"
mk_priced() { # <session-id> <skill> <input-tokens> <output-tokens>
  printf '{"type":"user","timestamp":"2026-09-07T09:02:00.000Z","message":{"role":"user","content":"<command-name>/ai-building-tools:%s</command-name>"}}\n' "$2"
  printf '{"type":"assistant","timestamp":"2026-09-07T09:03:00.000Z","message":{"id":"msg_tail_%s","model":"claude-opus-5","content":[{"type":"text","text":"SENTINELPROSE"}],"usage":{"input_tokens":%s,"cache_read_input_tokens":0,"cache_creation_input_tokens":0,"output_tokens":%s}}}\n' "$2" "$3" "$4"
}
mk_priced "$SID_DEV" develop 200000 400000 > "$FIX/store-tail/$SID_DEV.jsonl"
mk_priced "$SID_VER" verify  100000 240000 > "$FIX/store-tail/$SID_VER.jsonl"
mk_priced "$SID_RET" retro    40000  80000 > "$FIX/store-tail/$SID_RET.jsonl"
mk_priced "$SID_QUE" queue    20000  40000 > "$FIX/store-tail/$SID_QUE.jsonl"

TAIL_LEDGER="$FIX/tail-ledger.md"
cp "$EMPTY" "$TAIL_LEDGER"
TAIL_REC="$("$TOOL" record --ledger "$TAIL_LEDGER" --run "$TAILLOG" --transcripts "$FIX/store-tail" \
       --measurement "$MEAS" --config "$CONF" --estimate-tickets 2 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
       --estimate-tokens 1200000 --estimate-usd 20.00 \
       --estimate-source "$EST_SOURCE" 2>&1 || true)"
cell_of() { # <figure> — the Actual column of that row
  grep -E "^\|[[:space:]]*$1[[:space:]]*\|" "$TAIL_LEDGER" \
    | awk -F'|' '{gsub(/^[ \t]+|[ \t]+$/,"",$4); print $4}'
}
case "$(cell_of usd)" in
  "17.50") ok "the usd actual is 17.50 — develop plus verify, without the tail" ;;
  "20.80") bad "0166 AC1 — the usd actual is 20.80: the retro and queue sessions are still summed into it, and the next estimate pays for them twice" ;;
  *) bad "0166 AC1 — expected a usd actual of 17.50; got '$(cell_of usd)'. record said: $(printf '%s' "$TAIL_REC" | tr '\n' ' ' | cut -c1-200)" ;;
esac
case "$(cell_of tail_usd)" in
  "3.30") ok "and tail_usd is 3.30 — the retro and queue sessions, recorded apart" ;;
  "") bad "0166 AC1/FR1 — there is no tail_usd row at all" ;;
  *) bad "0166 AC1 — expected a tail_usd of 3.30; got '$(cell_of tail_usd)'" ;;
esac
case "$(cell_of tokens)" in
  "300000") ok "the tokens actual is 300,000 — core context only" ;;
  *) bad "0166 AC1 — expected a tokens actual of 300000; got '$(cell_of tokens)'" ;;
esac
case "$(cell_of tail_tokens)" in
  "60000") ok "and tail_tokens is 60,000" ;;
  *) bad "0166 AC1/FR1 — expected a tail_tokens of 60000; got '$(cell_of tail_tokens)'" ;;
esac

echo "0166 AC2 — the estimate's per-ticket mean is read over usd alone, never usd + tail_usd"
SPLIT_LEDGER="$FIX/split-ledger.md"
cat > "$SPLIT_LEDGER" <<'MD'
# Sprint ledger

## sprint r-split -- ended 2026-09-08T00:00:00Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 2 | 2 | fixture |
| usd | 9.00 | 10.00 | fixture |
| tail_usd | 0.00 | 6.00 | fixture |
MD
usd_of() { printf '%s\n' "$1" | awk '$1=="ESTIMATE" && $2=="usd" {print $3}'; }
# The tail means come from the real MEASUREMENT.md, so they are READ from the tool rather than
# hardcoded: --tickets 0 prices the tail and nothing else, which is exactly the T in 5.00 + T.
TAIL_ONLY="$(usd_of "$("$TOOL" estimate --ledger "$EMPTY" --measurement "$MEAS" --config "$CONF" \
             --tickets 0 --develop-gates 0 --verify-sessions 0 --retro --queue 2>&1 || true)")"
SPLIT_EST="$(usd_of "$("$TOOL" estimate --ledger "$SPLIT_LEDGER" --measurement "$MEAS" --config "$CONF" \
             --tickets 1 --develop-gates 1 --verify-sessions 1 --retro --queue 2>&1 || true)")"
WANT="$(awk -v t="$TAIL_ONLY" 'BEGIN{printf "%.2f", 5.00 + t}')"
WRONG="$(awk -v t="$TAIL_ONLY" 'BEGIN{printf "%.2f", 8.00 + t}')"
if [ -n "$TAIL_ONLY" ] && [ "$SPLIT_EST" = "$WANT" ]; then
  ok "the usd estimate is $WANT — 10.00 over 2 tickets, plus the tail priced once"
elif [ "$SPLIT_EST" = "$WRONG" ]; then
  bad "0166 AC2 — the estimate is $WRONG: tail_usd was folded into the per-ticket mean and then the tail was added again"
else
  bad "0166 AC2 — expected a usd estimate of $WANT (tail-only $TAIL_ONLY); got '$SPLIT_EST'"
fi

echo "0166 AC3/AC4 — the source label counts only the blocks the means used"
LABEL_LEDGER="$FIX/label-ledger.md"
cat > "$LABEL_LEDGER" <<'MD'
# Sprint ledger

## sprint r-used -- ended 2026-09-09T00:00:00Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 2 | 2 | fixture |
| usd | 9.00 | 10.00 | fixture |

## sprint r-noticket -- ended 2026-09-10T00:00:00Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 2 | not measured | fixture |
| usd | 9.00 | 40.00 | fixture |
MD
LABEL_OUT="$("$TOOL" estimate --ledger "$LABEL_LEDGER" --measurement "$MEAS" --config "$CONF" \
             --tickets 1 --develop-gates 1 --verify-sessions 1 2>&1 || true)"
case "$LABEL_OUT" in
  *"1 recorded sprint(s) over 2 ticket(s)"*)
    ok "AC3 — the label names the 1 sprint the mean was actually computed over" ;;
  *"2 recorded sprint(s)"*)
    bad "0166 AC3 — the label still says '2 recorded sprint(s)': it counts a block the means excluded for having no ticket count" ;;
  *) bad "0166 AC3 — expected '1 recorded sprint(s) over 2 ticket(s)'; got: $(printf '%s' "$LABEL_OUT" | tr '\n' ' ' | cut -c1-240)" ;;
esac
case "$LABEL_OUT" in
  *excluded*) ok "and says a block was excluded, so the missing history is visible rather than silent" ;;
  *) bad "0166 AC3/FR4 — the label names no excluded block: $(printf '%s' "$LABEL_OUT" | tr '\n' ' ' | cut -c1-240)" ;;
esac
# AC4 — both used blocks above predate the tail split (neither carries a tail_* figure), so the
# label has to say so: a mean over pre-split blocks still double-counts whatever tail they ran.
case "$LABEL_OUT" in
  *"1 predate the tail split"*)
    ok "AC4 — and names the 1 used block recorded before the tail split" ;;
  *) bad "0166 AC4 — the label has no 'N predate the tail split' clause: $(printf '%s' "$LABEL_OUT" | tr '\n' ' ' | cut -c1-240)" ;;
esac
# FR3 — the pre-split block still CONTRIBUTES; labelling it is not dropping it.
case "$LABEL_OUT" in
  *"ESTIMATE  usd"*"LEDGER.md"*) ok "FR3 — and the pre-split block still feeds the mean rather than being discarded" ;;
  *) bad "0166 FR3 — the usd estimate no longer cites LEDGER.md, so the pre-split block was dropped instead of labelled: $(printf '%s' "$LABEL_OUT" | tr '\n' ' ' | cut -c1-240)" ;;
esac

echo "0166 FR5 — a retro that stops being priced reds on its own"
# 0152's guards compared retro+queue against retro alone, so a missing retro cancelled on both
# sides and `tail = []` passed 106 of 106. This compares --retro against NO tail flag, per figure,
# which nothing can cancel.
NOTAIL_OUT="$("$TOOL" estimate --ledger "$EMPTY" --measurement "$MEAS" --config "$CONF" \
              --tickets 2 --develop-gates 1 --verify-sessions 1 2>&1 || true)"
RETRO_OUT="$("$TOOL" estimate --ledger "$EMPTY" --measurement "$MEAS" --config "$CONF" \
             --tickets 2 --develop-gates 1 --verify-sessions 1 --retro 2>&1 || true)"
for fig in tokens usd; do
  n="$(printf '%s\n' "$NOTAIL_OUT" | awk -v f="$fig" '$1=="ESTIMATE" && $2==f {print $3}')"
  r="$(printf '%s\n' "$RETRO_OUT"  | awk -v f="$fig" '$1=="ESTIMATE" && $2==f {print $3}')"
  if [ -z "$n" ] || [ -z "$r" ]; then
    bad "0166 FR5 — no $fig estimate to compare (with-retro '$r', without '$n')"
  elif awk -v a="$r" -v b="$n" 'BEGIN{exit !(a > b)}'; then
    ok "--retro raises the $fig estimate ($n -> $r), so a retro that stops being priced reds here"
  else
    bad "0166 FR5 — --retro did not raise the $fig estimate ($n -> $r); the retro session is not being priced at all"
  fi
done

# --- 0173 — a stage's self-reported session id never books a gate -------------------------------
#
# The supervisor pre-assigns --session-id at dispatch precisely so the transcript path is a
# dispatch-time fact, but a stage's outcome object can come back naming a DIFFERENT id, for which
# no transcript exists. `record` keyed its harvest off both, so run-20260920T222013Z got two GATE
# lines for one gate: the real one at USD 15.21 and a phantom at USD 0.00. The phantom over-counts
# sessions, which is the direction that corrupts a per-session mean.
echo "0173 AC1/AC2/AC3 — a mismatched outcome id books no second gate"
SID_PHANTOM="ffffffff-0000-0000-0000-000000000000"
MISLOG="$FIX/r-mismatch.jsonl"
cat > "$MISLOG" <<JSON
{"ts":"2026-09-20T09:00:00Z","run":"r-mismatch","event":"run_started"}
{"ts":"2026-09-20T09:01:00Z","run":"r-mismatch","event":"scope_confirmed","tickets":["0301","0302"]}
{"ts":"2026-09-20T09:02:00Z","run":"r-mismatch","event":"dispatch","stage":"develop","session_id":"$SID_DEV","tickets":["0301","0302"]}
{"ts":"2026-09-20T10:00:00Z","run":"r-mismatch","event":"outcome","stage":"develop","session_id":"$SID_PHANTOM","tickets":[{"id":"0301"},{"id":"0302"}]}
{"ts":"2026-09-20T10:05:00Z","run":"r-mismatch","event":"sprint_ended"}
JSON
# Only the DISPATCHED session has a transcript. The phantom id has none, which is the whole point:
# harvesting it yields USD 0.00 with no turns to say so.
mkdir -p "$FIX/store-mismatch"
mk_priced "$SID_DEV" develop 200000 400000 > "$FIX/store-mismatch/$SID_DEV.jsonl"

MIS_LEDGER="$FIX/mismatch-ledger.md"
cp "$EMPTY" "$MIS_LEDGER"
MIS_OUT="$("$TOOL" record --ledger "$MIS_LEDGER" --run "$MISLOG" --transcripts "$FIX/store-mismatch" \
       --measurement "$MEAS" --config "$CONF" --estimate-tickets 2 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
       --estimate-tokens 1200000 --estimate-usd 20.00 \
       --estimate-source "$EST_SOURCE" 2>&1 || true)"
GATES="$(grep -c '^GATE develop' "$MIS_LEDGER" || true)"
case "$GATES" in
  1) ok "AC1 — exactly one GATE line for the one gate that was dispatched" ;;
  2) bad "0173 AC1 — 2 GATE lines for one gate: the outcome's self-reported id booked a phantom beside the dispatched session" ;;
  *) bad "0173 AC1 — expected 1 GATE develop line, found $GATES; record said: $(printf '%s' "$MIS_OUT" | tr '\n' ' ' | cut -c1-200)" ;;
esac
# AC3 — and the one that exists is the REAL one, not the phantom harvested to nothing.
if grep -q '^GATE develop.*observed USD 0\.00' "$MIS_LEDGER"; then
  bad "0173 AC3 — a GATE line was booked at observed USD 0.00 for a session with no transcript: $(grep '^GATE develop' "$MIS_LEDGER" | tr '\n' ' ' | cut -c1-200)"
else
  ok "AC3 — no gate is booked at USD 0.00 for a session id with no turns in the store"
fi
# AC2 — the mismatch is REPORTED, by both ids. Silence here is the failure mode: a dropped phantom
# and a phantom that never existed look identical, and the dispatch/outcome disagreement is a real
# fact about the run that someone has to be able to see.
MIS_LINE="$(grep '^MISMATCH' "$MIS_LEDGER" || true)"
if [ -z "$MIS_LINE" ]; then
  bad "0173 AC2 — no MISMATCH line: the outcome named a session the dispatch did not, and the ledger says nothing about it"
else
  # Each id checked on its own: which one is printed first is a presentation choice, and a guard
  # that pins the order fails a correct line for saying the same thing the other way round.
  if printf '%s' "$MIS_LINE" | grep -qF "$(printf '%s' "$SID_DEV" | cut -c1-8)" \
     && printf '%s' "$MIS_LINE" | grep -qF "$(printf '%s' "$SID_PHANTOM" | cut -c1-8)"; then
    ok "AC2 — the mismatch is reported naming both the dispatched and the returned id"
  else
    bad "0173 AC2 — the MISMATCH line does not name both ids: $MIS_LINE"
  fi
fi
# The agreeing case must stay silent, or every run grows a MISMATCH line and the signal is worthless.
if grep -q '^MISMATCH' "$TAIL_LEDGER"; then
  bad "0173 FR2 — a run whose ids all agree still reports a mismatch: $(grep '^MISMATCH' "$TAIL_LEDGER" | head -1)"
else
  ok "and a run whose dispatch and outcome ids agree reports no mismatch at all"
fi

# 0179 superseded 0173's Documentation NFR, which asserted the schema called the echoed id "not
# authoritative". The schema no longer carries the field at all: a stage was never given an id to
# echo, so it composed one. The ledger's own behaviour above is unchanged and still reads dispatches.
echo "0179 AC1 — the outcome schema asks a stage for no session_id"
if python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); sys.exit(0 if "session_id" not in d["required"] and "session_id" not in d["properties"] and d.get("additionalProperties") is False else 1)' "$ROOT/skills/sprint/outcome.schema.json" 2>/dev/null; then
  ok "outcome.schema.json carries no session_id, so the ledger's ids can only come from dispatch events"
else
  bad "0179 AC1 — outcome.schema.json still asks a stage for session_id (or no longer pins additionalProperties); a stage with no id to report composes one"
fi

# --- 0186 — a session with no priced turn still gets a row ------------------------------------
#
# 0162's UNPRICED line counted the turns, but a session whose EVERY turn ran on an unlisted model
# was dropped from the harvest entirely: run-20260922T031109Z's queue sweep ran all 42 turns on a
# model RATES did not list, and the harvest printed "HARVEST of 4 sessions" from five transcripts.
echo "0186 AC1 — a run of two transcripts, one wholly unpriced, harvests as two sessions"
mkdir -p "$FIX/store-0186"
mk_session  "$SID_DEV" develop 400000 > "$FIX/store-0186/$SID_DEV.jsonl"
mk_unpriced "$SID_VER" verify  240000 > "$FIX/store-0186/$SID_VER.jsonl"
H186="$("$HARVEST" "$FIX/store-0186" --sessions 2>&1 || true)"
H186_HEAD="$(printf '%s\n' "$H186" | head -1)"
case "$H186_HEAD" in
  "HARVEST of 2 sessions"*) ok "the header reads HARVEST of 2 sessions" ;;
  *) bad "0186 AC1 — two transcripts read, header is: $H186_HEAD" ;;
esac
H186_DEV="$(printf '%s\n' "$H186" | grep '^aaaaaaaa ' || true)"
H186_VER="$(printf '%s\n' "$H186" | grep '^bbbbbbbb ' || true)"
if [ -n "$H186_DEV" ] && [ -n "$H186_VER" ]; then
  ok "and prints a session row for each transcript"
else
  bad "0186 AC1 — a session row is missing; priced: '$H186_DEV', unpriced: '$H186_VER'"
fi

echo "0186 AC2 — the unpriced session's row carries its unpriced turn count and no dollar figure"
case "$H186_VER" in
  *"unpriced turns: 1"*) ok "the unpriced session's row carries 'unpriced turns: 1'" ;;
  *) bad "0186 AC2 — the unpriced session's row does not carry its unpriced turn count: $H186_VER" ;;
esac
# A dollar figure is any number with two decimals; the token columns are integers, so this cannot
# be satisfied by a row that merely has numbers in it. USD 0.00 is the case it exists to catch.
if [ -z "$H186_VER" ]; then
  bad "0186 AC2 — there is no unpriced session row to be free of a dollar figure"
elif printf '%s' "$H186_VER" | grep -qE '[0-9]+\.[0-9]{2}'; then
  bad "0186 AC2 — the unpriced session's row carries a dollar figure: $H186_VER"
else
  ok "and carries no dollar figure"
fi
case "$H186_HEAD" in
  *claude-no-such-model-0*) ok "the header names the unlisted model id" ;;
  *) bad "0186 AC2 — the header does not name the unlisted model id: $H186_HEAD" ;;
esac
# The privacy guard's character set (tests/measurement.test.sh) holds for the new header and row.
if printf '%s\n' "$H186" | grep -vq '^[A-Za-z0-9 .,$%|:/-]*$'; then
  bad "0186 privacy — a line leaves the aggregate-figures character set: $(printf '%s\n' "$H186" | grep -v '^[A-Za-z0-9 .,$%|:/-]*$' | head -1)"
else
  ok "and every line stays inside the aggregate-figures character set"
fi

# The model id is transcript input printed into a public output: one not shaped like a model id is
# replaced by a placeholder rather than echoed, so prose cannot ride out through the header.
mkdir -p "$FIX/store-0186-shape"
mk_unpriced "$SID_VER" verify 240000 | sed 's/claude-no-such-model-0/SENTINELPROSE says hi/' \
  > "$FIX/store-0186-shape/$SID_VER.jsonl"
H186_SHAPE="$("$HARVEST" "$FIX/store-0186-shape" 2>&1 | head -1)"
case "$H186_SHAPE" in
  *SENTINELPROSE*) bad "0186 privacy — an unshaped model id was echoed into the header: $H186_SHAPE" ;;
  *unrecognised-model-id*) ok "an unshaped model id is named by a placeholder, never echoed" ;;
  *) bad "0186 privacy — an unshaped model id is not named at all: $H186_SHAPE" ;;
esac

echo "0186 AC3 — an all-priced harvest is byte-for-byte what it was before 0186"
# Golden output of the pre-0186 script over the FR3 store above, captured at e830d00. The RATES
# line alone was re-captured by 0192, whose AC8 derives it from the table, and again by 0254, which
# added claude-sonnet-5-5 and the two claude-haiku-5-5 tiers to that table; every other line is
# the e830d00 capture unchanged, and that is what this case still proves.
cat > "$FIX/golden-0186.txt" <<'GOLDEN'
HARVEST of 3 sessions
RANGE 2026-09-06 to 2026-09-06
RATES per million: claude-opus-5-6 in 4.00 out 20.00 cache read 0.20, claude-opus-5-5 in 4.00 out 20.00 cache read 0.20, claude-opus-5 in 5.00 out 25.00 cache read 0.50, claude-opus-4-8 in 5.00 out 25.00 cache read 0.50, claude-opus-4-7 in 5.00 out 25.00 cache read 0.50, claude-opus-4-6 in 5.00 out 25.00 cache read 0.50, claude-sonnet-5-5 in 2.00 out 10.00 cache read 0.10, claude-sonnet-5 in 2.00 out 10.00 cache read 0.20, claude-sonnet-4-6 in 3.00 out 15.00 cache read 0.30, claude-haiku-5-5 in 0.10 out 0.50 cache read 0.01 up to 100000 prompt tokens, claude-haiku-5-5 in 0.50 out 2.50 cache read 0.05 above 100000 prompt tokens, claude-haiku-4-5 in 1.00 out 5.00 cache read 0.10, cache write 1.25x in at 5m and 2.0x at 1h

SKILL     | SESSNS |   TURNS |   COST USD | USD/TURN |  CONTEXT TOK |   CTX/TURN
queue     |      1 |       1 |      20.00 |  20.0000 |            0 |          0
develop   |      1 |       1 |      10.00 |  10.0000 |            0 |          0
verify    |      1 |       1 |       6.00 |   6.0000 |            0 |          0
TOTAL     |      3 |       3 |      36.00 |  12.0000 |            0 |          0

SKILL     |     READ TOK |    WRITE TOK |   OUTPUT TOK | READ PCT |  OUT PCT
queue     |            0 |            0 |       800000 |     0.0% |   100.0%
develop   |            0 |            0 |       400000 |     0.0% |   100.0%
verify    |            0 |            0 |       240000 |     0.0% |   100.0%
TOTAL     |            0 |            0 |      1440000 |     0.0% |   100.0%

SESSION   | SESSNS |   TURNS |   COST USD | USD/TURN |  CONTEXT TOK |   CTX/TURN
cccccccc  |      1 |       1 |      20.00 |  20.0000 |            0 |          0 | queue
aaaaaaaa  |      1 |       1 |      10.00 |  10.0000 |            0 |          0 | develop
bbbbbbbb  |      1 |       1 |       6.00 |   6.0000 |            0 |          0 | verify
GOLDEN
if "$HARVEST" "$FIX/store" --sessions 2>&1 | diff -q - "$FIX/golden-0186.txt" >/dev/null; then
  ok "the all-priced output matches the pre-0186 golden exactly"
else
  bad "0186 AC3 — the all-priced output changed: $("$HARVEST" "$FIX/store" --sessions 2>&1 | diff - "$FIX/golden-0186.txt" | head -4 | tr '\n' ' ')"
fi

# --- 0041 AC16 -- the block carries the per-window table, the closed tickets and cost per ticket --
echo "0041 AC16 -- record writes one row per window, the closed tickets, totals, averages and cost per ticket"
W41="$FIX/w41"; mkdir -p "$W41/store"
SW1="aaaaaaa1-0000-0000-0000-000000000000"; SW2="bbbbbbb2-0000-0000-0000-000000000000"
cat > "$W41/run.jsonl" <<JSON
{"ts":"2026-09-20T09:00:00Z","run":"r-w41","event":"scope_confirmed","tickets":["0101","0102"]}
{"ts":"2026-09-20T09:01:00Z","run":"r-w41","event":"dispatch","stage":"develop","session_id":"$SW1","tickets":["0101","0102"]}
{"ts":"2026-09-20T09:40:00Z","run":"r-w41","event":"outcome","stage":"develop","session_id":"$SW1","tickets":[{"id":"0101","verdict":"built","next":"verify","status":"ready"},{"id":"0102","verdict":"built","next":"verify","status":"ready"}]}
{"ts":"2026-09-20T09:41:00Z","run":"r-w41","event":"dispatch","stage":"verify","session_id":"$SW2","tickets":["0101","0102"]}
{"ts":"2026-09-20T10:00:00Z","run":"r-w41","event":"outcome","stage":"verify","session_id":"$SW2","tickets":[{"id":"0101","verdict":"pass","next":"done","status":"done"},{"id":"0102","verdict":"fail","next":"develop","status":"ready"}]}
{"ts":"2026-09-20T10:01:00Z","run":"r-w41","event":"sprint_ended"}
JSON
w41_session() { # <skill> <first-stamp> <last-stamp> <output tokens per turn>
  printf '{"type":"user","timestamp":"%s","message":{"role":"user","content":"<command-name>/ai-building-tools:%s</command-name>"}}\n' "$2" "$1"
  printf '{"type":"assistant","timestamp":"%s","message":{"id":"msg_w41_%s_1","model":"claude-opus-5","content":[{"type":"text","text":"SENTINELPROSE"}],"usage":%s}}\n' "$2" "$1" "$(u "$4")"
  printf '{"type":"assistant","timestamp":"%s","message":{"id":"msg_w41_%s_2","model":"claude-opus-5","content":[{"type":"text","text":"SENTINELPROSE"}],"usage":%s}}\n' "$3" "$1" "$(u "$4")"
}
w41_session develop 2026-09-20T09:02:00.000Z 2026-09-20T09:32:00.000Z 200000 > "$W41/store/$SW1.jsonl"
w41_session verify  2026-09-20T09:42:00.000Z 2026-09-20T09:54:00.000Z 120000 > "$W41/store/$SW2.jsonl"
cp "$EMPTY" "$W41/ledger.md"
"$TOOL" record --ledger "$W41/ledger.md" --run "$W41/run.jsonl" --transcripts "$W41/store" \
  --measurement "$MEAS" --config "$CONF" --estimate-tickets 2 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
  --estimate-tokens 1 --estimate-usd 1.00 --estimate-source "$EST_SOURCE" >/dev/null 2>&1 || true
W41B="$(awk '/^## sprint /{s=1} s' "$W41/ledger.md")"
for want in '| aaaaaaa1 | develop | 30.0 | 0 | 10.00 |' '| bbbbbbb2 | verify | 12.0 | 0 | 6.00 |' \
            '| total | 2 window(s) | 42.0 | 0 | 16.00 |' '| average | per window | 21.0 | 0 | 8.00 |'; do
  case "$W41B" in
    *"$want"*) ok "the block holds: $want" ;;
    *) bad "0041 AC16 -- the block does not hold: $want" ;;
  esac
done
case "$W41B" in
  *"CLOSED 0101 ("*) ok "the closed-ticket list names 0101, the ticket the verify outcome closed" ;;
  *) bad "0041 AC16 -- no 'CLOSED 0101' line: $(printf '%s' "$W41B" | grep CLOSED || echo none)" ;;
esac
case "$W41B" in
  *"CLOSED 0101 0102"*) bad "0041 AC16 -- 0102 failed verify and is listed as closed" ;;
  *) ok "and not 0102, which failed verify" ;;
esac
# The pair is read from MEASUREMENT.md at test time too, so this case holds no second copy of it.
PAIR="$(awk '/^### Cost per closed ticket/ { s = 1; next } /^### / { s = 0 } s' "$MEAS" | grep -oE '\$[0-9.]+ per closed ticket' | head -2 | grep -oE '[0-9.]+' | tr '\n' ' ')"
ASAT="$(awk '/^### Cost per closed ticket/ { s = 1; next } /^### / { s = 0 } s' "$MEAS" | grep -oE 'as at [0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1)"
WR="$(printf '%s' "$PAIR" | cut -d' ' -f1)"; DV="$(printf '%s' "$PAIR" | cut -d' ' -f2)"
case "$W41B" in
  *"PER_TICKET whole-run USD 16.00, develop-and-verify USD 16.00 over 1 closed ticket(s), beside MEASUREMENT.md whole-run USD $WR, develop-and-verify USD $DV $ASAT"*)
    ok "cost per closed ticket sits beside MEASUREMENT.md's pair with its as-at stamp" ;;
  *) bad "0041 AC16 -- no PER_TICKET line beside the pair ($WR, $DV, $ASAT): $(printf '%s' "$W41B" | grep PER_TICKET || echo none)" ;;
esac
if printf '%s\n' "$W41B" | grep -vn '^[A-Za-z0-9 .,%|:@/_#()=-]*$' | grep -q .; then
  bad "0041 AC16 -- a new ledger line leaves the aggregate character set: $(printf '%s\n' "$W41B" | grep -vn '^[A-Za-z0-9 .,%|:@/_#()=-]*$' | head -1)"
else
  ok "every line of the block stays within the aggregate character set"
fi
case "$W41B" in *SENTINELPROSE*) bad "0041 AC16 -- message text reached the ledger" ;; *) ok "and no message text reached it" ;; esac

# --- 0041 AC1 -- each closed ticket carries its ID, its title and the verdict that closed it -----
# The verdict is the closing outcome's own ticket entry; the title is DONE.md's row beside the
# ledger, never a session's. A title the block's character set cannot hold, and a ticket with no
# DONE.md row, are each labelled rather than dropped (FR7).
echo "0041 AC1 -- the closed-ticket list carries ID, title and closing verdict"
w41_record() { # <DONE.md content, or empty for none> [run log, default the AC16 one]
  rm -f "$W41/DONE.md"; [ -n "$1" ] && printf '%s\n' "$1" > "$W41/DONE.md"
  cp "$EMPTY" "$W41/ledger.md"
  "$TOOL" record --ledger "$W41/ledger.md" --run "${2:-$W41/run.jsonl}" --transcripts "$W41/store" \
    --measurement "$MEAS" --config "$CONF" --estimate-tickets 2 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
    --estimate-tokens 1 --estimate-usd 1.00 --estimate-source "$EST_SOURCE" >/dev/null 2>&1 || true
  awk '/^## sprint /{s=1} s' "$W41/ledger.md"
}
DONE_HEAD='| ID | Title | Type | QA | Closed | Item |
|------|-------|------|----|--------|------|'
A1B="$(w41_record "$DONE_HEAD
| 0102 | Fixture title the verify outcome did not close | bug | unit | 2026-09-20 | x |
| 0101 | Fixture title for the closed ticket | bug | unit | 2026-09-20 | x |")"
case "$A1B" in
  *"TICKET 0101 verdict pass title Fixture title for the closed ticket (run.jsonl outcome events, DONE.md @ "*)
    ok "0101 is listed with its ID, its DONE.md title and the verdict that closed it" ;;
  *) bad "0041 AC1 -- no ID, title and verdict line for 0101: $(printf '%s' "$A1B" | grep -E '^(CLOSED|TICKET)' || echo none)" ;;
esac
case "$A1B" in
  *"TICKET 0102"*|*"did not close"*) bad "0041 AC1 -- 0102, which failed verify, is listed as closed" ;;
  *) ok "and 0102, which failed verify, is listed nowhere" ;;
esac
if printf '%s\n' "$A1B" | grep -vn '^[A-Za-z0-9 .,%|:@/_#()=-]*$' | grep -q .; then
  bad "0041 AC1 -- a title line leaves the aggregate character set: $(printf '%s\n' "$A1B" | grep -vn '^[A-Za-z0-9 .,%|:@/_#()=-]*$' | head -1)"
else
  ok "and the title line stays within the aggregate character set"
fi
A1Q="$(w41_record "$DONE_HEAD
| 0101 | Fixture title with a \`backtick\` the set cannot hold | bug | unit | 2026-09-20 | x |")"
case "$A1Q" in
  *"TICKET 0101 verdict pass title outside the ledger character set, read DONE.md ("*)
    ok "a title the character set cannot hold is labelled, and 0101 is still listed" ;;
  *) bad "0041 AC1 -- an out-of-set title is not labelled: $(printf '%s' "$A1Q" | grep -E '^(CLOSED|TICKET)' || echo none)" ;;
esac
case "$A1Q" in *backtick*) bad "0041 AC1 -- the out-of-set title reached the block" ;; *) ok "and the out-of-set title itself is not written" ;; esac
A1N="$(w41_record "")"
case "$A1N" in
  *"TICKET 0101 verdict pass title not on disk ("*) ok "a ticket with no DONE.md row is labelled, not dropped" ;;
  *) bad "0041 AC1 -- a ticket with no title on disk is not labelled: $(printf '%s' "$A1N" | grep -E '^(CLOSED|TICKET)' || echo none)" ;;
esac
# The verdict is the closing entry's own, whatever it says: a develop-closed ticket reads `closed`.
sed 's/"verdict":"pass"/"verdict":"closed"/' "$W41/run.jsonl" > "$W41/run-closed.jsonl"
A1C="$(w41_record "" "$W41/run-closed.jsonl")"
case "$A1C" in
  *"TICKET 0101 verdict closed title "*) ok "the verdict is the one the closing outcome carried, not a constant" ;;
  *) bad "0041 AC1 -- the closing verdict is not the outcome's own: $(printf '%s' "$A1C" | grep -E '^TICKET' || echo none)" ;;
esac
sed 's/"verdict":"pass",//' "$W41/run.jsonl" > "$W41/run-noverdict.jsonl"
A1V="$(w41_record "" "$W41/run-noverdict.jsonl")"
case "$A1V" in
  *"TICKET 0101 verdict not reported title "*) ok "a closing entry with no verdict is labelled, and 0101 is still listed" ;;
  *) bad "0041 AC1 -- a missing verdict is not labelled: $(printf '%s' "$A1V" | grep -E '^(CLOSED|TICKET)' || echo none)" ;;
esac

# --- 0041 AC1/AC5/AC16 -- EVERY closed ticket, not the first ----------------------------------
# Every fixture above closes exactly one ticket, so "every ticket that closed" could not be told
# from "the first" (verify 4c6e: `closed_pairs[:1]` stayed green), and cost per closed ticket
# equalled the total, so the division was unguarded too. Two tickets close here, each with a
# verdict of its own, and 0102 between them does not.
echo "0041 AC1 -- every ticket closed inside the boundary is listed, each with its own title and verdict"
mkdir -p "$W41/two"  # named run.jsonl, because the block cites the log by its file name
cat > "$W41/two/run.jsonl" <<JSON
{"ts":"2026-09-20T09:00:00Z","run":"r-w41","event":"scope_confirmed","tickets":["0101","0102","0103"]}
{"ts":"2026-09-20T09:01:00Z","run":"r-w41","event":"dispatch","stage":"develop","session_id":"$SW1","tickets":["0101","0102","0103"]}
{"ts":"2026-09-20T09:40:00Z","run":"r-w41","event":"outcome","stage":"develop","session_id":"$SW1","tickets":[{"id":"0101","verdict":"built","next":"verify","status":"ready"},{"id":"0102","verdict":"built","next":"verify","status":"ready"},{"id":"0103","verdict":"built","next":"verify","status":"ready"}]}
{"ts":"2026-09-20T09:41:00Z","run":"r-w41","event":"dispatch","stage":"verify","session_id":"$SW2","tickets":["0101","0102","0103"]}
{"ts":"2026-09-20T10:00:00Z","run":"r-w41","event":"outcome","stage":"verify","session_id":"$SW2","tickets":[{"id":"0101","verdict":"pass","next":"done","status":"done"},{"id":"0102","verdict":"fail","next":"develop","status":"ready"},{"id":"0103","verdict":"advisory","next":"done","status":"done"}]}
{"ts":"2026-09-20T10:01:00Z","run":"r-w41","event":"sprint_ended"}
JSON
A12="$(w41_record "$DONE_HEAD
| 0101 | Fixture title for the first closed ticket | bug | unit | 2026-09-20 | x |
| 0102 | Fixture title the verify outcome did not close | bug | unit | 2026-09-20 | x |
| 0103 | Fixture title for the second closed ticket | bug | unit | 2026-09-20 | x |" "$W41/two/run.jsonl")"
for want in 'TICKET 0101 verdict pass title Fixture title for the first closed ticket (run.jsonl outcome events, DONE.md @ ' \
            'TICKET 0103 verdict advisory title Fixture title for the second closed ticket (run.jsonl outcome events, DONE.md @ '; do
  case "$A12" in
    *"$want"*) ok "listed: ${want%% (*}" ;;
    *) bad "0041 AC1 -- not every closed ticket is listed with its own title and verdict, missing: ${want%% (*}: $(printf '%s' "$A12" | grep -E '^(CLOSED|TICKET)' || echo none)" ;;
  esac
done
if [ "$(printf '%s\n' "$A12" | grep -c '^TICKET ')" -eq 2 ]; then
  ok "exactly two TICKET lines, one per closed ticket"
else
  bad "0041 AC1 -- expected two TICKET lines: $(printf '%s' "$A12" | grep -E '^TICKET' || echo none)"
fi
case "$A12" in
  *"TICKET 0102"*|*"did not close"*) bad "0041 AC1 -- 0102, which failed verify, is listed between the closed two" ;;
  *) ok "and 0102, which failed verify, is listed nowhere" ;;
esac
echo "0041 AC16 -- the closed-ticket list holds both closed tickets"
case "$A12" in
  *"CLOSED 0101 0103 (run.jsonl outcome events @ "*) ok "CLOSED names 0101 and 0103, and not 0102" ;;
  *) bad "0041 AC16 -- the closed-ticket list is not 0101 0103: $(printf '%s' "$A12" | grep '^CLOSED' || echo none)" ;;
esac
echo "0041 AC5 -- cost per closed ticket divides by the closed count"
case "$A12" in
  *"PER_TICKET whole-run USD 8.00, develop-and-verify USD 8.00 over 2 closed ticket(s)"*) ok "USD 16.00 over two closed tickets reads 8.00 each" ;;
  *) bad "0041 AC5 -- cost per closed ticket is not the total over two: $(printf '%s' "$A12" | grep '^PER_TICKET' || echo none)" ;;
esac

# --- 0041 AC16 -- one window row per dispatched session id, each by its own id -----------------
# The ids are read from the fixture's dispatch events rather than listed here, so a fixture that
# grows a window grows the assertion with it; the count check keeps the fixture plural.
echo "0041 AC16 -- one per-window row for EACH dispatched session id"
W41IDS="$(grep '"event":"dispatch"' "$W41/run.jsonl" | grep -oE '"session_id":"[^"]*"' | cut -d'"' -f4 | cut -d- -f1 | sort -u)"
if [ "$(printf '%s\n' "$W41IDS" | grep -c .)" -ge 2 ]; then
  ok "the fixture dispatches $(printf '%s\n' "$W41IDS" | grep -c .) session ids"
else
  bad "0041 AC16 -- the fixture dispatches fewer than two session ids, so 'each' is untested"
fi
for sid in $W41IDS; do
  if [ "$(printf '%s\n' "$W41B" | grep -c "^| $sid | ")" -eq 1 ]; then
    ok "one window row for $sid"
  else
    bad "0041 AC16 -- no single window row for dispatched session $sid: $(printf '%s\n' "$W41B" | grep '^| [a-z0-9]* | ' || echo none)"
  fi
done

# --- 0041 AC8 -- the block names its boundary and how it was derived -----------------------------
# The boundary is the run: the heading carries its id and the run log's last stamp, and the
# closed-ticket line cites the run log those outcomes were read from.
echo "0041 AC8 -- the block names the run it counted over and the run log it derived that from"
case "$W41B" in
  *"## sprint r-w41 -- ended 2026-09-20T10:01:00Z"*) ok "the heading names the run and the run log's last stamp" ;;
  *) bad "0041 AC8 -- no '## sprint r-w41 -- ended 2026-09-20T10:01:00Z' heading: $(printf '%s\n' "$W41B" | grep '^## ' || echo none)" ;;
esac
if printf '%s\n' "$W41B" | grep -q '^CLOSED .*(run\.jsonl outcome events @ [0-9T:Z-]*)$'; then
  ok "the closed-ticket line cites run.jsonl, the source of the boundary"
else
  bad "0041 AC8 -- the closed-ticket line does not cite run.jsonl: $(printf '%s\n' "$W41B" | grep '^CLOSED' || echo none)"
fi

# --- 0192 AC6/AC7 — a claude-opus-5-5 turn is priced at its own published rate -------------------
#
# claude-opus-5-5 became the default model with no RATES entry, so a whole quantum-catan sprint
# (run-20261008T021734Z, 154 turns) recorded its actuals as unpriced. One turn carrying a million
# of each token kind makes every rate visible in the total, and the figures are chosen so the three
# plausible wrong answers differ: unpriced (no TOTAL cost, an UNPRICED line), 29.40 (cache read at
# the 0.1x every other model gets, rather than this model's 0.05x), 36.75 (claude-opus-5's rates).
echo "0192 AC6 — a claude-opus-5-5 turn prices at 4.00 in, 20.00 out, 0.05x cache read"
mk_model_turn() { # <model id>
  printf '{"type":"user","timestamp":"2026-10-08T09:02:00.000Z","message":{"role":"user","content":"<command-name>/ai-building-tools:develop</command-name>"}}\n'
  printf '{"type":"assistant","timestamp":"2026-10-08T09:03:00.000Z","message":{"id":"msg_0192","model":"%s","content":[{"type":"text","text":"SENTINELPROSE"}],"usage":{"input_tokens":1000000,"cache_read_input_tokens":1000000,"cache_creation_input_tokens":1000000,"output_tokens":1000000}}}\n' "$1"
}
mkdir -p "$FIX/store-0192" "$FIX/store-0192-dated"
mk_model_turn claude-opus-5-5 > "$FIX/store-0192/$SID_DEV.jsonl"
mk_model_turn claude-opus-5-5-20261001 > "$FIX/store-0192-dated/$SID_DEV.jsonl"
for store in store-0192 store-0192-dated; do
  H192="$("$HARVEST" "$FIX/$store" 2>&1 || true)"
  T192="$(printf '%s\n' "$H192" | grep '^TOTAL' || true)"
  case "$T192" in
    *" 29.20 |"*) ok "$store: the TOTAL row reads USD 29.20" ;;
    *) bad "0192 AC6/AC7 — $store: expected TOTAL USD 29.20 (29.40 = 0.1x cache read, 36.75 = opus 5 rates), got: ${T192:-no TOTAL row}" ;;
  esac
  case "$H192" in
    *UNPRICED*) bad "0192 AC6/AC7 — $store: the turn was counted unpriced: $(printf '%s\n' "$H192" | grep UNPRICED)" ;;
    *) ok "$store: and no UNPRICED line prints" ;;
  esac
done

# claude-opus-5-6 became the default model with no RATES entry in its turn, so run-20261226T133920Z
# (156 turns) recorded its actuals as unpriced. Its rates equal claude-opus-5-5's, so the same total
# is right, and 29.40 and 36.75 are the same two wrong answers.
echo "a claude-opus-5-6 turn prices at 4.00 in, 20.00 out, 0.05x cache read"
mkdir -p "$FIX/store-opus56"
mk_model_turn claude-opus-5-6 > "$FIX/store-opus56/$SID_DEV.jsonl"
H56="$("$HARVEST" "$FIX/store-opus56" 2>&1 || true)"
case "$(printf '%s\n' "$H56" | grep '^TOTAL' || true)" in
  *" 29.20 |"*) ok "claude-opus-5-6 totals USD 29.20 (4.00 + 20.00 + 0.20 + 5.00)" ;;
  *) bad "claude-opus-5-6: expected TOTAL USD 29.20, got: $(printf '%s\n' "$H56" | grep -E '^TOTAL|UNPRICED' | tr '\n' ' ')" ;;
esac
case "$H56" in
  *UNPRICED*) bad "claude-opus-5-6: the turn was counted unpriced" ;;
  *) ok "and no UNPRICED line prints" ;;
esac

# AC9 — moving the cache read into RATES leaves every other model where it was. 0186 AC3's golden
# cannot show this: its turns carry no cache-read tokens, so any cache-read rate passes it.
echo "0192 AC9 — the same turn on claude-opus-5 still prices at 0.1x cache read"
mkdir -p "$FIX/store-0192-opus5"
mk_model_turn claude-opus-5 > "$FIX/store-0192-opus5/$SID_DEV.jsonl"
T192_5="$("$HARVEST" "$FIX/store-0192-opus5" 2>&1 | grep '^TOTAL' || true)"
case "$T192_5" in
  *" 36.75 |"*) ok "claude-opus-5 totals USD 36.75 (5.00 + 25.00 + 0.50 + 6.25)" ;;
  *) bad "0192 AC9 — claude-opus-5 moved off 36.75: ${T192_5:-no TOTAL row}" ;;
esac

# AC8 — the header printed beside the table is DERIVED from it. It was a literal naming "opus 5",
# so a sprint run wholly on claude-opus-5-5 printed a rate for a model it never used beside a
# table that had no rate for the one it did. The keys are read from the script, not restated here.
echo "0192 AC8 — the RATES header names every RATES key and follows an edit to the table"
R192="$("$HARVEST" "$FIX/store" 2>&1 | grep '^RATES per million:' || true)"
R192_KEYS="$(awk '/^RATES = \{/ {s=1; next} s && /^\}/ {exit} s' "$HARVEST" | grep -oE '"claude-[a-z0-9-]+"' | tr -d '"')"
R192_MISSING=""
for key in $R192_KEYS; do
  case "$R192" in *"$key in "*) ;; *) R192_MISSING="$R192_MISSING $key" ;; esac
done
if [ -z "$R192_KEYS" ]; then
  bad "0192 AC8 — could not read any key out of RATES in $HARVEST"
elif [ -n "$R192_MISSING" ]; then
  bad "0192 AC8 — the RATES header omits:$R192_MISSING; header: ${R192:-none}"
else
  ok "the header names all $(printf '%s\n' "$R192_KEYS" | wc -l | tr -d ' ') RATES keys"
fi
case "$R192" in
  *"claude-opus-5-5 in 4.00 out 20.00 cache read 0.20"*) ok "and claude-opus-5-5 with its own three figures" ;;
  *) bad "0192 AC8 — the header does not carry claude-opus-5-5's figures: ${R192:-none}" ;;
esac
sed 's/"claude-opus-5-5":   (4.00,/"claude-opus-5-5":   (4.50,/' "$HARVEST" > "$FIX/harvest-0192.sh"
chmod +x "$FIX/harvest-0192.sh"
R192_EDIT="$("$FIX/harvest-0192.sh" "$FIX/store" 2>&1 | grep '^RATES per million:' || true)"
if cmp -s "$HARVEST" "$FIX/harvest-0192.sh"; then
  bad "0192 AC8 — the test's edit to RATES matched nothing, so it proves nothing"
else
  case "$R192_EDIT" in
    *"claude-opus-5-5 in 4.50 "*) ok "and an edit to a rate in RATES reaches the header" ;;
    *) bad "0192 AC8 — the header did not follow an edit to RATES: ${R192_EDIT:-none}" ;;
  esac
fi

# --- 0254 — claude-sonnet-5-5 and claude-haiku-5-5 are priced, Haiku 5.5 by its prompt size -------
#
# Every turn on either model was UNPRICED. Haiku 5.5 is the one model with two price tiers: a prompt
# (input + cache read + cache write) of 100,000 tokens or fewer, and one above. Each fixture is a
# single turn, so the TOTAL row's USD/TURN column (four places) IS that turn's price.
mk_usage_turn() { # <model id> <input> <cache read> <output>
  printf '{"type":"user","timestamp":"2026-11-29T09:02:00.000Z","message":{"role":"user","content":"<command-name>/ai-building-tools:develop</command-name>"}}\n'
  printf '{"type":"assistant","timestamp":"2026-11-29T09:03:00.000Z","message":{"id":"msg_0254","model":"%s","content":[{"type":"text","text":"SENTINELPROSE"}],"usage":{"input_tokens":%s,"cache_read_input_tokens":%s,"cache_creation_input_tokens":0,"output_tokens":%s}}}\n' "$1" "$2" "$3" "$4"
}
priced_254() { # <store name> <model id> <input> <cache read> <output> -> the TOTAL row, or the UNPRICED line
  mkdir -p "$FIX/$1"
  mk_usage_turn "$2" "$3" "$4" "$5" > "$FIX/$1/$SID_DEV.jsonl"
  "$HARVEST" "$FIX/$1" 2>&1 | grep -E '^TOTAL|UNPRICED' || true
}
expect_254() { # <label> <row> <wanted substring>
  case "$2" in
    *UNPRICED*) bad "0254 $1 — the turn was counted unpriced: $2" ;;
    *"$3"*) ok "$1" ;;
    *) bad "0254 $1 — wanted '$3' in the TOTAL row, got: ${2:-no TOTAL row}" ;;
  esac
}
# The exact price, past the four places any printed column carries: cost_of() itself, lifted out of
# the script's Python by its syntax tree (imports, UPPER-CASE constants and functions only, so none
# of the script's top-level run executes). AC4's 0.0500005 cannot be read off any printed column.
cost_254() { # <model id> <input> <cache read> <output>
  python3 - "$HARVEST" "$@" <<'PY'
import ast, sys
src = open(sys.argv[1]).read().split("<<'PY'\n", 1)[1].split("\nPY\n", 1)[0]
keep = [n for n in ast.parse(src).body
        if isinstance(n, (ast.Import, ast.ImportFrom, ast.FunctionDef))
        or (isinstance(n, ast.Assign) and all(isinstance(t, ast.Name) and t.id.isupper() for t in n.targets))]
ns = {}
exec(compile(ast.Module(body=keep, type_ignores=[]), "harvest-usage", "exec"), ns)
inp, read, out = (int(a) for a in sys.argv[3:6])
c = ns["cost_of"]({"input_tokens": inp, "cache_read_input_tokens": read, "output_tokens": out}, sys.argv[2])
print("unpriced" if c is None else "%.7f" % c[0])
PY
}

echo "0254 AC1 — a claude-sonnet-5-5 turn prices at 2.00 in, 10.00 out, 0.10 cache read"
# 12.20 is cache read at the 0.1x most models get; UNPRICED is the missing entry.
expect_254 "AC1: 1M each of input, output and cache read totals USD 12.10" \
  "$(priced_254 store-0254-s55 claude-sonnet-5-5 1000000 1000000 1000000)" " 12.10 |"

echo "0254 AC2/AC3/AC5/AC6 — a claude-haiku-5-5 turn is priced at the tier its prompt falls in"
expect_254 "AC2: 50,000 in and 10,000 out is the short tier, USD 0.0100" \
  "$(priced_254 store-0254-h-short claude-haiku-5-5 50000 0 10000)" " 0.0100 |"
expect_254 "AC3: 150,000 in and 10,000 out is the long tier, USD 0.1000" \
  "$(priced_254 store-0254-h-long claude-haiku-5-5 150000 0 10000)" " 0.1000 |"
# Short tier would be 0.0013 (1,000 x 0.10 + 120,000 x 0.01); long is 0.0065 (x 0.50, x 0.05).
expect_254 "AC5: 1,000 in plus 120,000 cache read is the long tier, USD 0.0065" \
  "$(priced_254 store-0254-h-read claude-haiku-5-5 1000 120000 0)" " 0.0065 |"
expect_254 "AC6: AC2's turn under claude-haiku-5-5-20261001 prices as AC2's, USD 0.0100" \
  "$(priced_254 store-0254-h-dated claude-haiku-5-5-20261001 50000 0 10000)" " 0.0100 |"

echo "0254 AC4 — the tier boundary: a prompt of exactly 100,000 is short, 100,001 is long"
C254_AT="$(cost_254 claude-haiku-5-5 100000 0 0)"
C254_OVER="$(cost_254 claude-haiku-5-5 100001 0 0)"
[ "$C254_AT" = "0.0100000" ] && ok "100,000 input tokens price at USD 0.0100" \
  || bad "0254 AC4 — 100,000 input tokens: wanted 0.0100000, got ${C254_AT:-nothing}"
[ "$C254_OVER" = "0.0500005" ] && ok "100,001 input tokens price at USD 0.0500005" \
  || bad "0254 AC4 — 100,001 input tokens: wanted 0.0500005, got ${C254_OVER:-nothing}"

echo "0254 AC7 — the RATES header names claude-sonnet-5-5 and both claude-haiku-5-5 tiers"
R254="$("$HARVEST" "$FIX/store" 2>&1 | grep '^RATES per million:' || true)"
for want in "claude-sonnet-5-5 in 2.00 out 10.00 cache read 0.10" \
            "claude-haiku-5-5 in 0.10 out 0.50 cache read 0.01 up to 100000 prompt tokens" \
            "claude-haiku-5-5 in 0.50 out 2.50 cache read 0.05 above 100000 prompt tokens"; do
  case "$R254" in
    *"$want"*) ok "the header carries: $want" ;;
    *) bad "0254 AC7 — the header lacks '$want': ${R254:-none}" ;;
  esac
done

# --- 0192 AC1 — a gate, ratio or design line over unpriced sessions never reads USD 0.00 ---------
# run-20260925T203345Z: the usd row said unpriced and every GATE, RATIO and DESIGN line beneath it
# said observed USD 0.00, so the block contradicted itself and the per-line figures read as free.
echo "0192 AC1 — wholly unpriced GATE, RATIO and DESIGN lines print unpriced, with the count"
SID_DES192="dddddddd-0192-0000-0000-000000000000"
RUN192="$FIX/r-0192.jsonl"
cat > "$RUN192" <<JSON
{"ts":"2026-10-08T09:00:00Z","run":"r-0192","event":"scope_confirmed","tickets":["0101","0102"]}
{"ts":"2026-10-08T09:01:00Z","run":"r-0192","event":"dispatch","stage":"design","session_id":"$SID_DES192","tickets":["0102"]}
{"ts":"2026-10-08T09:20:00Z","run":"r-0192","event":"outcome","stage":"design","session_id":"$SID_DES192","tickets":[{"id":"0102"}]}
{"ts":"2026-10-08T09:21:00Z","run":"r-0192","event":"dispatch","stage":"develop","session_id":"$SID_DEV","tickets":["0101"]}
{"ts":"2026-10-08T10:00:00Z","run":"r-0192","event":"outcome","stage":"develop","session_id":"$SID_DEV","tickets":[{"id":"0101"}]}
{"ts":"2026-10-08T10:01:00Z","run":"r-0192","event":"dispatch","stage":"verify","session_id":"$SID_VER","tickets":["0101"]}
{"ts":"2026-10-08T10:30:00Z","run":"r-0192","event":"outcome","stage":"verify","session_id":"$SID_VER","tickets":[{"id":"0101"}]}
{"ts":"2026-10-08T10:31:00Z","run":"r-0192","event":"sprint_ended"}
JSON
mkdir -p "$FIX/store-0192-up"
mk_unpriced "$SID_DEV"      develop 400000 > "$FIX/store-0192-up/$SID_DEV.jsonl"
mk_unpriced "$SID_VER"      verify  240000 > "$FIX/store-0192-up/$SID_VER.jsonl"
mk_unpriced "$SID_DES192"   design   40000 > "$FIX/store-0192-up/$SID_DES192.jsonl"
L192="$FIX/ledger-0192.md"
cp "$EMPTY" "$L192"
O192="$("$TOOL" record --ledger "$L192" --run "$RUN192" --transcripts "$FIX/store-0192-up" \
       --measurement "$MEAS" --config "$CONF" --estimate-tickets 2 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
       --estimate-tokens 1200000 --estimate-usd 20.00 --estimate-source "$EST_SOURCE" 2>&1 || true)"
for kind in '^GATE develop' '^RATIO ' '^  numerator' '^DESIGN 0102'; do
  line="$(grep "$kind" "$L192" || true)"
  case "$line" in
    "") bad "0192 AC1 — no line matching $kind was recorded; record said: $(printf '%s' "$O192" | tr '\n' ' ' | cut -c1-200)" ;;
    *"USD 0.00"*|*"= 0.00"*) bad "0192 AC1 — a wholly unpriced line reads as a measured zero: $line" ;;
    *"unpriced: 1 turn(s)"*) ok "$kind reads unpriced and names its 1 unpriced turn" ;;
    *) bad "0192 AC1 — $kind does not say it is unpriced with its count: $line" ;;
  esac
done

echo "0192 FR1 — a partly unpriced GATE line keeps its figure and says how many turns it lacks"
mkdir -p "$FIX/store-0192-part"
{ mk_session "$SID_DEV" develop 400000; mk_unpriced "$SID_DEV" develop 400000 | tail -1; } \
  > "$FIX/store-0192-part/$SID_DEV.jsonl"
mk_session "$SID_VER" verify 240000 > "$FIX/store-0192-part/$SID_VER.jsonl"
mk_session "$SID_DES192" design 40000 > "$FIX/store-0192-part/$SID_DES192.jsonl"
cp "$EMPTY" "$L192"
"$TOOL" record --ledger "$L192" --run "$RUN192" --transcripts "$FIX/store-0192-part" \
  --measurement "$MEAS" --config "$CONF" --estimate-tickets 2 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
  --estimate-tokens 1200000 --estimate-usd 20.00 --estimate-source "$EST_SOURCE" >/dev/null 2>&1 || true
G192P="$(grep '^GATE develop' "$L192" || true)"
case "$G192P" in
  *"observed USD 10.00"*"partial: 1 unpriced turn(s)"*) ok "the partly-priced gate reads USD 10.00, partial: 1 unpriced turn(s)" ;;
  *) bad "0192 FR1 — the partly-priced gate line: ${G192P:-none}" ;;
esac
R192P="$(grep '^RATIO ' "$L192" || true)"
case "$R192P" in
  *"= 6.00"*) ok "and a wholly priced ratio is unchanged: $R192P" ;;
  *) bad "0192 FR1 — a priced RATIO line changed: ${R192P:-none}" ;;
esac

# --- 0192 AC2/AC3 — every skill that ran has a row, and each unpriced count is its own -----------
# Two wholly unpriced sessions, one skill each, with DIFFERENT turn counts (2 and 3). 0186 AC2's
# fixture had one unpriced turn in one session, so a row printing 1 for every session, or the
# running total for each, read the same as the right answer. Here 1 and 5 are both wrong.
echo "0192 AC2 — the per-skill table has a row, with its own count, for each wholly unpriced skill"
mk_unpriced_n() { # <skill> <turns>
  printf '{"type":"user","timestamp":"2026-10-08T09:02:00.000Z","message":{"role":"user","content":"<command-name>/ai-building-tools:%s</command-name>"}}\n' "$1"
  i=1
  while [ "$i" -le "$2" ]; do
    printf '{"type":"assistant","timestamp":"2026-10-08T09:0%d:00.000Z","message":{"id":"msg_n_%s_%d","model":"claude-no-such-model-0","content":[{"type":"text","text":"SENTINELPROSE"}],"usage":%s}}\n' "$((i+2))" "$1" "$i" "$(u 1000)"
    i=$((i+1))
  done
}
SID_Q192="eeeeeeee-0192-0000-0000-000000000000"
SID_R192="ffffffff-0192-0000-0000-000000000000"
mkdir -p "$FIX/store-0192-skills"
mk_unpriced_n queue 2 > "$FIX/store-0192-skills/$SID_Q192.jsonl"
mk_unpriced_n retro 3 > "$FIX/store-0192-skills/$SID_R192.jsonl"
H192S="$("$HARVEST" "$FIX/store-0192-skills" --sessions 2>&1 || true)"
# The per-skill table is the block between the first SKILL header and the TOTAL row.
SK192="$(printf '%s\n' "$H192S" | awk '/^SKILL /{s++; next} s==1 && /^TOTAL/{exit} s==1')"
for pair in "queue:2" "retro:3"; do
  skill="${pair%%:*}"; n="${pair##*:}"
  line="$(printf '%s\n' "$SK192" | grep "^$skill " || true)"
  case "$line" in
    "") bad "0192 AC2 — no per-skill row for $skill; table: $(printf '%s' "$SK192" | tr '\n' ' ')" ;;
    *"unpriced turns: $n") ok "the $skill row carries its own 'unpriced turns: $n'" ;;
    *) bad "0192 AC2 — the $skill row does not end 'unpriced turns: $n': $line" ;;
  esac
  if printf '%s' "$line" | grep -qE '[0-9]+\.[0-9]{2}'; then
    bad "0192 AC2 — the wholly unpriced $skill row carries a dollar figure: $line"
  fi
done

echo "0192 AC3 — 0186 AC2's session rows, over two unpriced sessions of different counts"
for pair in "eeeeeeee:2" "ffffffff:3"; do
  sid="${pair%%:*}"; n="${pair##*:}"
  line="$(printf '%s\n' "$H192S" | grep "^$sid " || true)"
  case "$line" in
    *"unpriced turns: $n") ok "session $sid carries its own 'unpriced turns: $n'" ;;
    *) bad "0192 AC3 — session $sid does not end 'unpriced turns: $n': ${line:-no row}" ;;
  esac
done

# --- 0192 AC4 — the elapsed_min row says where its actual came from ------------------------------
# record assigned log_src since a3f5a7a (0135) and never wrote it, so the one actual derived from
# the run log rather than a harvest named no source for itself.
# 0253 split wall_clock_min into active_min and elapsed_min; both are read from the run log.
echo "0192 AC4 — the elapsed_min row names the run log's event timestamps as its source"
W192="$(grep -E '^\|[[:space:]]*elapsed_min[[:space:]]*\|' "$L192" || true)"
W192_SRC="$(printf '%s\n' "$W192" | awk -F'|' '{print $5}')"
case "$W192_SRC" in
  *"r-0192.jsonl event timestamps"*) ok "its source cell cites r-0192.jsonl event timestamps" ;;
  *) bad "0192 AC4 — the elapsed_min source cell does not cite the run log's timestamps: ${W192:-no row}" ;;
esac

# --- 0192 AC5 — the session-limit resume says what its cap is when the harvest cannot price it ---
# Paused verify 0178 ran wholly unpriced: the harvest said 0.00 spent, and the supervisor
# subtracted a 1.00 allowance it invented. Two claims, asserted separately: the cap, and the record.
echo "0192 AC5 — sprint Step 7 names the resume cap for an unpriced session, and its run-log record"
STEP7="Step 7 — A held lock, a stage checkpoint, and a dead stage"
# 0266 deleted the "resume at the full stage cap" phrase guard rather than re-anchoring it: the
# sentence now says estimate, and a stage has no cap (CLAUDE.md, Tests).
if says "$SKILL" "$STEP7" '`cap_basis: "unpriced"`'; then
  ok "and the resumed event records that the subtraction could not be made"
else
  bad "0192 AC5 — Step 7 does not have the run log record that the subtraction could not be made"
fi

# --- 0175 AC1/AC2 — a resumed session's cap re-grants the context floor it re-pays --------------
# Every resume re-pays the session's context floor, so "stage cap less spent" shrinks toward zero
# while the unfinished scope does not (run-20260920T222013Z: USD 3.21 for two untouched tickets).
# The floor is a cost of being interrupted, not of scope: FR1 excludes each resumed leg's first
# priced turn from the spend and grants back the largest such turn for the leg about to start.
# Legs are split on S's `resumed` events in the run log; the transcript alone cannot see them.
echo "0175 AC1 — the resume cap, from harvest-usage.sh --legs, is 12.00 - (12.00 - 2.40) + 1.30"
SID_LEG="abab0175-0000-0000-0000-000000000000"
RUN175="$FIX/run-0175.jsonl"
cat > "$RUN175" <<JSON
{"ts":"2026-10-25T09:00:00Z","run":"r-0175","event":"dispatch","stage":"verify","session_id":"$SID_LEG","tickets":["0101","0102"]}
{"ts":"2026-10-25T11:00:00Z","run":"r-0175","event":"limit_hit","session_id":"$SID_LEG"}
{"ts":"2026-10-25T13:00:00Z","run":"r-0175","event":"resumed","session_id":"$SID_LEG"}
{"ts":"2026-10-26T08:00:00Z","run":"r-0175","event":"resumed","session_id":"$SID_LEG"}
JSON
# Output-only turns at 25.00 USD per million: 16,000 -> 0.40, 368,000 -> 9.20, 44,000 -> 1.10,
# 52,000 -> 1.30. Spend 12.00; first priced turns 0.40 (original leg), 1.10 and 1.30 (resumed).
leg_turn() { # <id> <stamp> <output tokens> [model]
  printf '{"type":"assistant","timestamp":"%s.000Z","message":{"id":"msg_leg_%s","model":"%s","content":[{"type":"text","text":"SENTINELPROSE"}],"usage":%s}}\n' \
    "$2" "$1" "${4:-claude-opus-5}" "$(u "$3")"
}
mkdir -p "$FIX/store-0175" "$FIX/store-0175-up"
{ printf '{"type":"user","timestamp":"2026-10-25T09:00:30.000Z","message":{"role":"user","content":"<command-name>/ai-building-tools:verify</command-name>"}}\n'
  leg_turn 1 2026-10-25T09:01:00 16000
  leg_turn 2 2026-10-25T09:30:00 368000
  leg_turn 3 2026-10-25T13:01:00 44000
  leg_turn 4 2026-10-26T08:01:00 52000; } > "$FIX/store-0175/$SID_LEG.jsonl"
L175="$("$HARVEST" "$FIX/store-0175" --legs "$SID_LEG" --run "$RUN175" --stage-cap 12.00 2>&1 || true)"
for want in "LEG 1 start 2026-10-25T09:01:00Z first USD 0.40 leg USD 9.60" \
            "LEG 2 start 2026-10-25T13:00:00Z first USD 1.10 leg USD 1.10" \
            "LEG 3 start 2026-10-26T08:00:00Z first USD 1.30 leg USD 1.30"; do
  if printf '%s\n' "$L175" | grep -qxF "$want"; then
    ok "--legs prints: $want"
  else
    bad "0175 AC1/FR2 — --legs does not print '$want'; it printed: $(printf '%s' "$L175" | tr '\n' '|')"
  fi
done
CAP175="$(printf '%s\n' "$L175" | sed -n 's/^CAP \([0-9.]*\) .*/\1/p')"
if [ "$CAP175" = "3.70" ]; then
  ok "the cap is 3.70 (today's stage-cap-less-spent rule gives 0.00)"
else
  bad "0175 AC1 — the cap is '${CAP175:-none}', not 3.70; output: $(printf '%s' "$L175" | tr '\n' '|')"
fi
if printf '%s\n' "$L175" | grep -qxF "CAP 3.70 stage cap 12.00 spent 12.00 repaid 2.40 repay next 1.30"; then
  ok "and it names the spend, the repaid floor and the floor re-granted for the next leg"
else
  bad "0175 FR1 — the CAP line does not name spent 12.00, repaid 2.40 and repay next 1.30"
fi
BADL175="$(printf '%s\n' "$L175" | grep -vn '^[A-Za-z0-9 .,$%|:/-]*$' | head -1 || true)"
case "$L175" in
  *SENTINELPROSE*) bad "0175 FR2/privacy — transcript text reached the --legs output" ;;
  *) if [ -z "$BADL175" ]; then ok "--legs output stays inside the aggregate-figures character set"
     else bad "0175 FR2/privacy — a --legs line leaves the aggregate-figures character set: $BADL175"; fi ;;
esac

echo "0175 AC2 — one unpriced leg resumes at the full stage cap, labelled unpriced"
{ leg_turn 1 2026-10-25T09:01:00 16000
  leg_turn 2 2026-10-25T09:30:00 368000
  leg_turn 3 2026-10-25T13:01:00 44000 claude-no-such-model-0
  leg_turn 4 2026-10-26T08:01:00 52000; } > "$FIX/store-0175-up/$SID_LEG.jsonl"
U175="$("$HARVEST" "$FIX/store-0175-up" --legs "$SID_LEG" --run "$RUN175" --stage-cap 12.00 2>&1 || true)"
if printf '%s\n' "$U175" | grep -qxF "CAP 12.00 cap basis unpriced"; then
  ok "the cap is the full 12.00 stage cap, with cap basis unpriced"
else
  bad "0175 AC2 — an unpriced leg did not give 'CAP 12.00 cap basis unpriced'; output: $(printf '%s' "$U175" | tr '\n' '|')"
fi
if printf '%s\n' "$U175" | grep -qxF "LEG 2 start 2026-10-25T13:00:00Z first USD unpriced leg USD unpriced"; then
  ok "and the unpriced leg prints no dollar figure"
else
  bad "0175 AC2 — the unpriced leg is not printed as unpriced; output: $(printf '%s' "$U175" | tr '\n' '|')"
fi
if says "$SKILL" "$STEP7" '`cap_basis: "unpriced"`' && says "$SKILL" "$STEP7" '--legs <session-id> --run'; then
  ok "Step 7 reads the cap from --legs and logs cap_basis unpriced on the resumed event"
else
  bad "0175 AC2 — Step 7 does not compute the resume cap with harvest-usage.sh --legs"
fi

# --- 0175 AC7 — record replaces its own run's block and leaves every other block untouched -------
# A resumed run calls record again; appending a second block double-counts the run in every
# estimate read back from the ledger. Three blocks, so a replace that eats its neighbour on EITHER
# side is caught: A before B, C after it.
echo "0175 AC7 — record twice for run B leaves one B block, carrying the second call's figures"
mk_run175() { # <run id> <last event stamp>
  printf '{"ts":"2026-10-25T09:00:00Z","run":"%s","event":"dispatch","stage":"develop","session_id":"%s","tickets":["0101"]}\n' "$1" "$SID_DEV"
  printf '{"ts":"%s","run":"%s","event":"sprint_ended","reason":"completed"}\n' "$2" "$1"
}
mk_run175 r-a175 2026-10-25T10:00:00Z > "$FIX/r-a175.jsonl"
mk_run175 r-b175 2026-10-25T10:00:00Z > "$FIX/r-b175-first.jsonl"
mk_run175 r-b175 2026-10-25T12:00:00Z > "$FIX/r-b175-second.jsonl"
mk_run175 r-c175 2026-10-25T10:00:00Z > "$FIX/r-c175.jsonl"
LED175="$FIX/ledger-0175.md"
cp "$EMPTY" "$LED175"
rec175() { # <run log> <estimate usd>
  "$TOOL" record --ledger "$LED175" --run "$1" --transcripts "$FIX/store" \
    --measurement "$MEAS" --config "$CONF" --estimate-tickets 1 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
    --estimate-tokens 1000 --estimate-usd "$2" --estimate-source "$EST_SOURCE" >/dev/null 2>&1 || true
}
block175() { awk -v want="## sprint $1 " 'index($0, "## sprint ") == 1 { on = (index($0, want) == 1) } on' "$LED175"; }
rec175 "$FIX/r-a175.jsonl" 1.00
rec175 "$FIX/r-b175-first.jsonl" 2.00
rec175 "$FIX/r-c175.jsonl" 3.00
# A block opens with the blank line BEFORE its heading, so a heading-anchored comparison cannot
# see a replace that eats C's separator. Every byte outside B's span is compared too: the lines
# before B's leading blank, and the lines from C's leading blank to the end.
outside175() {
  awk 'index($0, "## sprint r-b175 ") == 1 { hb = NR } index($0, "## sprint r-c175 ") == 1 { hc = NR }
       { l[NR] = $0 } END { for (i = 1; i < hb - 1; i++) print l[i]; print "--"; for (i = hc - 1; i <= NR; i++) print l[i] }' "$LED175"
}
A_BEFORE="$(block175 r-a175)"; C_BEFORE="$(block175 r-c175)"; OUT_BEFORE175="$(outside175)"
rec175 "$FIX/r-b175-second.jsonl" 7.00
NB175="$(grep -c '^## sprint r-b175 ' "$LED175" || true)"
if [ "$NB175" = 1 ]; then
  ok "the ledger holds exactly one ## sprint r-b175 block"
else
  bad "0175 AC7 — the ledger holds $NB175 ## sprint r-b175 blocks, not 1"
fi
B_AFTER="$(block175 r-b175)"
if printf '%s\n' "$B_AFTER" | grep -qE '^\| usd \| 7\.00 \|' && \
   printf '%s\n' "$B_AFTER" | grep -qE '^\| elapsed_min \| [^|]* \| 180 \|'; then
  ok "and it carries the second call's estimate (7.00) and actual wall-clock (180 min)"
else
  bad "0175 AC7 — the r-b175 block does not carry the second call's figures: $(printf '%s' "$B_AFTER" | tr '\n' '|')"
fi
if [ -n "$A_BEFORE" ] && [ "$A_BEFORE" = "$(block175 r-a175)" ] && \
   [ -n "$C_BEFORE" ] && [ "$C_BEFORE" = "$(block175 r-c175)" ]; then
  ok "the blocks either side of it, r-a175 and r-c175, are byte-identical"
else
  bad "0175 AC7 — replacing r-b175 changed a neighbouring block"
fi
if [ "$OUT_BEFORE175" = "$(outside175)" ]; then
  ok "every byte outside r-b175's own span is unchanged, separators included"
else
  bad "0175 AC7 — replacing r-b175 changed bytes outside its own block"
fi
if [ "$(grep -c '^## sprint ' "$LED175")" = 3 ]; then
  ok "and the ledger still holds three blocks"
else
  bad "0175 AC7 — the ledger holds $(grep -c '^## sprint ' "$LED175") blocks, not 3"
fi

# --- 0234 S2 -- the headroom gate (supersedes the 0231 AC14 / FR13 envelope blocks) -------------
# 0231 FR13 built `envelope` as a budget/deadline STOP. 0234 FR19 changes that contract on the
# user's call: no run budget or deadline stops a sprint, and `envelope` gates on the ACCOUNT's
# headroom instead, read from the `headroom` events `reading` (FR18) appends after each stage. The
# 0231 short-budget and past-deadline fixtures are kept and now assert no STOP (AC22, FR22).
ENV="$FIX/env"
mkdir -p "$ENV"

# env_log <file> <budget> <deadline> <develop cost> -- 0231 AC14's fixture shape: a confirmed scope,
# then one develop session of 40 minutes costing <develop cost>. It carries no headroom event.
env_log() {
  cat > "$1" <<LOG
{"ts":"2026-11-18T09:00:00Z","run":"r-env","event":"scope_confirmed","budget_usd":$2,"deadline":"$3"}
{"ts":"2026-11-18T09:05:00Z","run":"r-env","event":"dispatch","stage":"develop","session_id":"s-dev-1","tickets":["0901"]}
{"ts":"2026-11-18T09:45:00Z","run":"r-env","event":"outcome","stage":"develop","session_id":"s-dev-1","cost_usd":$4,"tickets":[{"id":"0901"}]}
LOG
}
# hr <stage> <five_hour u> <five_hour resets_at> <seven_day u> <seven_day resets_at> -- one
# readable headroom event line, the shape `reading` prints.
hr() {
  printf '{"event":"headroom","stage":"%s","session_id":"s-%s","at":"2026-11-18T09:00:00Z","windows":{"five_hour":{"utilization":%s,"resets_at":"%s"},"seven_day":{"utilization":%s,"resets_at":"%s"}}}\n' \
    "$1" "$1" "$2" "$3" "$4" "$5"
}
envelope() { "$TOOL" envelope --now 2026-11-18T10:00:00Z "$@" 2>&1; }
reading() { "$TOOL" reading "$@" 2>&1; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 -- wanted '$3' in: $2" ;; esac; }
hasnt() { case "$2" in *"$3"*) bad "$1 -- did not want '$3' in: $2" ;; *) ok "$1" ;; esac; }
rc_is() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 -- wanted exit $3, got $2"; fi; }
line_of() { printf '%s\n' "$1" | grep "$2" || true; }
R5=2026-11-18T14:00:00Z   # five_hour resets after --now
R7=2026-11-21T00:00:00Z   # seven_day resets after --now

# --- AC20 -- `reading` builds a headroom event from the LAST rate_limit_event --------------------
cat > "$ENV/stream.jsonl" <<'STREAM'
Warning: no stdin data received in 3s, proceeding without it.
{"type":"system","subtype":"init","session_id":"s1"}
{"type":"rate_limit_event","rate_limit_info":{"status":"allowed","unifiedWindows":{"five_hour":{"utilization":0.10,"resetsAt":1795000000}}}}
{"type":"assistant","message":{"content":[]}}
{"type":"rate_limit_event","rate_limit_info":{"status":"allowed","unifiedWindows":{"five_hour":{"utilization":0.21,"resetsAt":1795000000},"seven_day":{"utilization":0.77,"resetsAt":1795500000}}}}
{"type":"result","subtype":"success","session_id":"s1","structured_output":{"stage":"develop","commits":[],"cost_usd":0.5,"findings_parked":0,"conventions_resolved":"../ai-building-conventions","escalation":null,"tickets":[{"id":"0901","verdict":"built","next":"verify","status":"ready","detail":".tickets/items/0901-x.md"}]}}
STREAM
echo "0234 AC20 -- reading: the last rate_limit_event's unifiedWindows, as one headroom line"
out="$(reading --stream "$ENV/stream.jsonl" --stage develop --session s1 --now 2026-11-18T10:00:00Z)" && rc=0 || rc=$?
rc_is "exits 0" "$rc" 0
if [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 1 ]; then ok "prints exactly one line"; else bad "prints exactly one line -- got: $out"; fi
has   "a headroom event"            "$out" '"event":"headroom"'
has   "naming the stage"            "$out" '"stage":"develop"'
has   "naming the session"          "$out" '"session_id":"s1"'
has   "stamped at --now"            "$out" '"at":"2026-11-18T10:00:00Z"'
has   "five_hour from the LAST event (0.21, not 0.10)" "$out" '"five_hour":{"utilization":0.21,"resets_at":"2026-11-18T11:06:40Z"}'
has   "seven_day 0.77 with its reset as ISO" "$out" '"seven_day":{"utilization":0.77,"resets_at":"2026-11-24T06:00:00Z"}'
hasnt "and is not marked unreadable" "$out" '"readable":false'
printf '%s\n' "$out" > "$ENV/reading.jsonl"
if python3 -c 'import json,sys; json.loads(open(sys.argv[1]).read())' "$ENV/reading.jsonl" 2>/dev/null; then ok "the line is JSON"; else bad "the line is JSON -- got: $out"; fi

echo "0234 AC20 -- reading: no unifiedWindows falls back to the top-level rateLimitType"
cat > "$ENV/stream-top.jsonl" <<'STREAM'
{"type":"rate_limit_event","rate_limit_info":{"status":"allowed","rateLimitType":"seven_day","utilization":0.5,"resetsAt":1795500000}}
STREAM
out="$(reading --stream "$ENV/stream-top.jsonl" --stage verify --session s2 --now 2026-11-18T10:00:00Z)" && rc=0 || rc=$?
rc_is "exits 0" "$rc" 0
has   "holds the one window seven_day at 0.5" "$out" '"windows":{"seven_day":{"utilization":0.5,"resets_at":"2026-11-24T06:00:00Z"}}'
hasnt "and is not marked unreadable" "$out" '"readable":false'

echo "0234 AC20 -- reading: a stream with no rate_limit_event is a fact to log, exit 0"
printf 'not json\n{"type":"result","structured_output":{}}\n' > "$ENV/stream-none.jsonl"
out="$(reading --stream "$ENV/stream-none.jsonl" --stage verify --session s3 --now 2026-11-18T10:00:00Z)" && rc=0 || rc=$?
rc_is "exits 0" "$rc" 0
has   "marked unreadable"           "$out" '"readable":false'
has   "with a reason"               "$out" '"reason":'
has   "still a headroom event"      "$out" '"event":"headroom"'
printf '{"type":"rate_limit_event","rate_limit_info":{"unifiedWindows":{"five_hour":{"utilization":"high","resetsAt":1795000000}}}}\n' > "$ENV/stream-bad.jsonl"
out="$(reading --stream "$ENV/stream-bad.jsonl" --stage verify --session s3)" && rc=0 || rc=$?
rc_is "a non-number utilization exits 0 too" "$rc" 0
has   "and is marked unreadable"    "$out" '"readable":false'

echo "0234 AC20 -- reading: a --stream path that does not exist exits 1"
out="$(reading --stream "$ENV/no-such-stream" --stage verify --session s4)" && rc=0 || rc=$?
rc_is "exits 1" "$rc" 1
hasnt "a refusal, not a traceback"  "$out" "Traceback"

# --- AC24 -- `outcome` prints the result line's structured_output, schema-valid -----------------
echo "0234 AC24 -- outcome: the result line's structured_output, exactly one line"
out="$("$TOOL" outcome --stream "$ENV/stream.jsonl" 2>&1)" && rc=0 || rc=$?
rc_is "exits 0" "$rc" 0
if [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 1 ]; then ok "prints exactly one line"; else bad "prints exactly one line -- got: $out"; fi
printf '%s\n' "$out" > "$ENV/outcome.json"
if python3 "$ROOT/tools/validate-json-schema.py" "$ROOT/skills/sprint/outcome.schema.json" "$ENV/outcome.json" >/dev/null 2>&1; then
  ok "which validate-json-schema.py accepts against outcome.schema.json"
else bad "the outcome line is not schema-valid: $out"; fi
hasnt "and is not the whole result line" "$out" '"subtype"'
printf '{"type":"assistant"}\n' > "$ENV/stream-noresult.jsonl"
out="$("$TOOL" outcome --stream "$ENV/stream-noresult.jsonl" 2>&1)" && rc=0 || rc=$?
rc_is "no result line exits 1" "$rc" 1
has   "naming the missing result line" "$out" "no result line"
printf '{"type":"result","subtype":"success"}\n' > "$ENV/stream-noso.jsonl"
out="$("$TOOL" outcome --stream "$ENV/stream-noso.jsonl" 2>&1)" && rc=0 || rc=$?
rc_is "a result line with no structured_output exits 1" "$rc" 1
has   "naming structured_output"    "$out" "no structured_output"

# --- AC22 -- envelope: CONTINUE / WAIT / not visible ---------------------------------------------
echo "0234 AC22 -- envelope: one reading with room in both windows, CONTINUE on the defaults"
hr verify 0.21 $R5 0.77 $R7 > "$ENV/room.jsonl"
out="$(envelope --run "$ENV/room.jsonl" --stage develop)" && rc=0 || rc=$?
rc_is "exits 0" "$rc" 0
has   "prints CONTINUE"             "$out" "CONTINUE  develop fits the account headroom"
has   "a five_hour ENVELOPE line"   "$(line_of "$out" '^ENVELOPE  five_hour')" "utilization 0.21 headroom 0.79 expected 0.10  source: default"
has   "a seven_day ENVELOPE line"   "$(line_of "$out" '^ENVELOPE  seven_day')" "utilization 0.77 headroom 0.23 expected 0.02  source: default"
hasnt "prints no WAIT"              "$out" "WAIT"

echo "0234 AC22 -- envelope: seven_day at 0.99 is short, WAIT naming it, exit 3"
hr verify 0.21 $R5 0.99 $R7 > "$ENV/short7.jsonl"
out="$(envelope --run "$ENV/short7.jsonl" --stage develop)" && rc=0 || rc=$?
rc_is "exits 3" "$rc" 3
has   "a WAIT line naming seven_day and its reset" "$(line_of "$out" '^WAIT')" "seven_day headroom 0.01 < expected 0.02; resets $R7"
has   "that says when to resume"    "$(line_of "$out" '^WAIT')" "resume after $R7"
hasnt "and does not name five_hour" "$(line_of "$out" '^WAIT')" "five_hour"
hasnt "prints no CONTINUE"          "$out" "CONTINUE"
hasnt "prints no STOP"              "$out" "STOP"

echo "0234 AC22 -- envelope: the boundary -- expected equal to headroom waits, one point under continues"
hr verify 0.21 $R5 0.98 $R7 > "$ENV/edge98.jsonl"
out="$(envelope --run "$ENV/edge98.jsonl" --stage develop)" && rc=0 || rc=$?
rc_is "seven_day 0.98 (headroom 0.02 = expected 0.02) exits 3" "$rc" 3
hr verify 0.21 $R5 0.97 $R7 > "$ENV/edge97.jsonl"
out="$(envelope --run "$ENV/edge97.jsonl" --stage develop)" && rc=0 || rc=$?
rc_is "seven_day 0.97 (headroom 0.03 > expected 0.02) exits 0" "$rc" 0

echo "0234 AC22 -- envelope: a window that reset since the reading counts as 0"
hr verify 0.21 $R5 0.99 2026-11-18T09:30:00Z > "$ENV/reset.jsonl"
out="$(envelope --run "$ENV/reset.jsonl" --stage develop)" && rc=0 || rc=$?
rc_is "seven_day 0.99 reset before --now exits 0" "$rc" 0
has   "and is counted at 0"         "$(line_of "$out" '^ENVELOPE  seven_day')" "utilization 0.00"

echo "0234 AC22 -- envelope: a gate that cannot see headroom stops nothing"
env_log "$ENV/enough.jsonl" 100 2026-11-18T18:00:00Z 2.00
out="$(envelope --run "$ENV/enough.jsonl" --stage develop)" && rc=0 || rc=$?
rc_is "no headroom event exits 0" "$rc" 0
has   "and says headroom is not visible" "$out" "headroom not visible"
{ hr verify 0.21 $R5 0.99 $R7
  printf '{"event":"headroom","stage":"develop","session_id":"s-x","at":"2026-11-18T09:50:00Z","readable":false,"reason":"no rate_limit_event in the stream"}\n'; } > "$ENV/blind.jsonl"
out="$(envelope --run "$ENV/blind.jsonl" --stage develop)" && rc=0 || rc=$?
rc_is "a last event readable:false exits 0 (an earlier short reading is not used)" "$rc" 0
has   "and says headroom is not visible, with the reason" "$out" "headroom not visible — no rate_limit_event in the stream"

echo "0234 AC22 / FR22 -- 0231 AC14's short-budget fixture: no run budget stops the gate (supersedes 0231 AC14 budget STOP)"
env_log "$ENV/short-budget.jsonl" 10 2026-11-18T18:00:00Z 7.00
out="$(envelope --run "$ENV/short-budget.jsonl" --stage develop)" && rc=0 || rc=$?
rc_is "exits 0" "$rc" 0
hasnt "prints no STOP"              "$out" "STOP"

echo "0234 AC22 / FR22 -- 0231 FR13's past-deadline fixture: no deadline stops the gate (supersedes 0231 FR13 past-deadline STOP)"
env_log "$ENV/past.jsonl" 100 2026-11-18T09:30:00Z 2.00
out="$(envelope --run "$ENV/past.jsonl" --stage verify)" && rc=0 || rc=$?
rc_is "exits 0" "$rc" 0
hasnt "prints no STOP"              "$out" "STOP"

echo "0234 FR19 / FR22 -- WAIT and an unreadable log exit differently (supersedes 0231 FR13 STOP-versus-error)"
{ cat "$ENV/short7.jsonl"; printf 'this line is not JSON\n'; } > "$ENV/garbled.jsonl"
out="$(envelope --run "$ENV/garbled.jsonl" --stage develop)" && erc=0 || erc=$?
rc_is "a line that is not JSON exits 1" "$erc" 1
hasnt "a refusal, not a traceback"  "$out" "Traceback"
hasnt "and is not a WAIT"           "$out" "WAIT"
printf '{"event":"headroom","stage":"verify","windows":{"five_hour":{"utilization":0.2}}}\n' > "$ENV/nowin.jsonl"
out="$(envelope --run "$ENV/nowin.jsonl" --stage develop)" && rc=0 || rc=$?
rc_is "a headroom window with no resets_at exits 1" "$rc" 1
has   "naming resets_at"            "$out" "resets_at"
printf '{"ts":"2026-11-18T09:00:00Z","run":"r-env","event":"scope_confirmed"}\n' > "$ENV/no-envelope.jsonl"
out="$(envelope --run "$ENV/no-envelope.jsonl" --stage develop)" && rc=0 || rc=$?
rc_is "a scope_confirmed without budget_usd/deadline is no longer an error (supersedes 0231 FR13)" "$rc" 0

echo "0234 FR19 -- two short windows: WAIT names both and resumes after the later reset"
hr verify 0.95 $R5 0.99 $R7 > "$ENV/short-both.jsonl"
out="$(envelope --run "$ENV/short-both.jsonl" --stage develop)" && rc=0 || rc=$?
rc_is "exits 3" "$rc" 3
has   "names five_hour"             "$(line_of "$out" '^WAIT')" "five_hour headroom 0.05 < expected 0.10; resets $R5"
has   "resumes after the later (seven_day) reset" "$(line_of "$out" '^WAIT')" "— resume after $R7"

# --- AC23 -- a stage's expected cost is the mean of this run's samples ---------------------------
echo "0234 AC23 -- envelope: develop's expected cost is the mean of its rises, attributed to the later event"
{ printf '{"event":"headroom","stage":"verify","windows":{"five_hour":{"utilization":0.20,"resets_at":"%s"}}}\n' $R5
  printf '{"event":"headroom","stage":"develop","windows":{"five_hour":{"utilization":0.35,"resets_at":"%s"}}}\n' $R5
  printf '{"event":"headroom","stage":"develop","windows":{"five_hour":{"utilization":0.60,"resets_at":"%s"}}}\n' $R5; } > "$ENV/samples.jsonl"
out="$(envelope --run "$ENV/samples.jsonl" --stage develop)" && rc=0 || rc=$?
has   "expected 0.20, the mean of 0.15 and 0.25, from 2 develop samples" "$(line_of "$out" '^ENVELOPE  five_hour')" "expected 0.20  source: run log, 2 develop sample(s)"
rc_is "and 0.40 headroom fits it" "$rc" 0
out="$(envelope --run "$ENV/samples.jsonl" --stage verify)" && rc=0 || rc=$?
has   "verify has no sample (the first event begins no interval), so the default" "$(line_of "$out" '^ENVELOPE  five_hour')" "expected 0.10  source: default"
{ printf '{"event":"headroom","stage":"verify","windows":{"five_hour":{"utilization":0.20,"resets_at":"%s"}}}\n' $R5
  printf '{"event":"headroom","stage":"develop","windows":{"five_hour":{"utilization":0.35,"resets_at":"%s"}}}\n' $R5
  printf '{"event":"headroom","stage":"develop","windows":{"five_hour":{"utilization":0.60,"resets_at":"2026-11-18T19:00:00Z"}}}\n'; } > "$ENV/samples-reset.jsonl"
out="$(envelope --run "$ENV/samples-reset.jsonl" --stage develop)" && rc=0 || rc=$?
has   "a changed resets_at is no sample: expected 0.15 from 1" "$(line_of "$out" '^ENVELOPE  five_hour')" "expected 0.15  source: run log, 1 develop sample(s)"
{ printf '{"event":"headroom","stage":"verify","windows":{"five_hour":{"utilization":0.50,"resets_at":"%s"}}}\n' $R5
  printf '{"event":"headroom","stage":"develop","windows":{"five_hour":{"utilization":0.30,"resets_at":"%s"}}}\n' $R5; } > "$ENV/samples-fall.jsonl"
out="$(envelope --run "$ENV/samples-fall.jsonl" --stage develop)" && rc=0 || rc=$?
has   "a fall is no sample: the default" "$(line_of "$out" '^ENVELOPE  five_hour')" "expected 0.10  source: default"

# --- 0248 (0244 S1) -- `loops`: the loop signals, from the run log and the items at each commit ---
# Each fixture is a scratch git repo holding ticket 0901's item at several commits, plus a
# hand-written run log whose outcome events cite those commits. Progress (FR9) is read from the
# item at the cited sha, so a fixture that changes the item proves it is read from git, not the log.
LP="$FIX/loops"
mkdir -p "$LP"
loops() { "$TOOL" loops "$@" 2>&1; }
# lp_item <repo> <ac_digest> <S2 tick: x or space> <notes line>
lp_item() {
  printf -- '---\nid: "0901"\ntitle: a fixture\nnext: develop\nstatus: ready\nac_digest: %s\n---\n\n## Progress\n\n- [x] S1 — first\n- [%s] S2 — second\n\n## Notes & decisions\n\n- %s\n' \
    "$2" "$3" "$4" > "$1/.tickets/items/0901-a-fixture.md"
}
# lp_commit <repo> <msg> -- commit the item; prints the new sha
lp_commit() {
  git -C "$1" add -A >/dev/null
  git -C "$1" -c user.name=fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false \
    commit -q -m "$2" >/dev/null
  git -C "$1" rev-parse HEAD
}
# lp_repo <dir> -- a fresh repo with the item at its starting state; prints the base sha
lp_repo() {
  rm -rf "$1"; mkdir -p "$1/.tickets/items"; git -C "$1" init -q
  lp_item "$1" "AC1=aaaa1111" " " "captured"
  lp_commit "$1" base
}
# oc <ts> <stage> <next> <verdict> <detail> <commits json> <cost> -- one outcome event for 0901
oc() {
  printf '{"event":"outcome","ts":"%s","run":"r-loops","stage":"%s","session_id":"s-%s","cost_usd":%s,"commits":%s,"escalation":"SENTINEL-0248-escalation","tickets":[{"id":"0901","verdict":"%s","next":"%s","status":"ready","detail":"%s"}]}\n' \
    "$1" "$2" "$1" "$7" "$6" "$4" "$3" "$5"
}
# ev <ts> <event> -- an event naming 0901 in its tickets array
ev() { printf '{"event":"%s","ts":"%s","run":"r-loops","tickets":["0901"],"text":"SENTINEL-0248-text"}\n' "$2" "$1"; }

# AC2's fixture: verify -> develop, a develop outcome that changes only a Notes line, verify -> develop.
# lp_ac2 <repo> <develop's change: none|tick|> -- writes the log to <repo>.jsonl
lp_ac2() {
  base="$(lp_repo "$1")"
  case "$2" in
    tick) lp_item "$1" "AC1=aaaa1111" "x" "built" ;;
    *)    lp_item "$1" "AC1=aaaa1111" " " "built" ;;
  esac
  dev="$(lp_commit "$1" develop)"
  { oc 2026-11-29T10:00:00Z verify develop fail ".tickets/items/0901-a-fixture.md#qa-1" '[]' 1.10
    oc 2026-11-29T11:00:00Z develop verify built ".tickets/items/0901-a-fixture.md#notes" "[\"$dev\"]" 2.20
    oc 2026-11-29T12:00:00Z verify develop fail ".tickets/items/0901-a-fixture.md#qa-2" '[]' 0.70
  } > "$1.jsonl"
}

echo "0248 AC2 -- two no-progress verify -> develop re-entries are a LIKELY-LOOP naming both details"
lp_ac2 "$LP/ac2" none
out="$(loops --run "$LP/ac2.jsonl" --repo "$LP/ac2")" && rc=0 || rc=$?
rc_is "exits 0" "$rc" 0
has   "prints the likely loop" "$(line_of "$out" '^LIKELY-LOOP')" "LIKELY-LOOP 0901 from verify to next: develop x2"
has   "naming both detail pointers, in order" "$(line_of "$out" '^LIKELY-LOOP')" "details: .tickets/items/0901-a-fixture.md#qa-1 | .tickets/items/0901-a-fixture.md#qa-2"
has   "and the TICKET line counts them, with the spend summed" "$(line_of "$out" '^TICKET')" "TICKET 0901 reentries=2 no_progress=2 usd_since_progress=4.00 window=run-start"
hasnt "no PROGRESS line, since there was none" "$out" "PROGRESS"

echo "0248 AC6 -- progress between the two re-entries clears the loop, and PROGRESS names the kind"
lp_ac2 "$LP/ac6-tick" tick
out="$(loops --run "$LP/ac6-tick.jsonl" --repo "$LP/ac6-tick")" && rc=0 || rc=$?
rc_is "a ticked S2: exits 0" "$rc" 0
hasnt "a ticked S2: no LIKELY-LOOP" "$out" "LIKELY-LOOP"
has   "a ticked S2: PROGRESS names it" "$(line_of "$out" '^PROGRESS')" "PROGRESS 0901 S2 ticked at 2026-11-29T11:00:00Z"
has   "a ticked S2: only the spend after it is counted" "$(line_of "$out" '^TICKET')" "no_progress=1 usd_since_progress=0.70"
{ cat "$LP/ac6-tick.jsonl"
  oc 2026-11-29T13:00:00Z develop verify built "d3" '[]' 1.00
  oc 2026-11-29T14:00:00Z verify develop fail "d4" '[]' 1.00
} > "$LP/ac6-tick-again.log"
out="$(loops --run "$LP/ac6-tick-again.log" --repo "$LP/ac6-tick")" && rc=0 || rc=$?
has   "progress is spent by the re-entry after it: a third bounce with none since is no-progress" "$(line_of "$out" '^TICKET')" "reentries=3 no_progress=2"

base="$(lp_repo "$LP/ac6-digest")"
lp_item "$LP/ac6-digest" "AC1=bbbb2222" " " "restamped"
q="$(lp_commit "$LP/ac6-digest" queue)"
lp_item "$LP/ac6-digest" "AC1=bbbb2222" " " "built"
dev="$(lp_commit "$LP/ac6-digest" develop)"
{ oc 2026-11-29T10:00:00Z verify develop fail "d1" '[]' 1.00
  oc 2026-11-29T10:30:00Z queue develop re-specified "dq" "[\"$q\"]" 0.50
  oc 2026-11-29T11:00:00Z develop verify built "dd" "[\"$dev\"]" 1.00
  oc 2026-11-29T12:00:00Z verify develop fail "d2" '[]' 1.00
} > "$LP/ac6-digest.jsonl"
out="$(loops --run "$LP/ac6-digest.jsonl" --repo "$LP/ac6-digest")" && rc=0 || rc=$?
hasnt "a queue restamp of ac_digest: no LIKELY-LOOP" "$out" "LIKELY-LOOP"
has   "a queue restamp of ac_digest: PROGRESS names it" "$(line_of "$out" '^PROGRESS')" "PROGRESS 0901 ac_digest changed at 2026-11-29T10:30:00Z"

lp_ac2 "$LP/ac6-event" none
{ sed -n 1,2p "$LP/ac6-event.jsonl"; ev 2026-11-29T11:30:00Z escalation_answered; sed -n 3p "$LP/ac6-event.jsonl"; } > "$LP/ac6-event.log"
out="$(loops --run "$LP/ac6-event.log" --repo "$LP/ac6-event")" && rc=0 || rc=$?
hasnt "an escalation_answered between them: no LIKELY-LOOP" "$out" "LIKELY-LOOP"
has   "an escalation_answered between them: PROGRESS names it" "$(line_of "$out" '^PROGRESS')" "PROGRESS 0901 approved by escalation_answered at 2026-11-29T11:30:00Z"
{ sed -n 1,2p "$LP/ac6-event.jsonl"; ev 2026-11-29T11:30:00Z scope_amended; sed -n 3p "$LP/ac6-event.jsonl"; } > "$LP/ac6-scope.log"
out="$(loops --run "$LP/ac6-scope.log" --repo "$LP/ac6-event")" && rc=0 || rc=$?
has   "a scope_amended between them is progress too" "$(line_of "$out" '^PROGRESS')" "approved by scope_amended"
{ sed -n 1,2p "$LP/ac6-event.jsonl"; printf '{"event":"escalation_answered","ts":"2026-11-29T11:30:00Z","tickets":["0902"]}\n'; sed -n 3p "$LP/ac6-event.jsonl"; } > "$LP/ac6-other.log"
out="$(loops --run "$LP/ac6-other.log" --repo "$LP/ac6-event")" && rc=0 || rc=$?
has   "an escalation_answered naming another ticket is not 0901's progress" "$out" "LIKELY-LOOP 0901"

echo "0248 FR10 -- a design <-> queue oscillation is two no-progress re-entries from design"
base="$(lp_repo "$LP/osc")"
{ oc 2026-11-29T10:00:00Z design queue handed-to-queue "g1" '[]' 1.00
  oc 2026-11-29T10:30:00Z queue design parked "q1" '[]' 0.50
  oc 2026-11-29T11:00:00Z design queue handed-to-queue "g2" '[]' 1.00
} > "$LP/osc.jsonl"
out="$(loops --run "$LP/osc.jsonl" --repo "$LP/osc")" && rc=0 || rc=$?
has   "the queue outcome between them is not a re-entry" "$(line_of "$out" '^LIKELY-LOOP')" "LIKELY-LOOP 0901 from design to next: queue x2"
has   "and the spend is summed but decides nothing" "$(line_of "$out" '^TICKET')" "reentries=2 no_progress=2 usd_since_progress=2.50"

echo "0248 AC7 -- a verify pass starts a new window: nothing is carried across it"
lp_ac2 "$LP/ac7" none
{ cat "$LP/ac7.jsonl"
  oc 2026-11-29T13:00:00Z develop verify built "d3" '[]' 1.00
  oc 2026-11-29T14:00:00Z verify done pass "d4" '[]' 1.00
  oc 2026-11-29T15:00:00Z verify develop fail "d5" '[]' 0.25
} > "$LP/ac7.log"
out="$(loops --run "$LP/ac7.log" --repo "$LP/ac7")" && rc=0 || rc=$?
rc_is "exits 0" "$rc" 0
has   "TICKET counts one re-entry, in a window opened by the pass" "$(line_of "$out" '^TICKET')" "TICKET 0901 reentries=1 no_progress=1 usd_since_progress=1.25 window=pass"
hasnt "and no LIKELY-LOOP" "$out" "LIKELY-LOOP"

echo "0248 AC8 -- bounce_max marks REVIEW past it, progress or not; a malformed value exits 1"
base="$(lp_repo "$LP/ac8")"
: > "$LP/ac8.jsonl"
for n in 1 2 3; do
  lp_item "$LP/ac8" "AC1=cccc000$n" " " "round $n"
  sha="$(lp_commit "$LP/ac8" "round $n")"
  oc "2026-11-29T1$n:00:00Z" develop verify built "b$n" "[\"$sha\"]" 1.00 >> "$LP/ac8.jsonl"
  oc "2026-11-29T1$n:30:00Z" verify develop fail "v$n" '[]' 1.00 >> "$LP/ac8.jsonl"
done
printf 'gate_max_rows: 4\nbounce_max: 2   # attention\n' > "$LP/ac8-2.yml"
out="$(loops --run "$LP/ac8.jsonl" --repo "$LP/ac8" --config "$LP/ac8-2.yml")" && rc=0 || rc=$?
rc_is "exits 0" "$rc" 0
has   "REVIEW past bounce_max 2" "$(line_of "$out" '^REVIEW')" "REVIEW 0901 reentries 3 > bounce_max 2"
hasnt "every re-entry had progress: no LIKELY-LOOP" "$out" "LIKELY-LOOP"
printf 'bounce_max: 3\n' > "$LP/ac8-3.yml"
out="$(loops --run "$LP/ac8.jsonl" --repo "$LP/ac8" --config "$LP/ac8-3.yml")" && rc=0 || rc=$?
hasnt "three re-entries at bounce_max 3: no REVIEW (n > max, not >=)" "$out" "REVIEW"
printf 'bounce_max: 0\n' > "$LP/ac8-0.yml"
head -2 "$LP/ac8.jsonl" > "$LP/ac8-one.jsonl"
out="$(loops --run "$LP/ac8-one.jsonl" --repo "$LP/ac8" --config "$LP/ac8-0.yml")" && rc=0 || rc=$?
has   "bounce_max 0 marks the first re-entry" "$(line_of "$out" '^REVIEW')" "REVIEW 0901 reentries 1 > bounce_max 0"
out="$(loops --run "$LP/ac8-one.jsonl" --repo "$LP/ac8" --config "$LP/absent.yml")" && rc=0 || rc=$?
hasnt "an absent config means the default, 2: one re-entry is no REVIEW" "$out" "REVIEW"
rc_is "and an absent config still exits 0" "$rc" 0
mkdir -p "$LP/ac8/.tickets"; printf 'bounce_max: 0\n' > "$LP/ac8/.tickets/config.yml"
out="$(loops --run "$LP/ac8-one.jsonl" --repo "$LP/ac8")" && rc=0 || rc=$?
has   "--config defaults to <repo>/.tickets/config.yml" "$out" "REVIEW 0901 reentries 1 > bounce_max 0"
printf 'bounce_max: x\n' > "$LP/ac8-x.yml"
out="$(loops --run "$LP/ac8.jsonl" --repo "$LP/ac8" --config "$LP/ac8-x.yml")" && rc=0 || rc=$?
rc_is "bounce_max: x exits 1" "$rc" 1
has   "naming bounce_max, its file and the value" "$out" "bounce_max in $(native "$LP/ac8-x.yml") is not a whole number of 0 or more: x"
printf 'bounce_max: -1\n' > "$LP/ac8-neg.yml"
out="$(loops --run "$LP/ac8.jsonl" --repo "$LP/ac8" --config "$LP/ac8-neg.yml")" && rc=0 || rc=$?
rc_is "bounce_max: -1 exits 1" "$rc" 1
hasnt "and prints no signal" "$out" "TICKET"

echo "0248 AC9 -- ADDRESSED, NO-LOOPS, and the three refusals"
lp_ac2 "$LP/ac9" none
{ cat "$LP/ac9.jsonl"
  printf '{"event":"loop_addressed","ts":"2026-11-29T12:05:00Z","run":"r-loops","tickets":["0901"],"signal":"LIKELY-LOOP","action":"redispatch-design","reason":"SENTINEL-0248-reason"}\n'
} > "$LP/ac9.log"
out="$(loops --run "$LP/ac9.log" --repo "$LP/ac9")" && rc=0 || rc=$?
rc_is "exits 0" "$rc" 0
has   "prints ADDRESSED with its stamp and action" "$(line_of "$out" '^ADDRESSED')" "ADDRESSED 0901 2026-11-29T12:05:00Z redispatch-design"
{ oc 2026-11-29T10:00:00Z develop verify built "x" '[]' 1.00
  oc 2026-11-29T11:00:00Z verify done pass "y" '[]' 1.00
  printf '{"event":"headroom","stage":"verify","windows":{}}\n'; } > "$LP/none.jsonl"
out="$(loops --run "$LP/none.jsonl" --repo "$LP/ac9")" && rc=0 || rc=$?
rc_is "a log with no re-entries exits 0" "$rc" 0
if [ "$out" = "NO-LOOPS" ]; then ok "and prints NO-LOOPS and nothing else"; else bad "wanted only NO-LOOPS, got: $out"; fi
{ cat "$LP/ac9.jsonl"; printf '{"event":"outcome", truncated\n'; } > "$LP/bad.jsonl"
out="$(loops --run "$LP/bad.jsonl" --repo "$LP/ac9")" && rc=0 || rc=$?
rc_is "a malformed log line exits 1" "$rc" 1
has   "naming the line" "$out" "line 4"
out="$(loops --run "$LP/missing.jsonl" --repo "$LP/ac9")" && rc=0 || rc=$?
rc_is "an unreadable log exits 1" "$rc" 1
mkdir -p "$LP/not-git"
out="$(loops --run "$LP/ac9.log" --repo "$LP/not-git")" && rc=0 || rc=$?
rc_is "--repo at a non-git directory exits 1" "$rc" 1
out="$(loops --repo "$LP/ac9")" && rc=0 || rc=$?
rc_is "a missing --run exits 2" "$rc" 2
out="$(loops --run "$LP/ac9.log" --bogus x)" && rc=0 || rc=$?
rc_is "an unknown argument exits 2" "$rc" 2

echo "0248 AC10 -- a field FR13 does not list never reaches the output"
out="$(loops --run "$LP/ac9.log" --repo "$LP/ac9")" && rc=0 || rc=$?
hasnt "the escalation sentence is absent" "$out" "SENTINEL-0248-escalation"
hasnt "the loop_addressed reason is absent" "$out" "SENTINEL-0248-reason"
{ cat "$LP/ac9.log"; ev 2026-11-29T12:10:00Z note; printf '{"event":"dispatch","ts":"2026-11-29T12:11:00Z","stage":"develop","tickets":["0901"],"prompt":"SENTINEL-0248-prompt"}\n'
  printf '{"event":"loop_addressed","ts":"2026-11-29T12:12:00Z","tickets":["0901"],"action":"SENTINEL-0248-action said as a sentence"}\n'; } > "$LP/ac10.log"
out="$(loops --run "$LP/ac10.log" --repo "$LP/ac9")" && rc=0 || rc=$?
hasnt "a dispatch prompt is absent" "$out" "SENTINEL-0248-prompt"
hasnt "an event's free text is absent" "$out" "SENTINEL-0248-text"
hasnt "an action that is a sentence, not a word, is withheld" "$out" "SENTINEL-0248-action"
has   "and its ADDRESSED line still prints, marked withheld" "$out" "ADDRESSED 0901 2026-11-29T12:12:00Z (action withheld"

# --- 0240 -- effort: stage_effort: per stage, pinned on the dispatch --------------------------
EF="$FIX/effort"; mkdir -p "$EF"
printf 'project: Fixture\nstage_effort:\n  develop: high\n  verify: medium\n' > "$EF/high.yml"
printf 'project: Fixture\nstage_effort:\n  develop: extreme\n' > "$EF/bad.yml"
printf 'project: Fixture\nstage_effort:\n  develop: medium\n' > "$EF/noverify.yml"
printf 'project: Fixture\nstage_budget_usd:\n  develop: 6.05\n' > "$EF/none.yml"

echo "0240 AC1 -- effort prints the level stage_effort: names for the stage"
out="$("$TOOL" effort --stage develop --config "$EF/high.yml" 2>/dev/null)" && rc=0 || rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "high" ]; then ok "develop: high prints exactly high, exit 0"
else bad "0240 AC1 -- wanted 'high' exit 0, got '$out' exit $rc"; fi

echo "0240 AC2 -- a level the CLI does not accept is refused, naming the stage and the five levels"
"$TOOL" effort --stage develop --config "$EF/bad.yml" > "$EF/out" 2> "$EF/err" && rc=0 || rc=$?
if [ "$rc" -ne 0 ]; then ok "develop: extreme exits non-zero"; else bad "0240 AC2 -- develop: extreme exited 0"; fi
if [ ! -s "$EF/out" ]; then ok "and prints nothing on stdout"; else bad "0240 AC2 -- stdout was: $(cat "$EF/out")"; fi
for w in develop low medium high xhigh max; do
  if grep -q -- "$w" "$EF/err"; then ok "stderr names $w"; else bad "0240 AC2 -- stderr does not name $w: $(cat "$EF/err")"; fi
done

echo "0240 AC3 -- a stage the block does not name is refused, not defaulted"
"$TOOL" effort --stage verify --config "$EF/noverify.yml" > "$EF/out" 2> "$EF/err" && rc=0 || rc=$?
if [ "$rc" -ne 0 ]; then ok "verify, unnamed, exits non-zero"; else bad "0240 AC3 -- verify exited 0 with: $(cat "$EF/out")"; fi
if grep -q verify "$EF/err"; then ok "naming verify"; else bad "0240 AC3 -- stderr does not name verify: $(cat "$EF/err")"; fi
if [ ! -s "$EF/out" ]; then ok "with nothing on stdout"; else bad "0240 AC3 -- stdout was: $(cat "$EF/out")"; fi

echo "0240 AC4 -- with no stage_effort: block, effort prints inherit and says which key pins it"
"$TOOL" effort --stage develop --config "$EF/none.yml" > "$EF/out" 2> "$EF/err" && rc=0 || rc=$?
if [ "$rc" -eq 0 ]; then ok "exit 0"; else bad "0240 AC4 -- exit $rc: $(cat "$EF/err")"; fi
if [ "$(cat "$EF/out")" = "inherit" ]; then ok "stdout is exactly inherit"; else bad "0240 AC4 -- stdout was: $(cat "$EF/out")"; fi
if grep -q stage_effort "$EF/err"; then ok "stderr names stage_effort"; else bad "0240 AC4 -- stderr does not name stage_effort: $(cat "$EF/err")"; fi

echo "0240 AC6 -- both committed configs pin every stage at medium"
for cfg in "$ROOT/skills/queue/templates/config.yml" "$ROOT/.tickets/config.yml"; do
  for st in develop verify queue design retro; do
    out="$("$TOOL" effort --stage "$st" --config "$cfg" 2>/dev/null)" || out="(refused)"
    if [ "$out" = "medium" ]; then ok "${cfg#$ROOT/} $st is medium"
    else bad "0240 AC6 -- ${cfg#$ROOT/} $st printed: $out"; fi
  done
done

echo "0240 AC5 -- record's window table carries each window's Effort from its dispatch event"
E5="$FIX/e5"; mkdir -p "$E5"
cp -R "$W41/store" "$E5/store"
cat > "$E5/run.jsonl" <<JSON
{"ts":"2026-09-20T09:00:00Z","run":"r-e5","event":"scope_confirmed","tickets":["0101","0102"]}
{"ts":"2026-09-20T09:01:00Z","run":"r-e5","event":"dispatch","stage":"develop","session_id":"$SW1","effort":"high","tickets":["0101","0102"]}
{"ts":"2026-09-20T09:40:00Z","run":"r-e5","event":"outcome","stage":"develop","session_id":"$SW1","tickets":[{"id":"0101","verdict":"built","next":"verify","status":"ready"},{"id":"0102","verdict":"built","next":"verify","status":"ready"}]}
{"ts":"2026-09-20T09:41:00Z","run":"r-e5","event":"dispatch","stage":"verify","session_id":"$SW2","tickets":["0101","0102"]}
{"ts":"2026-09-20T10:00:00Z","run":"r-e5","event":"outcome","stage":"verify","session_id":"$SW2","tickets":[{"id":"0101","verdict":"pass","next":"done","status":"done"},{"id":"0102","verdict":"pass","next":"done","status":"done"}]}
{"ts":"2026-09-20T10:01:00Z","run":"r-e5","event":"sprint_ended"}
JSON
cp "$EMPTY" "$E5/ledger.md"
"$TOOL" record --ledger "$E5/ledger.md" --run "$E5/run.jsonl" --transcripts "$E5/store" \
  --measurement "$MEAS" --config "$CONF" --estimate-tickets 2 --estimate-active no-prior --estimate-elapsed no-prior --estimate-interruptions no-prior \
  --estimate-tokens 1 --estimate-usd 1.00 --estimate-source "$EST_SOURCE" >/dev/null 2>&1 || true
E5B="$(awk '/^## sprint /{s=1} s' "$E5/ledger.md")"
for want in '| Window | Stage | Elapsed min | Context tokens | USD | Effort |' \
            '| aaaaaaa1 | develop | 30.0 | 0 | 10.00 | high |' '| bbbbbbb2 | verify | 12.0 | 0 | 6.00 | unrecorded |'; do
  case "$E5B" in
    *"$want"*) ok "the block holds: $want" ;;
    *) bad "0240 AC5 -- the block does not hold: $want" ;;
  esac
done

# --- 0253 -- active and elapsed time, and interruptions -------------------------------------------
# A session-limit wait is not work. `limit_hit` to the next `resumed` is subtracted from active time
# and never from elapsed, and each `limit_hit` is one interruption. The fixtures put the wait in the
# middle (AC1) and at the end, unmatched (AC2), because those are the two shapes the subtraction has.
I53="$FIX/i53"; mkdir -p "$I53/store"
SID53="dddddddd-0000-0000-0000-000000000000"
mk_session "$SID53" develop 40000 > "$I53/store/$SID53.jsonl"
rec53() {  # rec53 <run log> <ledger>: record with every estimate flag, the new ones included
  "$TOOL" record --ledger "$2" --run "$1" --transcripts "$I53/store" \
    --measurement "$MEAS" --config "$CONF" --estimate-tickets 1 --estimate-active no-prior \
    --estimate-elapsed no-prior --estimate-interruptions no-prior \
    --estimate-tokens 1 --estimate-usd 1.00 --estimate-source "$EST_SOURCE" 2>&1
}
actual53() {  # actual53 <ledger> <figure>: the Actual cell of that figure's row
  awk -F'|' -v f="$2" '{ g=$2; gsub(/ /, "", g); if (g == f) { a=$4; gsub(/ /, "", a); print a } }' "$1"
}

echo "0253 AC1 -- a limit_hit to resumed wait is elapsed time and never active time"
cat > "$I53/ac1.jsonl" <<JSON
{"ts":"2026-11-29T00:00:00Z","run":"r-53a","event":"dispatch","stage":"develop","session_id":"$SID53","tickets":["0101"]}
{"ts":"2026-11-29T00:30:00Z","run":"r-53a","event":"limit_hit","stage":"develop","session_id":"$SID53"}
{"ts":"2026-11-29T01:30:00Z","run":"r-53a","event":"resumed","stage":"develop","session_id":"$SID53"}
{"ts":"2026-11-29T01:40:00Z","run":"r-53a","event":"sprint_ended"}
JSON
cp "$EMPTY" "$I53/ac1.md"
R53="$(rec53 "$I53/ac1.jsonl" "$I53/ac1.md" || true)"
for pair in active_min=40 elapsed_min=100 interruptions=1; do
  f="${pair%%=*}"; want="${pair#*=}"; got="$(actual53 "$I53/ac1.md" "$f")"
  if [ "$got" = "$want" ]; then
    ok "$f actual is $want"
  else
    bad "0253 AC1 -- $f actual is '$got', expected $want; record said: $(printf '%s' "$R53" | tr '\n' ' ' | cut -c1-200)"
  fi
done
if grep -qE '^\|[[:space:]]*wall_clock_min[[:space:]]*\|' "$I53/ac1.md"; then
  bad "0253 FR2 -- a new block still writes a wall_clock_min row"
else
  ok "and a new block writes no wall_clock_min row"
fi
# FR2's order, read from the block rather than restated: the six figure rows, in this order.
ORDER53="$(awk -F'|' 'NR>1 && /^\| [a-z_]+ \|/ { g=$2; gsub(/ /, "", g); printf "%s ", g }' "$I53/ac1.md")"
case "$ORDER53" in
  "tickets active_min elapsed_min interruptions tokens usd "*) ok "the block's figures are tickets, active, elapsed, interruptions, tokens, usd" ;;
  *) bad "0253 FR2 -- the block's figure rows read: $ORDER53" ;;
esac

# AC2 as written puts the limit_hit LAST, at 00:30, where FR1's "runs to the last event" subtracts
# nothing and active is 30 -- the same figure its red (the limit_hit ignored) gives, so that fixture
# cannot tell the rule from its absence. Sent to queue with proposed text (0253 Notes, 2026-12-02);
# this fixture is that proposal: the limit_hit at 00:20, a later event at 00:30, no resumed.
echo "0253 AC2 -- an unmatched limit_hit runs to the last event"
cat > "$I53/ac2.jsonl" <<JSON
{"ts":"2026-11-29T00:00:00Z","run":"r-53b","event":"dispatch","stage":"develop","session_id":"$SID53","tickets":["0101"]}
{"ts":"2026-11-29T00:20:00Z","run":"r-53b","event":"limit_hit","stage":"develop","session_id":"$SID53"}
{"ts":"2026-11-29T00:30:00Z","run":"r-53b","event":"sprint_ended","reason":"stopped"}
JSON
cp "$EMPTY" "$I53/ac2.md"
R53="$(rec53 "$I53/ac2.jsonl" "$I53/ac2.md" || true)"
for pair in active_min=20 interruptions=1; do
  f="${pair%%=*}"; want="${pair#*=}"; got="$(actual53 "$I53/ac2.md" "$f")"
  if [ "$got" = "$want" ]; then
    ok "$f actual is $want"
  else
    bad "0253 AC2 -- $f actual is '$got', expected $want; record said: $(printf '%s' "$R53" | tr '\n' ' ' | cut -c1-200)"
  fi
done

echo "0253 AC3 -- a legacy wall_clock_min is read as elapsed and never as active"
cat > "$I53/ac3.md" <<'MD'
# Sprint ledger

## sprint r-legacy -- ended 2026-09-01T14:00:00Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 2 | 2 | confirmed scope @ 2026-09-01T09:00:00Z |
| wall_clock_min | no prior | 60 | none @ 2026-09-01T09:00:00Z |
| tokens | 1 | 1 | fixture @ 2026-09-01T09:00:00Z |
| usd | 1.00 | 1.00 | fixture @ 2026-09-01T09:00:00Z |

## sprint r-new -- ended 2026-09-03T14:00:00Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 1 | 1 | confirmed scope @ 2026-09-03T09:00:00Z |
| active_min | no prior | 20 | none @ 2026-09-03T09:00:00Z |
| elapsed_min | no prior | 50 | none @ 2026-09-03T09:00:00Z |
| tokens | 1 | 1 | fixture @ 2026-09-03T09:00:00Z |
| usd | 1.00 | 1.00 | fixture @ 2026-09-03T09:00:00Z |
MD
E53="$("$TOOL" estimate --ledger "$I53/ac3.md" --measurement "$MEAS" --config "$CONF" --tickets 2 2>&1 || true)"
est53() { printf '%s\n' "$E53" | awk -v f="$1" '$1 == "ESTIMATE" && $2 == f { print $3 }'; }
for pair in elapsed_min=73 active_min=40; do
  f="${pair%%=*}"; want="${pair#*=}"; got="$(est53 "$f")"
  if [ "$got" = "$want" ]; then
    ok "estimate $f is $want"
  else
    bad "0253 AC3 -- estimate $f is '$got', expected $want; got: $(printf '%s' "$E53" | tr '\n' ' ' | cut -c1-240)"
  fi
done

echo "0253 AC4 -- a ledger holding no interruptions figure estimates none, labelled"
got="$(printf '%s\n' "$E53" | grep '^ESTIMATE  *interruptions ' || true)"
case "$got" in
  *"no prior"*) ok "the interruptions line is labelled no prior" ;;
  *) bad "0253 AC4 -- the interruptions line is not labelled no prior: '$got'" ;;
esac
# And it becomes derived the moment a block holds one: AC1's ledger holds interruptions 1 over 1.
E53B="$("$TOOL" estimate --ledger "$I53/ac1.md" --measurement "$MEAS" --config "$CONF" --tickets 2 2>&1 || true)"
got="$(printf '%s\n' "$E53B" | awk '$1 == "ESTIMATE" && $2 == "interruptions" { print $3 }')"
if [ "$got" = "2.00" ]; then
  ok "while a ledger recording 1 interruption over 1 ticket estimates 2.00 for two"
else
  bad "0253 FR4 -- interruptions from history is '$got', expected 2.00"
fi

echo "0253 FR5 -- the priors path says its usd excludes a resume's re-pay"
got="$(printf '%s\n' "$EST1" | grep '^ESTIMATE  *usd' || true)"
case "$got" in
  *"excludes resume re-pay"*) ok "the priors usd line names the omission" ;;
  *) bad "0253 FR5 -- the priors usd line does not say it excludes resume re-pay: $got" ;;
esac

echo "0253 FR6 -- --estimate-wall is gone"
OUT="$("$TOOL" record --ledger "$I53/ac1.md" --run "$I53/ac1.jsonl" --transcripts "$I53/store" \
  --measurement "$MEAS" --config "$CONF" --estimate-tickets 1 --estimate-wall no-prior \
  --estimate-tokens 1 --estimate-usd 1.00 --estimate-source "$EST_SOURCE" 2>&1)" && RC=0 || RC=$?
case "$RC:$OUT" in
  0:*) bad "0253 FR6 -- record still accepts --estimate-wall" ;;
  *"--estimate-wall"*) ok "record refuses --estimate-wall and names it" ;;
  *) bad "0253 FR6 -- the refusal does not name --estimate-wall: $(printf '%s' "$OUT" | cut -c1-160)" ;;
esac

# --- 0266 FR5/FR10 -- spend: live spend, crossing and liveness from a stage capture -------------
# Fixtures are authored, so every figure is exact. Calibration: one completed capture for model M
# whose modelUsage weighs 1000 (inputTokens x1) at costUSD 1.00 -- a rate of 0.001 per weighted
# token. A message of 100 output tokens (x5) is then USD 0.50, wherever it is repeated.
SP="$FIX/spend"; mkdir -p "$SP/runs" "$SP/empty" "$SP/other"
asst() { # id model input output [content-json]
  printf '{"type":"assistant","message":{"id":"%s","model":"%s","content":%s,"usage":{"input_tokens":%s,"cache_read_input_tokens":0,"cache_creation_input_tokens":0,"output_tokens":%s}}}\n' \
    "$1" "$2" "${5:-[]}" "$3" "$4"
}
printf '{"type":"result","total_cost_usd":1.00,"modelUsage":{"M":{"inputTokens":1000,"outputTokens":0,"cacheReadInputTokens":0,"cacheCreationInputTokens":0,"costUSD":1.00}}}\n' > "$SP/runs/done.out"
printf '{"type":"result","total_cost_usd":1.00,"modelUsage":{"N":{"inputTokens":1000,"outputTokens":0,"cacheReadInputTokens":0,"cacheCreationInputTokens":0,"costUSD":1.00}}}\n' > "$SP/other/done.out"
# below: ONE message emitted three times, as the stream repeats usage per content block. Deduped it
# is 0.50 against 1.00; summed per event it is 1.50 and crosses -- AC4's red.
{ asst msg_a M 0 100; asst msg_a M 0 100; asst msg_a M 0 100; } > "$SP/below.out"
# above: two distinct messages, 0.50 + 0.60.
{ asst msg_a M 0 100; asst msg_a M 0 100; asst msg_b M 600 0; } > "$SP/above.out"

echo "0266 AC4 -- spend dedupes usage per message.id and crosses only above the estimate"
got="$("$TOOL" spend "$SP/below.out" --estimate 1.00 --runs "$SP/runs" 2>&1 || true)"
case " $got " in
  *"spent_usd=0.5000 "*"crossed=no "*"basis=calibrated:1 "*) ok "a message repeated three times is counted once: 0.50, crossed=no" ;;
  *) bad "0266 AC4 -- below-estimate fixture read as: $got" ;;
esac
got="$("$TOOL" spend "$SP/above.out" --estimate 1.00 --runs "$SP/runs" 2>&1 || true)"
case " $got " in
  *"spent_usd=1.1000 "*"crossed=yes "*"basis=calibrated:1 "*) ok "two messages past the estimate read crossed=yes, basis=calibrated:1" ;;
  *) bad "0266 AC4 -- above-estimate fixture read as: $got" ;;
esac
case " $got " in
  *"tokens=700 "*) ok "tokens counts each message once (700)" ;;
  *) bad "0266 FR5 -- tokens is not the deduped sum 700: $got" ;;
esac

echo "0266 AC5 -- a final result is exact; no calibration is unknown; no capture is exit 2"
{ asst msg_a M 0 100; printf '{"type":"result","total_cost_usd":0.4321}\n'; } > "$SP/final.out"
got="$("$TOOL" spend "$SP/final.out" --estimate 1.00 --runs "$SP/empty" 2>&1 || true)"
case " $got " in
  *"spent_usd=0.4321 "*"crossed=no "*"basis=final "*) ok "a capture holding a result reports its total_cost_usd, basis=final" ;;
  *) bad "0266 AC5 -- final capture read as: $got" ;;
esac
got="$("$TOOL" spend "$SP/above.out" --estimate 1.00 --runs "$SP/empty" 2>&1)" && rc=0 || rc=$?
case "$rc: $got " in
  "0:"*"spent_usd=unknown "*"crossed=unknown "*"basis=uncalibrated "*) ok "no completed capture: crossed=unknown, basis=uncalibrated, exit 0" ;;
  *) bad "0266 AC5 -- an empty runs directory read as rc=$rc: $got" ;;
esac
got="$("$TOOL" spend "$SP/above.out" --estimate 1.00 --runs "$SP/other" 2>&1)" && rc=0 || rc=$?
case "$rc: $got " in
  *"basis=uncalibrated "*) ok "a completed capture for another model does not calibrate this one" ;;
  *) bad "0266 FR5 -- another model's capture calibrated model M: rc=$rc: $got" ;;
esac
got="$("$TOOL" spend "$SP/absent.out" --estimate 1.00 --runs "$SP/runs" 2>&1)" && rc=0 || rc=$?
if [ "$rc" = 2 ]; then
  ok "a missing capture exits 2"
else
  bad "0266 AC5 -- a missing capture exited $rc: $got"
fi

echo "0266 AC6 -- open_tool names the last tool_use with no tool_result"
USE_BASH='[{"type":"tool_use","id":"t1","name":"Bash","input":{}}]'
USE_READ='[{"type":"tool_use","id":"t2","name":"Read","input":{}}]'
RES1='{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"t1","content":"x"}]}}'
RES2='{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"t2","content":"x"}]}}'
{ asst m1 M 0 1 "$USE_BASH"; printf '%s\n' "$RES1"; asst m2 M 0 1 "$USE_READ"; } > "$SP/open.out"
got="$("$TOOL" spend "$SP/open.out" --estimate 1.00 --runs "$SP/runs" 2>&1 || true)"
case " $got " in
  *"open_tool=Read "*) ok "an unanswered Read is the open tool" ;;
  *) bad "0266 AC6 -- the unanswered tool_use is not named: $got" ;;
esac
{ asst m1 M 0 1 "$USE_BASH"; printf '%s\n' "$RES1"; asst m2 M 0 1 "$USE_READ"; printf '%s\n' "$RES2"; } > "$SP/closed.out"
got="$("$TOOL" spend "$SP/closed.out" --estimate 1.00 --runs "$SP/runs" 2>&1 || true)"
case " $got " in
  *"open_tool=- "*) ok "every tool_use answered: open_tool=-" ;;
  *) bad "0266 AC6 -- an all-answered capture reads: $got" ;;
esac
touch -d '@1' "$SP/closed.out" 2>/dev/null || touch -t 197001010000 "$SP/closed.out"
got="$("$TOOL" spend "$SP/closed.out" --estimate 1.00 --runs "$SP/runs" 2>&1 || true)"
q="$(printf '%s' "$got" | sed -n 's/.*quiet_s=\([0-9]*\).*/\1/p')"
if [ -n "$q" ] && [ "$q" -gt 600 ]; then
  ok "quiet_s is the capture's age by mtime ($q s)"
else
  bad "0266 FR5 -- quiet_s does not follow the capture's mtime: $got"
fi

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
TALLIED=1
[ "$FAIL" -eq 0 ]
