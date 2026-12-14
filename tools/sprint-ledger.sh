#!/bin/sh
#
# The sprint estimate ledger: write an estimate before the work, pair it with the actual after,
# and derive the next estimate from what accumulated (0135).
#
# WHY THIS IS A SCRIPT AND NOT PROSE IN THE SKILL. Every other cost figure in this repo is an
# actual. An estimate that is never scored cannot improve, and a supervisor asked to score one by
# hand writes down the half it remembers. The two modes here are the two halves:
#
#   estimate   what this sprint is expected to cost, in tickets, active and elapsed minutes,
#              interruptions, tokens and dollars, derived from LEDGER.md's recorded actuals where
#              any exist and from MEASUREMENT.md's per-skill table where none do. A figure with no
#              prior on either side is LABELLED as having none rather than printed like a derived
#              one -- the three time figures are exactly that, because MEASUREMENT.md records no
#              elapsed time and no interruption at all (0253).
#
#   record     the same six figures as actuals, appended to LEDGER.md beside the estimate, plus
#              the three model checks the ledger exists to make falsifiable: a develop gate's
#              observed cost against config.yml's linear prediction for that ticket count, verify
#              cost per ticket for batched and unbatched sessions, findings parked, and one DESIGN
#              line per design session -- concurrent or sequential by the log's own windows (0134).
#
# PROVENANCE IS THE POINT, NOT A DECORATION. Every figure carries the source it was read from and
# the stamp it was true at, and BOTH SIDES OF EVERY RATIO carry one. A pinned numerator over a live
# denominator decays silently while the arithmetic on the page stays self-consistent and every
# citation still resolves -- the defect MEASUREMENT.md shipped and 0051 repaired. That is why a
# ratio is written as three lines here and never as one.
#
# PRIVACY (0135's data-privacy NFR, and 0026's before it): the ledger is committed to a public
# repo. This reads run logs and, through tools/harvest-usage.sh, full conversation transcripts, and
# it emits ONLY aggregate numbers, stage names, file paths it was given, session-id prefixes, and
# the titles DONE.md already tracks for the tickets the run closed (0041 AC1).
# It never reads or prints message text. tests/sprint-ledger.test.sh asserts both halves against a
# fixture transcript carrying a sentinel string.
#
# TIME COMES FROM THE RUN LOG'S OWN TIMESTAMPS AND NOTHING IS ADDED TO PRODUCE IT. Every event
# already carries a UTC stamp, and the first and last of them bracket the run: that is elapsed time.
# Active time is elapsed less each `limit_hit` to `resumed` wait, which sprint Step 7 already logs
# (0253) -- a session-limit wait is not work, and counting it as work inflated every later estimate. The key is
# read as `ts`, `at` or `timestamp` because the skill's Step 5 requires a stamp and does not name
# the field; pinning a fourth name here would be new instrumentation, which FR2 forbids.
#
# Usage:
#   tools/sprint-ledger.sh estimate --ledger <LEDGER.md> --measurement <MEASUREMENT.md>
#                                   --config <config.yml> --tickets N
#                                   [--develop-gates N] [--verify-sessions N] [--retro] [--queue]
#
#   tools/sprint-ledger.sh tail-cap  --findings N --threshold N --base-cap X
#              a tail stage's estimate (spend or time) scaled by the findings buffer; the name is
#              historical -- the figure is an estimate the supervisor judges at, never a kill (0266)
#
#   tools/sprint-ledger.sh effort    --stage <stage> --config <config.yml>
#              the stage's stage_effort: level, or `inherit` where the config has no such block
#              (0240); refuses a stage the block omits or a level the CLI does not accept
#
#   tools/sprint-ledger.sh reading   --stream <stage stdout> --stage <stage> --session <id>
#                                   [--now <ISO-8601 UTC>]
#              one run-log `headroom` event from a stream-json capture (0234 FR18)
#
#   tools/sprint-ledger.sh outcome   --stream <stage stdout>
#              the stage outcome: the stream's last result line's structured_output (0234 FR18)
#
#   tools/sprint-ledger.sh envelope  --run <run-log.jsonl> --stage <stage> [--now <ISO-8601 UTC>]
#              CONTINUE (exit 0) or WAIT ... resume after <iso> (exit 3) on the account's
#              headroom before a dispatch; never a stop on budget or deadline (0234 FR19)
#
#   tools/sprint-ledger.sh record   --ledger <LEDGER.md> --run <run-log.jsonl>
#                                   --transcripts <dir> --measurement <MEASUREMENT.md>
#                                   --config <config.yml>
#                                   --estimate-tickets N --estimate-active <N|no-prior>
#                                   --estimate-elapsed <N|no-prior>
#                                   --estimate-interruptions <N|no-prior>
#                                   --estimate-tokens N --estimate-usd N
#                                   --estimate-source <string>
#                                   [--done <DONE.md>]   default: DONE.md beside --ledger
#              or, in place of every --estimate-* flag, --no-estimate '<reason>' (0260): a run that
#              logged no estimate still records its actuals, each Estimate cell reading `absent`
#
#   tools/sprint-ledger.sh spend     <capture> --estimate <usd> [--runs <dir>]
#              one key=value line (0266 FR5): spent_usd, estimate_usd, crossed (yes/no/unknown),
#              basis (final | calibrated:<n> | uncalibrated | no-usage), tokens, quiet_s, open_tool.
#              Read at each sprint Step 7 checkpoint; exit 2 on a missing or unreadable capture.
#
#   tools/sprint-ledger.sh loops     --run <run-log.jsonl> [--repo <checkout>] [--config <config.yml>]
#              the loop signals (0244 S1, 0248): per ticket, its re-entries in its window, the
#              no-progress runs among them (LIKELY-LOOP), its last progress, the loop_addressed
#              events naming it, and a REVIEW mark past bounce_max. Read-only; the signals decide
#              nothing and never set the exit code -- 0 whenever the log was read, 1 on a malformed
#              log, a --repo that is not a git checkout or a malformed bounce_max, 2 on usage.
#              --repo defaults to the current directory, --config to <repo>/.tickets/config.yml.
#
# Requires: sh and python3. No packages -- consistent with tools/harvest-usage.sh.

set -eu

if [ $# -lt 1 ]; then
  echo "usage: $0 estimate|record|tail-cap|effort|reading|outcome|envelope|loops|spend ..." >&2
  exit 2
fi

HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"

export PYTHONUTF8=1
exec python3 - "$HERE" "$@" <<'PY'
import json, os, re, subprocess, sys
from datetime import datetime, timezone

sys.stdout.reconfigure(newline="\n")

HERE = sys.argv[1]
HARVEST = os.path.join(HERE, "harvest-usage.sh")

FIGURES = ["tickets", "active_min", "elapsed_min", "interruptions", "tokens", "usd"]
# 0253: the three time figures. A session-limit wait is elapsed time and never active time, so the
# one `wall_clock_min` a block once held is split, and each `limit_hit` counts as an interruption.
TIME_FIGURES = ("active_min", "elapsed_min", "interruptions")
# 0253 FR3: a block recorded before the split holds `wall_clock_min`, which was first-to-last event
# and so included every wait. It is read back as `elapsed_min` and never as `active_min`, so the
# committed blocks stay readable without being rewritten.
LEGACY_FIGURES = {"wall_clock_min": "elapsed_min"}
# 0166: retro and queue are priced from MEASUREMENT.md by `estimate` on top of the ledger's
# per-ticket mean, so a `record` that summed them INTO that mean made every later estimate pay for
# them twice. They are recorded as figures of their own instead. Not in FIGURES: these are actuals
# with no estimate flag behind them, and adding them there would make `record` refuse for want of
# an --estimate-tail-usd nobody supplies.
TAIL_STAGES = ("retro", "queue")
TAIL_FIGURES = ["tail_tokens", "tail_usd"]
LEDGER_FIGURES = FIGURES + TAIL_FIGURES + list(LEGACY_FIGURES)
NO_PRIOR = "no prior"
# 0260: the Estimate cell of a run recorded with `--no-estimate`. A different fact from NO_PRIOR --
# that one says no ledger history existed to estimate from, this one says no estimate was made --
# and never a number, since a figure nobody estimated is exactly what 0135 refuses to forge.
ABSENT = "absent"
# Every character a generated ledger line may hold -- tests/sprint-ledger.test.sh's privacy guard.
LEDGER_CHARSET = r"^[A-Za-z0-9 .,%|:@/_#()=-]*$"
# How much of a failed harvest's own output a refusal quotes back. Bounded because harvest
# output is unbounded, and wide enough to carry a changed header line, which is the likeliest
# cause of an unparsable TOTAL.
HARVEST_QUOTE_CHARS = 300


def die(msg):
    sys.exit("sprint-ledger: %s" % msg)


def now_stamp():
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


# --- MEASUREMENT.md -----------------------------------------------------------------------------
# The per-skill table is the prior for everything but wall-clock. Both halves of each mean come
# from the SAME row -- cost and sessions, turns and sessions -- so neither side of the division can
# go stale while the other does not.
SKILL_ROW = re.compile(
    r"^\|\s*(develop|verify|queue|retro|design)\s*\|\s*([\d,]+)\s*\|\s*([\d,]+)\s*\|"
    r"\s*\$?([\d.,]+)\s*\|\s*\$?([\d.,]+)\s*\|\s*([\d,]+)\s*\|")


def num(s):
    return float(s.replace(",", "").replace("$", ""))


def read_measurement(path):
    """{stage: {usd_per_session, turns_per_session, ctx_per_turn}}, plus the record's own stamp."""
    if not os.path.exists(path):
        die("no measurement record at %s" % path)
    text = open(path, errors="replace").read()
    m = re.search(r"Recorded\s+(\d{4}-\d{2}-\d{2})", text)
    stamp = m.group(1) if m else "unstamped"
    stages = {}
    for line in text.splitlines():
        m = SKILL_ROW.match(line)
        if not m:
            continue
        stage, sessions, turns, cost, _cost_per_turn, ctx_per_turn = m.groups()
        if stage in stages:          # the first table wins; later ones restate it
            continue
        sessions, turns = num(sessions), num(turns)
        if sessions <= 0:
            continue
        stages[stage] = {
            "usd_per_session": num(cost) / sessions,
            "turns_per_session": turns / sessions,
            "ctx_per_turn": num(ctx_per_turn),
        }
    if not stages:
        die("no per-skill table found in %s" % path)
    return stages, "MEASUREMENT.md per-skill table, recorded %s" % stamp


# --- config.yml ---------------------------------------------------------------------------------
def read_config(path):
    """stage_budget_usd's base and per_extra_ticket, and the stamp its comment carries."""
    if not os.path.exists(path):
        die("no config at %s" % path)
    text = open(path, errors="replace").read()
    m = re.search(r"as at\s+(\d{4}-\d{2}-\d{2})", text)
    stamp = m.group(1) if m else "unstamped"
    base, extra = {}, {}
    section = None
    for line in text.splitlines():
        if re.match(r"^stage_budget_usd:", line):
            section = "base"
            continue
        if section and re.match(r"^\S", line):
            section = None
            continue
        if section is None:
            continue
        if re.match(r"^\s+per_extra_ticket:", line):
            section = "extra"
            continue
        m = re.match(r"^\s+(\w+):\s*([\d.]+)", line)
        if m:
            (extra if section == "extra" else base)[m.group(1)] = float(m.group(2))
    return base, extra, "config.yml stage_budget_usd, as at %s" % stamp


# --- LEDGER.md ----------------------------------------------------------------------------------
# A recorded sprint is a `## sprint` heading followed by a four-row table. Read back as
# {figure: actual}; a figure whose actual is not a number is simply absent, which is how a sprint
# that could not measure something stays a legitimate row rather than poisoning the mean.
def read_ledger(path):
    if not os.path.exists(path):
        return []
    sprints, current = [], None
    for line in open(path, errors="replace"):
        if line.startswith("## sprint "):
            current = {}
            sprints.append(current)
            continue
        if current is None:
            continue
        m = re.match(r"^\|\s*(\w+)\s*\|([^|]*)\|([^|]*)\|", line)
        if not m:
            continue
        figure, _est, actual = m.group(1), m.group(2).strip(), m.group(3).strip()
        if figure not in LEDGER_FIGURES:
            continue
        try:
            value = float(actual)
        except ValueError:
            continue
        figure = LEGACY_FIGURES.get(figure, figure)
        current.setdefault(figure, value)
    return [s for s in sprints if s]


# --- the estimate -------------------------------------------------------------------------------
def estimate(opts):
    stages, meas_src = read_measurement(opts["measurement"])
    sprints = read_ledger(opts["ledger"])
    stamp = now_stamp()
    tickets = opts["tickets"]
    gates = opts["develop_gates"]
    verify_sessions = opts["verify_sessions"]

    # Per-ticket means from the recorded history. Both sides of the division are read from the same
    # set of sprint blocks at the same moment, so neither can be pinned while the other is live.
    hist = {}
    total_tickets = sum(s.get("tickets", 0) for s in sprints if "tickets" in s)
    if sprints and total_tickets > 0:
        for figure in TIME_FIGURES + ("tokens", "usd"):
            have = [s for s in sprints if figure in s and "tickets" in s]
            denom = sum(s["tickets"] for s in have)
            if have and denom > 0:
                hist[figure] = sum(s[figure] for s in have) / denom
    # 0166 FR4: the label describes the blocks the MEANS USED, never every block read. `len(sprints)`
    # counted any block with one numeric figure, so a block the means dropped for having no ticket
    # count was still advertised as history the figure rested on.
    used = [s for s in sprints if "tickets" in s]
    excluded = len(sprints) - len(used)
    ledger_src = "LEDGER.md %d recorded sprint(s) over %d ticket(s)" % (
        len(used), int(total_tickets))
    if excluded:
        ledger_src += ", %d excluded (no ticket count)" % excluded
    # FR3: a block recorded before the tail split still counts -- dropping pre-split history would
    # leave most estimates with none at all -- but its mean still has whatever tail that sprint ran
    # buried inside it, so the count is named rather than silently carried.
    predate = sum(1 for s in used if not any(f in s for f in TAIL_FIGURES))
    if predate:
        ledger_src += ", %d predate the tail split" % predate

    lines = []

    def emit(figure, value, source):
        if value is None:
            lines.append("ESTIMATE  %-15s %-12s source: %s @ %s" % (figure, NO_PRIOR, source, stamp))
        elif figure in ("tickets", "tokens", "active_min", "elapsed_min"):
            lines.append("ESTIMATE  %-15s %-12d source: %s @ %s" % (figure, round(value), source, stamp))
        else:
            lines.append("ESTIMATE  %-15s %-12.2f source: %s @ %s" % (figure, value, source, stamp))

    emit("tickets", tickets, "confirmed scope")

    # 0253 FR4: the time figures come from the ledger or nowhere. MEASUREMENT.md records no elapsed
    # time and no interruption, so a figure no block holds is labelled rather than guessed: a
    # proposal showing derived figures where one is invented is worse than one with an admission.
    for figure in TIME_FIGURES:
        if figure in hist:
            emit(figure, hist[figure] * tickets, ledger_src)
        else:
            emit(figure, None, "none -- MEASUREMENT.md records no %s and LEDGER.md holds no recorded "
                 "actual" % figure)

    plan = [("develop", gates, tickets - gates),
            ("verify", verify_sessions, tickets - verify_sessions)]
    tail = [("retro", 1, 0)] if opts["retro"] else []
    if opts["queue"]:
        tail.append(("queue", 1, 0))

    # The ledger's per-ticket mean prices tickets and nothing else, so the tail sessions are always
    # added from MEASUREMENT.md. Replacing the whole figure with the ledger's printed a derived-looking
    # `tokens 0` for a run dispatching retro and queue (0152). Each part that contributed is named.
    tail_src = "%s for %s" % (meas_src, ", ".join(stage for stage, _, _ in tail))
    for figure in ("tokens", "usd"):
        tail_total = prior_total(figure, stages, tail)
        if figure not in hist:
            # 0253 FR5: ledger history is harvested by session id, so it carries both legs of a
            # resumed session and a resume's context re-pay with them. The priors carry neither, and
            # no prior records the re-pay, so the omission is named rather than priced.
            src = meas_src + ", excludes resume re-pay" if figure == "usd" else meas_src
            emit(figure, prior_total(figure, stages, plan) + tail_total, src)
        elif not tail:
            emit(figure, hist[figure] * tickets, ledger_src)
        elif tickets <= 0:
            emit(figure, tail_total, tail_src)
        else:
            emit(figure, hist[figure] * tickets + tail_total,
                 "%s for %d ticket(s) + %s" % (ledger_src, tickets, tail_src))

    return "\n".join(lines)


def prior_total(figure, stages, plan):
    """What `plan` costs at MEASUREMENT.md's per-session means. `plan` is (stage, sessions, extra
    tickets): a gate's saving is the startup floor and not the work, so a ticket beyond the first
    is charged at the same mean rather than at nothing."""
    total = 0.0
    for stage, n_sessions, n_extra in plan:
        s = stages.get(stage)
        if not s:
            continue
        per_session = (s["usd_per_session"] if figure == "usd"
                       else s["ctx_per_turn"] * s["turns_per_session"])
        total += per_session * (max(n_sessions, 0) + max(n_extra, 0))
    return total


# --- the run log --------------------------------------------------------------------------------
TS_KEYS = ("ts", "at", "timestamp")


def read_run(path):
    if not os.path.exists(path):
        die("no run log at %s" % path)
    events = []
    for line in open(path, errors="replace"):
        line = line.strip()
        if not line:
            continue
        try:
            events.append(json.loads(line))
        except ValueError:
            # A log being appended to right now ends in a partial line. Losing the event in flight
            # is better than a harvest of a live run that cannot run at all.
            continue
    if not events:
        die("run log %s carries no events" % path)
    return events


def stamps_of(events):
    out = []
    for e in events:
        for k in TS_KEYS:
            if isinstance(e.get(k), str):
                out.append(e[k])
                break
    return out


def parse_ts(s):
    return datetime.strptime(s.replace("Z", "+0000"), "%Y-%m-%dT%H:%M:%S%z")


def time_figures(events):
    """0253 FR1: (elapsed, active, interruptions, waited) in minutes, or Nones where the log holds
    under two parsable stamps. Elapsed is last event less first. Active is elapsed less every
    interval from a `limit_hit` to the next `resumed`; an unmatched `limit_hit` runs to the last
    event. Each `limit_hit` is one interruption, matched or not."""
    stamped = []
    for e in events:
        for k in TS_KEYS:
            if isinstance(e.get(k), str):
                try:
                    stamped.append((parse_ts(e[k]), e.get("event")))
                except ValueError:
                    return None, None, None, None
                break
    if len(stamped) < 2:
        return None, None, None, None
    stamped.sort(key=lambda p: p[0])
    first, last = stamped[0][0], stamped[-1][0]
    interruptions, waited, hit = 0, 0.0, None
    for at, name in stamped:
        if name == "limit_hit":
            interruptions += 1
            if hit is None:
                hit = at
        elif name == "resumed" and hit is not None:
            waited += (at - hit).total_seconds()
            hit = None
    if hit is not None:
        waited += (last - hit).total_seconds()
    elapsed = (last - first).total_seconds() / 60.0
    return elapsed, elapsed - waited / 60.0, interruptions, waited / 60.0


def ticket_ids(entry):
    """A run log writes `tickets` either as ids or as outcome objects. Both are read, because the
    supervisor's own fixtures in tests/sprint.test.sh already use both shapes."""
    out = []
    for t in entry.get("tickets") or []:
        if isinstance(t, str):
            out.append(t)
        elif isinstance(t, dict) and isinstance(t.get("id"), str):
            out.append(t["id"])
    return out


def sessions_of(events):
    """[(stage, session_id, [ticket ids])] in dispatch order, one per stage session.

    0173: a session exists because it was DISPATCHED, never because an outcome claimed one. The
    supervisor pre-assigns --session-id so the transcript path is a dispatch-time fact, and a stage
    that returns a different id is naming a session with no transcript -- built from any event
    carrying the field, that phantom became a second row, a second GATE line and a harvest of
    USD 0.00 beside the real one (run-20260920T222013Z). Over-counting sessions is the direction
    that corrupts a per-session mean."""
    out, seen = [], set()
    for e in events:
        if e.get("event") != "dispatch":
            continue
        sid = e.get("session_id")
        if not isinstance(sid, str) or sid in seen:
            continue
        seen.add(sid)
        out.append([e.get("stage"), sid, ticket_ids(e)])
    # An outcome names the tickets a dispatch may only have predicted; the later, truer list wins.
    # Matched on the DISPATCH id alone: an outcome naming anything else is reported by
    # session_mismatches() and updates nothing.
    by_sid = {row[1]: row for row in out}
    for e in outcomes_of(events):
        ids = ticket_ids(e)
        row = by_sid.get(e.get("session_id"))
        if row and ids:
            row[2] = ids
    return out


def session_mismatches(events):
    """[(stage, dispatched id, returned id)] where a stage's outcome named a session its dispatch
    did not. Reported rather than dropped: a phantom silently discarded and a run that never had
    one look identical, and the disagreement is a real fact about the run (0173 FR2)."""
    dispatched = {}
    for e in events:
        if e.get("event") == "dispatch" and isinstance(e.get("session_id"), str):
            dispatched.setdefault(e.get("stage"), []).append(e["session_id"])
    known = {sid for ids in dispatched.values() for sid in ids}
    out = []
    for e in outcomes_of(events):
        sid = e.get("session_id")
        if not isinstance(sid, str) or sid in known:
            continue
        stage = e.get("stage")
        for_stage = dispatched.get(stage) or ["none"]
        out.append((stage, for_stage[0], sid))
    return out


def outcomes_of(events):
    return [e for e in events
            if e.get("event") == "outcome" and isinstance(e.get("session_id"), str)]


def windows_of(events, stage):
    """{ticket id: [start, end or None]} for one stage, a dispatch paired with its outcome by stage
    and ticket id (0134 FR8). The first dispatch opens a window and the first outcome after it
    closes it; an unparsable stamp contributes nothing rather than a guessed time."""
    out = {}
    for e in events:
        if e.get("stage") != stage or e.get("event") not in ("dispatch", "outcome"):
            continue
        stamp = next((e[k] for k in TS_KEYS if isinstance(e.get(k), str)), None)
        try:
            at = parse_ts(stamp) if stamp else None
        except ValueError:
            at = None
        if at is None:
            continue
        for tid in ticket_ids(e):
            if e["event"] == "dispatch":
                out.setdefault(tid, [at, None])
            elif tid in out and out[tid][1] is None:
                out[tid][1] = at
    return out


def concurrency(window, develop_windows):
    """`concurrent`, `sequential`, or -- where either answer would be a guess -- `concurrency not
    measured` (0134 AC7). A killed session has no end, so it enters neither population. An
    unanswered develop window that opened before the design session ended could have overlapped
    it, so it makes the answer unknown rather than sequential; a definite overlap still wins."""
    if not window or window[1] is None:
        return "concurrency not measured"
    start, end = window
    unknown = False
    for d_start, d_end in develop_windows:
        if d_end is None:
            unknown = unknown or d_start < end
        elif d_start < end and start < d_end:
            return "concurrent"
    return "concurrency not measured" if unknown else "sequential"


def harvest(transcripts, session_ids):
    """What one harvest measured over exactly these sessions, as
    {usd, ctx, turns, unpriced}. Shelling out rather than reimporting the pricing: two copies of
    the rate table is the divergence a single source exists to prevent.

    0162: `unpriced` is read as well as the TOTAL row, and it is the reason this returns a mapping
    rather than a pair. A turn on a model with no published rate contributes to NEITHER the cost
    nor the turns column, so an all-unpriced harvest is a TOTAL row of zeros that reads exactly
    like a measured zero -- and then feeds the per-ticket mean of every later estimate. The caller
    cannot tell the two apart without the count, and the count is on its own line."""
    if not session_ids:
        return {"usd": 0.0, "ctx": 0, "turns": 0, "unpriced": 0}
    cmd = ["sh", HARVEST, transcripts]
    for sid in session_ids:
        cmd += ["--session", sid]
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    except OSError as exc:
        die("could not run %s: %s" % (HARVEST, exc))
    # Both of these once returned (0.0, 0), which is worse than refusing: the row below cites
    # harvest-usage.sh as the source of a number harvest-usage.sh never produced, and a false
    # citation is exactly the silent decay FR8 and this file's preamble exist to prevent.
    # NOT the empty store -- a real directory holding none of the run's sessions makes
    # harvest-usage.sh exit 0 with a TOTAL line reading 0.00, which is a MEASURED zero and is
    # recorded as one. Only a non-zero exit or an unparsable stdout reaches a die() here.
    if proc.returncode != 0:
        die("%s failed (exit %d) over %s: %s"
            % (os.path.basename(HARVEST), proc.returncode, transcripts,
               (proc.stderr or "").strip() or "no stderr"))
    unpriced = 0
    for line in proc.stdout.splitlines():
        u = re.match(r"^UNPRICED turns on a model with no published rate:\s*(\d+)", line)
        if u:
            unpriced = int(u.group(1))
    for line in proc.stdout.splitlines():
        m = re.match(
            r"^TOTAL\s*\|\s*\d+\s*\|\s*(\d+)\s*\|\s*([\d.]+)\s*\|\s*[\d.]+\s*\|\s*(\d+)", line)
        if m:
            return {"usd": float(m.group(2)), "ctx": int(m.group(3)),
                    "turns": int(m.group(1)), "unpriced": unpriced}
    # The output is quoted, not just counted: "printed no parsable TOTAL line" is unactionable on
    # its own, and a format change is the likeliest cause. Newlines collapse so the whole refusal
    # stays one line, and it is truncated because harvest output is unbounded.
    shown = "; ".join(proc.stdout.split("\n")).strip()
    die("%s exit 0 over %s but printed no parsable TOTAL line; its output was: %s"
        % (os.path.basename(HARVEST), transcripts, shown[:HARVEST_QUOTE_CHARS] or "empty"))


def windows(transcripts, session_ids):
    """{session-id prefix: (elapsed minutes, context tokens, usd)} from harvest-usage.sh
    --by-session (0041 FR11): per-window time is the transcript's, and harvest-usage.sh owns it.
    An unpriced window maps to None, so it is labelled rather than written as a zero."""
    if not session_ids:
        return {}
    cmd = ["sh", HARVEST, transcripts, "--by-session"]
    for sid in session_ids:
        cmd += ["--session", sid]
    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if proc.returncode != 0:
        die("%s --by-session failed (exit %d) over %s"
            % (os.path.basename(HARVEST), proc.returncode, transcripts))
    rows, inside = {}, False
    for line in proc.stdout.splitlines():
        if line.startswith("SESSION ") and "ELAPSED MIN" in line:
            inside = True
            continue
        cells = [c.strip() for c in line.split("|")]
        if not inside or len(cells) != 6:
            continue
        sid, _skill, _turns, elapsed, ctx, usd = cells
        rows[sid] = None if usd == "unpriced" else (float(elapsed), int(ctx), float(usd))
    return rows


def closed_tickets(events):
    """[(id, verdict)] the run's outcome events closed: a ticket entry left at `next: done` or
    `status: done`, in the order the outcomes reported them, with the verdict that closing entry
    carried (0041 FR1)."""
    closed = []
    for e in events:
        if e.get("event") != "outcome":
            continue
        for t in e.get("tickets") or []:
            if not isinstance(t, dict):
                continue
            done = t.get("next") == "done" or t.get("status") == "done"
            if done and t.get("id") not in [cid for cid, _v in closed]:
                closed.append((t.get("id"), t.get("verdict")))
    return closed


def done_titles(path):
    """{id: title} from DONE.md's table. A title is the project's own record, read from disk and
    never from a session (0041 FR1); a missing file is an empty map, labelled per ticket below."""
    if not os.path.exists(path):
        return {}
    titles = {}
    for line in open(path, errors="replace"):
        m = re.match(r"^\|\s*(\d{4})\s*\|([^|]*)\|", line)
        if m:
            titles[m.group(1)] = m.group(2).strip()
    return titles


def in_ledger_set(text):
    """Whether a value read from disk may be written as it stands. The set is the one the privacy
    guard holds every generated line to; anything outside it is labelled, never rewritten."""
    return isinstance(text, str) and re.match(LEDGER_CHARSET, text) is not None


def closed_ticket_pair(path):
    """MEASUREMENT.md's whole-run and develop-and-verify cost per closed ticket, with the as-at
    date its own section states -- read at record time, never copied (0041 FR5)."""
    text = open(path, errors="replace").read() if os.path.exists(path) else ""
    m = re.search(r"^### Cost per closed ticket$(.*?)(?=^### |\Z)", text, re.M | re.S)
    section = m.group(1) if m else ""
    figures = re.findall(r"\$([\d.]+) per closed ticket", section)
    asat = re.search(r"as at (\d{4}-\d{2}-\d{2})", section)
    if len(figures) < 2:
        return None
    return figures[0], figures[1], asat.group(1) if asat else "an unstated date"


def labelled(h):
    """(usd, context tokens, note) for one harvest, with 0162's unpriced label already applied.

    Nothing priced and turns that could not be priced: the figures were not measured, so they are
    labelled rather than written as the zeros they would otherwise be -- read_ledger skips a cell
    it cannot parse as a number, which is what makes the label safe. Some priced and some not: keep
    what was measured and say what it is missing. Neither branch is reached when unpriced is 0,
    which leaves the EMPTY STORE case -- a real directory holding none of these sessions --
    recording its measured zero exactly as before (0162 FR5).

    One function rather than two copies because 0166 gave the tail its own harvest, and an
    unpriced tail is as silent a zero as an unpriced gate."""
    if h["unpriced"] and h["turns"] == 0:
        return ("unpriced", "unpriced",
                "unpriced: %d turn(s) on a model with no published rate" % h["unpriced"])
    if h["unpriced"]:
        return h["usd"], h["ctx"], "partial: %d unpriced turn(s)" % h["unpriced"]
    return h["usd"], h["ctx"], ""


def observed_text(h):
    """One session's observed USD as a GATE, RATIO or DESIGN line prints it: `USD x.xx`, or
    `unpriced` where nothing was priced, with labelled()'s note after a comma whenever any turn went
    unpriced. Those lines once printed `observed USD 0.00` under a usd row that read `unpriced`,
    and a block that contradicts itself is read at its most specific figure (0192 FR1)."""
    usd, _ctx, note = labelled(h)
    text = usd if isinstance(usd, str) else "USD %.2f" % usd
    return text if not note else "%s, %s" % (text, note)


# --- record -------------------------------------------------------------------------------------
def record(opts):
    events = read_run(opts["run"])
    base, extra, conf_src = read_config(opts["config"])
    stamp = now_stamp()
    log_name = os.path.basename(opts["run"])
    log_src = "%s event timestamps" % log_name
    outcome_src = "%s outcome events" % log_name
    harvest_src = "harvest-usage.sh over %d session id(s)"

    sessions = sessions_of(events)
    run_ids = [sid for _stage, sid, _t in sessions]
    all_tickets = sorted({t for _s, _i, ts in sessions for t in ts})

    # 0166 FR1: the tail is harvested apart from the gates, so neither figure contains the other.
    core_ids = [sid for stage, sid, _t in sessions if stage not in TAIL_STAGES]
    tail_ids = [sid for stage, sid, _t in sessions if stage in TAIL_STAGES]
    usd, ctx, unpriced_note = labelled(harvest(opts["transcripts"], core_ids))
    tail_usd, tail_ctx, tail_note = labelled(harvest(opts["transcripts"], tail_ids))
    elapsed, active, interruptions, waited = time_figures(events)
    run_id = next((e.get("run") or e.get("run_id") for e in events
                   if e.get("run") or e.get("run_id")), "unnamed")

    actual = {
        "tickets": len(all_tickets),
        "active_min": None if active is None else round(active),
        "elapsed_min": None if elapsed is None else round(elapsed),
        "interruptions": interruptions,
        "tokens": ctx,
        "usd": usd,
    }
    est = {figure: ABSENT for figure in FIGURES} if opts["no_estimate"] is not None else {
        "tickets": opts["estimate_tickets"],
        "active_min": opts["estimate_active"],
        "elapsed_min": opts["estimate_elapsed"],
        "interruptions": opts["estimate_interruptions"],
        "tokens": opts["estimate_tokens"],
        "usd": opts["estimate_usd"],
    }

    def cell(figure, value):
        if value is None:
            return "not measured"
        if isinstance(value, str):
            return value
        if figure == "usd" or (figure == "interruptions" and value != round(value)):
            return "%.2f" % value
        return "%d" % round(value)

    out = []
    out.append("")
    out.append("## sprint %s -- ended %s" % (run_id, sorted(stamps_of(events))[-1]))
    out.append("")
    out.append("| Figure | Estimate | Actual | Estimate source |")
    out.append("|---|---|---|---|")
    for figure in FIGURES:
        src = "confirmed scope @ %s" % stamp if figure == "tickets" else opts["estimate_source"]
        # 0260: the declared reason is the provenance, on every row, stamped when it was declared.
        if opts["no_estimate"] is not None:
            src = "%s — %s @ %s" % (ABSENT, opts["no_estimate"], stamp)
        # The label rides on the rows it is about -- usd and tokens are the two the harvest
        # produces -- so a reader of one row never has to find it somewhere else in the block.
        if unpriced_note and figure in ("usd", "tokens"):
            src = "%s — %s" % (src, unpriced_note)
        # The one actual read from the run log rather than a harvest says so (0192 FR4).
        if figure in TIME_FIGURES:
            src = "%s, actual from %s" % (src, log_src)
        # The subtraction is printed, so a reader can see how much of elapsed was a wait.
        if figure == "active_min" and waited:
            src = "%s, less %d min from limit_hit to resumed" % (src, round(waited))
        out.append("| %s | %s | %s | %s |"
                   % (figure, cell(figure, est[figure]), cell(figure, actual[figure]), src))
    # 0166 FR1. Written even when no tail ran, because a recorded 0.00 is a measured zero and an
    # ABSENT row is what tells a later reader the block predates the split -- the two must not
    # collapse into one another, or FR3's "N predate the tail split" is unknowable.
    tail_src = "harvest-usage.sh over %d session id(s) @ %s" % (len(tail_ids), stamp)
    if tail_note:
        tail_src = "%s — %s" % (tail_src, tail_note)
    for figure, value in (("tail_tokens", tail_ctx), ("tail_usd", tail_usd)):
        out.append("| %s | %s | %s | %s |"
                   % (figure, NO_PRIOR, cell("usd" if figure == "tail_usd" else figure, value),
                      tail_src))
    out.append("")

    # 0041 FR10 -- one row per context window, from the transcript's own clock, then the tickets
    # this run closed and what each cost beside the record's pair.
    win = windows(opts["transcripts"], run_ids)
    # 0240 FR6: each window's effort, read from the `dispatch` event that opened it. A dispatch
    # carrying none predates the key or inherited the host's level, and is labelled, never guessed.
    effort_of = {}
    for e in events:
        if e.get("event") == "dispatch" and isinstance(e.get("session_id"), str):
            effort_of.setdefault(e["session_id"],
                                 e["effort"] if isinstance(e.get("effort"), str) and e["effort"]
                                 else "unrecorded")
    out.append("| Window | Stage | Elapsed min | Context tokens | USD | Effort |")
    out.append("|---|---|---|---|---|---|")
    priced, dv_usd = [], 0.0
    for stage, sid, _tickets in sessions:
        w = win.get(sid.split("-")[0][:10])
        if w is None:
            out.append("| %s | %s | unpriced | unpriced | unpriced | %s |"
                       % (sid.split("-")[0], stage, effort_of.get(sid, "unrecorded")))
            continue
        priced.append(w)
        if stage in ("develop", "verify"):
            dv_usd += w[2]
        out.append("| %s | %s | %.1f | %d | %.2f | %s |"
                   % (sid.split("-")[0], stage, w[0], w[1], w[2], effort_of.get(sid, "unrecorded")))
    if priced:
        n = len(priced)
        tot = [sum(w[i] for w in priced) for i in range(3)]
        out.append("| total | %d window(s) | %.1f | %d | %.2f | |" % (n, tot[0], tot[1], tot[2]))
        out.append("| average | per window | %.1f | %d | %.2f | |" % (tot[0] / n, tot[1] // n, tot[2] / n))
    out.append("WINDOWS elapsed is first to last turn per transcript and excludes start-up "
               "(harvest-usage.sh --by-session over %d session id(s) @ %s)" % (len(run_ids), stamp))
    closed_pairs = closed_tickets(events)
    closed = [cid for cid, _v in closed_pairs]
    out.append("CLOSED %s (%s @ %s)" % (" ".join(closed) or "none", outcome_src, stamp))
    # 0041 AC1 -- each closed ticket with its title and the verdict that closed it. Labelled rather
    # than dropped where disk has no title or the title cannot sit in the block (FR7).
    titles = done_titles(opts["done"] or os.path.join(os.path.dirname(opts["ledger"]), "DONE.md"))
    for cid, verdict in closed_pairs:
        title = titles.get(cid)
        if title is None:
            title = "not on disk"
        elif not in_ledger_set(title):
            title = "outside the ledger character set, read DONE.md"
        verdict = verdict if in_ledger_set(verdict) and verdict else "not reported"
        out.append("TICKET %s verdict %s title %s (%s, DONE.md @ %s)"
                   % (cid, verdict, title, outcome_src, stamp))
    pair = closed_ticket_pair(opts["measurement"])
    if closed and isinstance(usd, float):
        whole = (usd + (tail_usd if isinstance(tail_usd, float) else 0.0)) / len(closed)
        line = ("PER_TICKET whole-run USD %.2f, develop-and-verify USD %.2f over %d closed ticket(s)"
                % (whole, dv_usd / len(closed), len(closed)))
        if pair:
            line += (", beside MEASUREMENT.md whole-run USD %s, develop-and-verify USD %s as at %s"
                     % pair)
        else:
            line += ", MEASUREMENT.md states no cost per closed ticket to compare against"
        out.append(line + " (harvest-usage.sh over %d session id(s), %s, MEASUREMENT.md read @ %s)"
                   % (len(run_ids), outcome_src, stamp))
    out.append("")

    # FR6 -- the linear gate model, made falsifiable. Predicted and observed sit on one line
    # precisely so that neither can be recorded without the other.
    for stage, sid, tickets in sessions:
        if stage != "develop" or len(tickets) < 1:
            continue
        n = len(tickets)
        predicted = base.get("develop", 0.0) + extra.get("develop", 0.0) * (n - 1)
        observed = observed_text(harvest(opts["transcripts"], [sid]))
        out.append("GATE develop %d ticket(s) session %s: predicted USD %.2f (%s @ %s) "
                   "observed %s (%s @ %s)"
                   % (n, sid.split("-")[0], predicted, conf_src, stamp, observed,
                      harvest_src % 1, stamp))

    # 0173 FR2 -- every outcome that named a session its dispatch did not. Emitted only when there
    # is one, so the line means something wherever it appears rather than decorating every run.
    for stage, dispatched_sid, returned_sid in session_mismatches(events):
        out.append("MISMATCH %s outcome returned session %s but was dispatched as %s; "
                   "the dispatch id is authoritative and no gate was booked for the returned id"
                   % (stage, returned_sid.split("-")[0], dispatched_sid.split("-")[0]))

    # FR7 -- verify cost per ticket, batched against unbatched. Written as three lines because both
    # sides of a ratio carry their own source and stamp; one line cannot hold four facts honestly.
    for stage, sid, tickets in sessions:
        if stage != "verify" or not tickets:
            continue
        n = len(tickets)
        h = harvest(opts["transcripts"], [sid])
        usd, _ctx, note = labelled(h)
        per_ticket = usd if isinstance(usd, str) else "%.2f" % (usd / n)
        out.append("RATIO verify_usd_per_ticket %s session %s = %s"
                   % ("batched" if n > 1 else "unbatched", sid.split("-")[0],
                      per_ticket if not note else "%s, %s" % (per_ticket, note)))
        out.append("  numerator %s (%s @ %s)" % (observed_text(h), harvest_src % 1, stamp))
        out.append("  denominator %d ticket(s) (%s @ %s)" % (n, outcome_src, stamp))

    # 0134 FR7/FR8 -- one DESIGN line per design session, so "a design session run alongside
    # develop costs no more than one run after it" is a claim the ledger can check. Predicted and
    # observed share a line for the reason GATE's do. The concurrency word is derived from the log's
    # own windows and never from a supervisor flag: the party being measured does not get to say
    # which population its sessions belong to.
    design = [(sid, tickets) for stage, sid, tickets in sessions if stage == "design"]
    if design:
        stages, meas_src = read_measurement(opts["measurement"])
        mean = stages.get("design", {}).get("usd_per_session")
        predicted = NO_PRIOR if mean is None else "USD %.2f" % mean
        design_windows = windows_of(events, "design")
        develop_windows = list(windows_of(events, "develop").values())
        for sid, tickets in design:
            observed = observed_text(harvest(opts["transcripts"], [sid]))
            for tid in tickets:
                out.append("DESIGN %s session %s %s: predicted %s (%s @ %s) "
                           "observed %s (%s @ %s)"
                           % (tid, sid.split("-")[0],
                              concurrency(design_windows.get(tid), develop_windows),
                              predicted, meas_src, stamp, observed, harvest_src % 1, stamp))

    # FR5 -- what the sprint parked, and what its retro did with the buffer.
    parked = sum(e.get("findings_parked", 0) or 0
                 for e in events if e.get("event") == "outcome")
    out.append("FINDINGS parked %d (%s @ %s)" % (parked, outcome_src, stamp))
    retro = [e for e in events if e.get("event") == "outcome" and e.get("stage") == "retro"]
    if retro:
        consumed = sum(e.get("findings_consumed", 0) or 0 for e in retro)
        produced = sum(len(ticket_ids(e)) for e in retro)
        out.append("RETRO consumed %d produced %d (%s @ %s)"
                   % (consumed, produced, outcome_src, stamp))
    out.append("")

    block = "\n".join(out)
    write_block(opts["ledger"], run_id, block if block.endswith("\n") else block + "\n")
    return block


def write_block(path, run_id, block):
    """0175 FR7: replace this run's block in place, or append when it has none. A run resumed
    across a suspension is one sprint and calls record again; a second block would count it twice
    in every estimate read back from the ledger. Every other block is left byte-identical.

    A block opens with the blank line before its heading and runs to the blank line before the
    next `## ` heading, or to the end of the file -- exactly the span record() appends."""
    lines = open(path).read().splitlines(True) if os.path.exists(path) else []
    heading = "## sprint %s -- " % run_id
    start = next((i for i, line in enumerate(lines) if line.startswith(heading)), None)
    if start is None:
        with open(path, "a", newline="\n") as fh:
            fh.write(block)
        return
    end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith("## ")), len(lines))
    while end < len(lines) and end > start + 1 and not lines[end - 1].strip():
        end -= 1
    if start > 0 and not lines[start - 1].strip():
        start -= 1
    with open(path, "w", newline="\n") as fh:
        fh.write("".join(lines[:start]) + block + "".join(lines[end:]))


# --- arguments ----------------------------------------------------------------------------------
def parse(argv):
    opts = {"ledger": None, "measurement": "MEASUREMENT.md", "config": None, "run": None,
            "transcripts": None, "tickets": 0, "develop_gates": 1, "verify_sessions": 1,
            "retro": False, "queue": False, "estimate_tickets": None, "estimate_active": NO_PRIOR,
            "estimate_elapsed": NO_PRIOR, "estimate_interruptions": NO_PRIOR,
            "estimate_tokens": None, "estimate_usd": None, "estimate_source": None, "done": None,
            "no_estimate": None, "passed_estimate": []}
    ints = {"--tickets": "tickets", "--develop-gates": "develop_gates",
            "--verify-sessions": "verify_sessions", "--estimate-tickets": "estimate_tickets",
            "--estimate-tokens": "estimate_tokens"}
    strs = {"--ledger": "ledger", "--measurement": "measurement", "--config": "config",
            "--run": "run", "--transcripts": "transcripts", "--estimate-source": "estimate_source",
            "--done": "done", "--no-estimate": "no_estimate"}
    # 0253 FR6: the time estimates, each accepting `no-prior` -- the one value the estimate can
    # honestly print for them before the ledger holds one.
    no_prior_ok = {"--estimate-active": "estimate_active", "--estimate-elapsed": "estimate_elapsed",
                   "--estimate-interruptions": "estimate_interruptions"}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--retro":
            opts["retro"] = True
        elif a == "--queue":
            opts["queue"] = True
        elif a in ints or a in strs or a == "--estimate-usd" or a in no_prior_ok:
            i += 1
            if i >= len(argv):
                die("%s needs a value" % a)
            # 0260: which estimate flags were PASSED, since the time ones default to NO_PRIOR and
            # their values alone cannot tell an omission from an explicit `no-prior`.
            if a.startswith("--estimate-"):
                opts["passed_estimate"].append(a)
            if a in ints:
                opts[ints[a]] = int(argv[i])
            elif a in strs:
                opts[strs[a]] = argv[i]
            elif a == "--estimate-usd":
                opts["estimate_usd"] = float(argv[i])
            else:
                opts[no_prior_ok[a]] = (NO_PRIOR if argv[i] in ("no-prior", NO_PRIOR)
                                        else float(argv[i]))
        else:
            die("unknown argument: %s" % a)
        i += 1
    return opts


mode = sys.argv[2]

# tail-cap is ledger-free: it reads only config.yml's base estimate and scales it (an estimate the
# supervisor judges at since 0266, never a kill; the mode keeps its name so callers need no change).
if mode == "tail-cap":
    import math
    tc_args = sys.argv[3:]
    tc_opts = {"findings": None, "threshold": None, "base_cap": None}
    i = 0
    while i < len(tc_args):
        if tc_args[i] == "--findings":
            i += 1; tc_opts["findings"] = int(tc_args[i])
        elif tc_args[i] == "--threshold":
            i += 1; tc_opts["threshold"] = int(tc_args[i])
        elif tc_args[i] == "--base-cap":
            i += 1; tc_opts["base_cap"] = float(tc_args[i])
        else:
            die("tail-cap: unknown argument: %s" % tc_args[i])
        i += 1
    for k in tc_opts:
        if tc_opts[k] is None:
            die("tail-cap needs --%s" % k.replace("_", "-"))
    if tc_opts["threshold"] <= 0:
        die("tail-cap: --threshold must be a positive findings_threshold, got %d" % tc_opts["threshold"])
    multiplier = max(1, math.ceil(tc_opts["findings"] / tc_opts["threshold"]))
    print("%.2f" % (tc_opts["base_cap"] * multiplier))
    sys.exit(0)

# effort is ledger-free too (0240 FR2-FR4): the level config.yml's `stage_effort:` pins for one
# stage, which the supervisor passes as `claude -p --effort`. A project whose config has NO block
# prints `inherit` -- dispatch with no --effort, as before -- because `queue` Step 0 never rewrites
# a config.yml and refusing would stop every sprint that predates the key. A block that IS there and
# misses the stage, or names a level the CLI rejects, is refused: that is a typo, not an opt-out.
EFFORT_LEVELS = ("low", "medium", "high", "xhigh", "max")
if mode == "effort":
    ef_args = sys.argv[3:]
    ef_opts = {"stage": None, "config": None}
    i = 0
    while i < len(ef_args):
        if ef_args[i] in ("--stage", "--config") and i + 1 < len(ef_args):
            ef_opts[ef_args[i][2:]] = ef_args[i + 1]
            i += 2
        else:
            die("effort: unknown or incomplete argument: %s" % ef_args[i])
    for k in ef_opts:
        if ef_opts[k] is None:
            die("effort needs --%s" % k)
    if not os.path.exists(ef_opts["config"]):
        die("no config at %s" % ef_opts["config"])
    in_block, found, levels = False, False, {}
    for line in open(ef_opts["config"], errors="replace").read().splitlines():
        if re.match(r"^stage_effort:", line):
            in_block, found = True, True
            continue
        if in_block and re.match(r"^\S", line):
            in_block = False
        if in_block:
            m = re.match(r"^\s+(\w+):\s*([^\s#]*)", line)
            if m:
                levels[m.group(1)] = m.group(2)
    stage = ef_opts["stage"]
    if not found:
        sys.stderr.write("sprint-ledger: %s has no stage_effort: block, so %s inherits the host's "
                         "effortLevel; add stage_effort: %s: <level> to pin it\n"
                         % (ef_opts["config"], stage, stage))
        print("inherit")
        sys.exit(0)
    level = levels.get(stage)
    if level not in EFFORT_LEVELS:
        what = "names no %s" % stage if level is None else "sets %s to %r" % (stage, level)
        die("effort: stage_effort: in %s %s; give %s one of: %s"
            % (ef_opts["config"], what, stage, ", ".join(EFFORT_LEVELS)))
    print(level)
    sys.exit(0)

# --- the headroom gate (0234 FR18, FR19) --------------------------------------------------------
# 0231 FR13 built `envelope` as a STOP on the run's confirmed budget_usd and deadline. 0234 changed
# that contract on the user's call: a stage's spend figure is an estimate for ONE session (since 0266
# a judgement point, never a kill), never a reason to stop a sprint, unless it is tied to a hard constraint -- and the hard constraint is the account's
# own usage limit. So the gate reads the account's headroom, which `claude -p --output-format
# stream-json --verbose` reports as a `rate_limit_event` per window: a FRACTION used and an epoch
# reset, not tokens left. The gate therefore compares fractions, never dollars.
#
#   reading   one stage's stream -> one run-log `headroom` event (the stage's after, the next
#             stage's before). An unreadable stream is a FACT to log, exit 0, not an error.
#   outcome   one stage's stream -> its stage outcome, the `result` line's structured_output.
#   envelope  the run log's headroom events -> CONTINUE (0), WAIT (3), or unreadable log (1).
#             A gate that cannot see headroom CONTINUEs: it never stops anything blind, and Step 7's
#             reactive limit_hit pause is what still catches a limit there.
ENVELOPE_WAIT = 3
# What a stage is expected to spend of a window when this run holds no sample for it. Guesses,
# labelled `default` wherever they are used, and replaced by the run's own samples as they accrue.
DEFAULT_EXPECTED = {"five_hour": 0.10, "seven_day": 0.02}
DEFAULT_EXPECTED_OTHER = 0.10
# `1 - 0.98` is not 0.02 in a float, so both sides of the headroom comparison are rounded first.
HEADROOM_PLACES = 6


def is_num(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool)


def iso(dt):
    return dt.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def frac(x):
    """A fraction as printed: at least two places, at most HEADROOM_PLACES, no float noise."""
    s = ("%." + str(HEADROOM_PLACES) + "f") % round(x, HEADROOM_PLACES)
    whole, dec = s.split(".")
    dec = dec.rstrip("0")
    return "%s.%s" % (whole, dec.ljust(2, "0"))


def flag_args(name, argv, keys, required):
    o = dict((k, None) for k in keys)
    i = 0
    while i < len(argv):
        key = argv[i][2:].replace("-", "_") if argv[i].startswith("--") else None
        if key not in o:
            die("%s: unknown argument: %s" % (name, argv[i]))
        i += 1
        if i >= len(argv):
            die("%s: --%s needs a value" % (name, key))
        o[key] = argv[i]
        i += 1
    for k in required:
        if not o[k]:
            die("%s needs --%s" % (name, k))
    return o


def read_stream(path):
    """The JSON objects of a captured stream, in order. Non-JSON lines are CLI warnings (a nested
    `claude -p` without stdin prints one into the stream) and are skipped, never fatal."""
    if not os.path.exists(path):
        die("no stream at %s" % path)
    out = []
    for line in open(path, errors="replace"):
        line = line.strip()
        if not line:
            continue
        try:
            obj = json.loads(line)
        except ValueError:
            continue
        if isinstance(obj, dict):
            out.append(obj)
    return out


def stream_windows(objs):
    """(windows, None) from the LAST rate_limit_event, or (None, reason)."""
    events = [o for o in objs if o.get("type") == "rate_limit_event"]
    if not events:
        return None, "no rate_limit_event in the stream"
    last = events[-1]
    info = last.get("rate_limit_info")
    if not isinstance(info, dict):
        info = last
    raw = info.get("unifiedWindows")
    if isinstance(raw, dict) and raw:
        pairs = list(raw.items())
    else:
        name = info.get("rateLimitType", last.get("rateLimitType"))
        if not isinstance(name, str) or not name:
            return None, "the last rate_limit_event carries neither unifiedWindows nor rateLimitType"
        pairs = [(name, info)]
    windows = {}
    for name, w in pairs:
        if not isinstance(w, dict):
            return None, "window %s is not an object" % name
        for k in ("utilization", "resetsAt"):
            if not is_num(w.get(k)):
                return None, "window %s carries no numeric %s" % (name, k)
        windows[name] = {"utilization": w["utilization"],
                         "resets_at": iso(datetime.fromtimestamp(w["resetsAt"], timezone.utc))}
    return windows, None


def reading(argv):
    o = flag_args("reading", argv, ("stream", "stage", "session", "now"),
                  ("stream", "stage", "session"))
    if o["now"]:
        try:
            parse_ts(o["now"])
        except ValueError:
            die("reading: --now is not an ISO-8601 UTC stamp: %s" % o["now"])
    windows, reason = stream_windows(read_stream(o["stream"]))
    ev = {"event": "headroom", "stage": o["stage"], "session_id": o["session"],
          "at": o["now"] or now_stamp()}
    if windows is None:
        ev["readable"] = False
        ev["reason"] = reason
    else:
        ev["windows"] = windows
    print(json.dumps(ev, separators=(",", ":")))
    sys.exit(0)


def outcome(argv):
    o = flag_args("outcome", argv, ("stream",), ("stream",))
    results = [x for x in read_stream(o["stream"]) if x.get("type") == "result"]
    if not results:
        die("outcome: no result line in %s" % o["stream"])
    so = results[-1].get("structured_output")
    if not isinstance(so, dict):
        die("outcome: the last result line in %s carries no structured_output" % o["stream"])
    print(json.dumps(so, separators=(",", ":")))
    sys.exit(0)


def read_headroom(path):
    """The run log's headroom events, strictly: unlike read_run, a line that is not JSON is an
    unreadable log (exit 1), so a supervisor never mistakes a log it could not read for a WAIT."""
    if not os.path.exists(path):
        die("no run log at %s" % path)
    out = []
    for n, line in enumerate(open(path, errors="replace"), 1):
        line = line.strip()
        if not line:
            continue
        try:
            e = json.loads(line)
        except ValueError:
            die("envelope: %s line %d is not JSON" % (path, n))
        if not isinstance(e, dict) or e.get("event") != "headroom":
            continue
        if e.get("readable") is False:
            out.append(e)
            continue
        ws = e.get("windows")
        if not isinstance(ws, dict) or not ws:
            die("envelope: %s line %d is a headroom event with no windows" % (path, n))
        for name, w in ws.items():
            if not isinstance(w, dict) or not is_num(w.get("utilization")):
                die("envelope: %s line %d: window %s carries no numeric utilization" % (path, n, name))
            try:
                w["_resets"] = parse_ts(w.get("resets_at") or "")
            except (TypeError, ValueError):
                die("envelope: %s line %d: window %s carries no readable resets_at" % (path, n, name))
        out.append(e)
    return out


def envelope(argv):
    # --config and --measurement are accepted and ignored: 0231's prose passed them, and a sprint
    # driven by an installed skill older than this script must not stall on an unknown flag.
    o = flag_args("envelope", argv, ("run", "stage", "now", "config", "measurement"),
                  ("run", "stage"))
    try:
        now = parse_ts(o["now"]) if o["now"] else datetime.now(timezone.utc)
    except ValueError:
        die("envelope: --now is not an ISO-8601 UTC stamp: %s" % o["now"])
    stage = o["stage"]
    events = read_headroom(o["run"])
    blind = "; no stop, relying on Step 7's limit_hit pause"
    if not events:
        print("CONTINUE  headroom not visible — the run log holds no headroom event" + blind)
        sys.exit(0)
    last = events[-1]
    if last.get("readable") is False:
        print("CONTINUE  headroom not visible — %s%s" % (last.get("reason") or "the last reading "
              "was unreadable", blind))
        sys.exit(0)

    # A sample is the rise in one window between two ADJACENT readable headroom events with the
    # same resets_at, booked to the LATER event's stage -- the stage that ran in between. An
    # unreadable event between two readings breaks the pair: what it hides is unattributable.
    samples = {}
    for prev, cur in zip(events, events[1:]):
        if prev.get("readable") is False or cur.get("readable") is False:
            continue
        if cur.get("stage") != stage:
            continue
        for name, w in cur["windows"].items():
            p = prev["windows"].get(name)
            if p is None or p["_resets"] != w["_resets"]:
                continue
            rise = w["utilization"] - p["utilization"]
            if round(rise, HEADROOM_PLACES) < 0:
                continue
            samples.setdefault(name, []).append(rise)

    short = []
    for name, w in last["windows"].items():
        reset = w["_resets"] <= now
        u = 0.0 if reset else float(w["utilization"])
        if samples.get(name):
            exp = sum(samples[name]) / len(samples[name])
            src = "run log, %d %s sample(s)" % (len(samples[name]), stage)
        else:
            exp = DEFAULT_EXPECTED.get(name, DEFAULT_EXPECTED_OTHER)
            src = "default"
        if reset:
            src += "; reset %s, since the reading" % w["resets_at"]
        head = 1.0 - u
        print("ENVELOPE  %s  utilization %s headroom %s expected %s  source: %s"
              % (name, frac(u), frac(head), frac(exp), src))
        if not round(exp, HEADROOM_PLACES) < round(head, HEADROOM_PLACES):
            short.append((name, head, exp, w["_resets"], w["resets_at"]))
    if short:
        parts = ["%s headroom %s < expected %s; resets %s" % (n, frac(h), frac(c), r)
                 for n, h, c, _d, r in short]
        until = max(short, key=lambda s: s[3])[4]
        print("WAIT  %s — resume after %s" % ("; ".join(parts), until))
        sys.exit(ENVELOPE_WAIT)
    print("CONTINUE  %s fits the account headroom" % stage)
    sys.exit(0)


# --- loops: the loop signals (0244 S1, 0248) -----------------------------------------------------
# The supervisor judges loops; this only computes what it judges from. Nothing here decides, and no
# signal sets the exit code (FR7). Definitions are 0244's FR8-FR12, quoted where they bite:
#
#   re-entry   an outcome's ticket entry whose `next` names an EARLIER stage than the outcome's
#              `stage`, in STAGE_ORDER -- the definition skills/sprint/SKILL.md gives --bounces.
#   window     from the ticket's last verify `pass` outcome (inclusive), else the run's start.
#   progress   between two of the ticket's outcomes: its item's `ac_digest:` changed, its ticked
#              `- [x] S<n>` set grew, or an escalation_answered / scope_amended event names it.
#
# Progress is counted SINCE THE PREVIOUS RE-ENTRY, not only across the step into the re-entry
# itself. FR10 says "since the ticket's previous outcome", but AC6 settles the reading: the develop
# outcome between two verify bounces is where a slice gets ticked, and the verify outcome after it
# cites no commit, so a literal one-step comparison would report a loop across exactly the progress
# AC6 forbids it to.
#
# PRIVACY (FR13): output carries ids, stage names, verdict-derived words, `detail` pointers,
# timestamps and sums. An event's other fields -- escalation sentences, prompts, reasons, free
# text -- are never read into a printed string. `action` (FR11's ADDRESSED) is printed only when it
# is a single word, because the supervisor writes it and nothing bounds it to one.
STAGE_ORDER = {"queue": 0, "design": 1, "develop": 2, "verify": 3, "done": 4}
APPROVAL_EVENTS = ("escalation_answered", "scope_amended")
WORD = re.compile(r"^[A-Za-z0-9_.:/=+-]{1,64}$")
BOUNCE_MAX_DEFAULT = 2


def loops_usage(msg):
    sys.stderr.write("sprint-ledger: loops: %s\nusage: tools/sprint-ledger.sh loops --run "
                     "<run-log.jsonl> [--repo <checkout>] [--config <config.yml>]\n" % msg)
    sys.exit(2)


def loops_args(argv):
    o = {"run": None, "repo": None, "config": None}
    i = 0
    while i < len(argv):
        key = argv[i][2:] if argv[i].startswith("--") else None
        if key not in o:
            loops_usage("unknown argument: %s" % argv[i])
        if i + 1 >= len(argv):
            loops_usage("--%s needs a value" % key)
        o[key] = argv[i + 1]
        i += 2
    if not o["run"]:
        loops_usage("--run is required")
    return o


def loops_events(path):
    """Every line, strictly: unlike read_run, a malformed line is a refusal, not a skipped event."""
    try:
        lines = open(path, errors="replace").read().splitlines()
    except OSError as e:
        die("loops: cannot read run log %s: %s" % (path, e.strerror))
    events = []
    for n, line in enumerate(lines, 1):
        if not line.strip():
            continue
        try:
            e = json.loads(line)
        except ValueError:
            die("loops: run log %s line %d is not JSON" % (path, n))
        if not isinstance(e, dict):
            die("loops: run log %s line %d is not a JSON object" % (path, n))
        events.append(e)
    return events


def loops_bounce_max(path):
    if not os.path.exists(path):
        return BOUNCE_MAX_DEFAULT
    for line in open(path, errors="replace"):
        if line.startswith("bounce_max:"):
            raw = re.sub(r"#.*", "", line[len("bounce_max:"):]).strip()
            if raw == "":
                return BOUNCE_MAX_DEFAULT
            if not re.match(r"^[0-9]+$", raw):
                die("loops: bounce_max in %s is not a whole number of 0 or more: %s" % (path, raw))
            return int(raw)
    return BOUNCE_MAX_DEFAULT


def git(repo, *args):
    r = subprocess.run(["git", "-C", repo] + list(args), stdout=subprocess.PIPE,
                       stderr=subprocess.DEVNULL, universal_newlines=True)
    return r.stdout if r.returncode == 0 else None


def item_state(repo, sha, tid, cache):
    """(ac_digest, frozenset of ticked slices) of the item at <sha>, or None when unreadable."""
    if sha is None:
        return None
    if sha not in cache:
        state = None
        names = git(repo, "ls-tree", "--name-only", sha, ".tickets/items/")
        path = None
        for name in (names or "").splitlines():
            if os.path.basename(name).startswith(tid + "-") and name.endswith(".md"):
                path = name
                break
        text = git(repo, "show", "%s:%s" % (sha, path)) if path else None
        if text is not None:
            m = re.search(r"^ac_digest:[ \t]*(.*)$", text, re.M)
            digest = m.group(1).strip() if m else ""
            ticked, in_progress = set(), False
            for line in text.splitlines():
                if line.startswith("## "):
                    in_progress = line.strip() == "## Progress"
                    continue
                m = re.match(r"^- \[[xX]\] (S\d+)\b", line)
                if in_progress and m:
                    ticked.add(m.group(1))
            state = (digest, frozenset(ticked))
        cache[sha] = state
    return cache[sha]


def ts_of(e):
    for k in TS_KEYS:
        if isinstance(e.get(k), str):
            return e[k]
    return "unstamped"


def detail_of(entry):
    d = entry.get("detail")
    return re.sub(r"\s+", " ", d).strip() if isinstance(d, str) and d.strip() else "(no detail)"


def ticket_signals(repo, tid, events, cache):
    """The lines for one ticket, or [] when it has no re-entry in its window."""
    # (index, event, entry) for each outcome naming the ticket as an object.
    outs = []
    for i, e in enumerate(events):
        if e.get("event") != "outcome":
            continue
        for t in e.get("tickets") or []:
            if isinstance(t, dict) and t.get("id") == tid:
                outs.append((i, e, t))
                break
    start, window = 0, "run-start"
    for i, e, t in outs:
        if e.get("stage") == "verify" and t.get("verdict") == "pass":
            start, window = i, "pass"
    outs = [o for o in outs if o[0] >= start]

    reentries, runs, run, lines = 0, [], None, []
    no_progress, last_progress, usd = 0, None, 0.0
    progressed_since_reentry = False
    prev_index, prev_state = start - 1, None
    for i, e, t in outs:
        kinds = []
        for a in events[prev_index + 1:i]:
            if a.get("event") in APPROVAL_EVENTS and tid in ticket_ids(a):
                last_progress = ("approved by %s" % a["event"], ts_of(a))
                kinds.append(last_progress)
        commits = [c for c in (e.get("commits") or []) if isinstance(c, str)]
        state = prev_state
        if commits:
            base = prev_state
            if base is None:
                base = item_state(repo, "%s^" % commits[0], tid, cache)
            state = item_state(repo, commits[-1], tid, cache) or prev_state
            if base is not None and state is not None:
                said = []
                if state[0] != base[0]:
                    said.append("ac_digest changed")
                grown = sorted(state[1] - base[1], key=lambda s: int(s[1:]))
                if grown:
                    said.append("%s ticked" % ",".join(grown))
                if said:
                    last_progress = (", ".join(said), ts_of(e))
                    kinds.append(last_progress)
        if kinds:
            progressed_since_reentry = True
            usd = 0.0
        else:
            cost = e.get("cost_usd")
            usd += float(cost) if is_num(cost) else 0.0
        stage, nxt = e.get("stage"), t.get("next")
        if stage in STAGE_ORDER and nxt in STAGE_ORDER and STAGE_ORDER[nxt] < STAGE_ORDER[stage]:
            reentries += 1
            if progressed_since_reentry:
                run = None
            else:
                no_progress += 1
                if run is not None and run["stage"] == stage:
                    run["items"].append((nxt, detail_of(t)))
                else:
                    run = {"stage": stage, "items": [(nxt, detail_of(t))]}
                    runs.append(run)
            progressed_since_reentry = False
        prev_index, prev_state = i, state

    if reentries == 0:
        return []
    lines.append("TICKET %s reentries=%d no_progress=%d usd_since_progress=%.2f window=%s"
                 % (tid, reentries, no_progress, usd, window))
    for r in runs:
        if len(r["items"]) < 2:
            continue
        nexts = []
        for n, _d in r["items"]:
            if n not in nexts:
                nexts.append(n)
        lines.append("LIKELY-LOOP %s from %s to next: %s x%d — no criterion change, no slice "
                     "ticked; details: %s" % (tid, r["stage"], "/".join(nexts), len(r["items"]),
                                             " | ".join(d for _n, d in r["items"])))
    if last_progress:
        lines.append("PROGRESS %s %s at %s" % (tid, last_progress[0], last_progress[1]))
    for e in events[start:]:
        if e.get("event") == "loop_addressed" and tid in ticket_ids(e):
            action = e.get("action")
            if not (isinstance(action, str) and WORD.match(action)):
                action = "(action withheld: not a single word)"
            lines.append("ADDRESSED %s %s %s" % (tid, ts_of(e), action))
    return lines


def loops(argv):
    o = loops_args(argv)
    repo = o["repo"] or os.getcwd()
    if not os.path.isdir(repo) or git(repo, "rev-parse", "--is-inside-work-tree") is None:
        die("loops: --repo %s is not a git checkout" % repo)
    bounce_max = loops_bounce_max(o["config"] or os.path.join(repo, ".tickets", "config.yml"))
    events = loops_events(o["run"])
    order = []
    for e in events:
        if e.get("event") != "outcome":
            continue
        for tid in ticket_ids(e):
            if tid not in order:
                order.append(tid)
    cache, out = {}, []
    for tid in order:
        lines = ticket_signals(repo, tid, events, cache)
        if not lines:
            continue
        reentries = int(re.search(r"reentries=(\d+)", lines[0]).group(1))
        if reentries > bounce_max:
            lines.append("REVIEW %s reentries %d > bounce_max %d" % (tid, reentries, bounce_max))
        out.extend(lines)
    print("\n".join(out) if out else "NO-LOOPS")
    sys.exit(0)


# spend (0266 FR5, FR10): what a stage has spent so far and whether it is still moving, read from its
# stream-json capture at a sprint Step 7 checkpoint. A stage is never killed at a figure; reaching
# its estimate is the point at which the supervisor judges it, and this is what it judges on.
#
# The stream carries USD only in its final `result` event. Before that, each assistant message
# carries token `usage` -- repeated once per content block, so it is counted ONCE PER message.id --
# and the live figure is those tokens, weighted by class, times a rate CALIBRATED from this
# project's own completed captures for the same model. No price table is kept: a price is a fact
# this repo would have to keep current, and calibration absorbs whatever the account is billed.
SPEND_WEIGHTS = (("input_tokens", "inputTokens", 1.0),
                 ("cache_read_input_tokens", "cacheReadInputTokens", 0.1),
                 ("cache_creation_input_tokens", "cacheCreationInputTokens", 1.25),
                 ("output_tokens", "outputTokens", 5.0))


def spend_objs(path):
    try:
        with open(path, errors="replace") as fh:
            lines = fh.read().splitlines()
    except OSError as exc:
        sys.stderr.write("sprint-ledger: spend: cannot read capture %s: %s\n" % (path, exc))
        sys.exit(2)
    out = []
    for line in lines:
        try:
            obj = json.loads(line)
        except ValueError:
            continue
        if isinstance(obj, dict):
            out.append(obj)
    return out


def spend_rates(runs, skip):
    """{model: (usd per weighted token, captures)} from every completed capture in `runs`."""
    usd, weighted, count = {}, {}, {}
    try:
        names = sorted(os.listdir(runs))
    except OSError:
        names = []
    for name in names:
        path = os.path.join(runs, name)
        if not name.endswith(".out") or os.path.abspath(path) == skip:
            continue
        try:
            objs = spend_objs(path)
        except SystemExit:
            continue
        results = [o for o in objs if o.get("type") == "result"]
        if not results or not isinstance(results[-1].get("modelUsage"), dict):
            continue
        for model, mu in results[-1]["modelUsage"].items():
            if not isinstance(mu, dict) or not isinstance(mu.get("costUSD"), (int, float)):
                continue
            w = sum(float(mu.get(k) or 0) * f for _, k, f in SPEND_WEIGHTS)
            if w <= 0:
                continue
            usd[model] = usd.get(model, 0.0) + float(mu["costUSD"])
            weighted[model] = weighted.get(model, 0.0) + w
            count[model] = count.get(model, 0) + 1
    return dict((m, (usd[m] / weighted[m], count[m])) for m in usd)


def spend(argv):
    o = flag_args("spend", argv[1:], ("estimate", "runs"), ("estimate",)) if argv else None
    if not argv or argv[0].startswith("--"):
        die("usage: spend <capture> --estimate <usd> [--runs <dir>]")
    capture = argv[0]
    try:
        estimate = float(o["estimate"])
    except ValueError:
        die("spend: --estimate must be a figure in USD, got %s" % o["estimate"])
    runs = o["runs"] or os.path.join(".tickets", "runs")
    if not os.path.isfile(capture):
        sys.stderr.write("sprint-ledger: spend: no capture at %s\n" % capture)
        sys.exit(2)
    objs = spend_objs(capture)

    seen, per_model, tokens = set(), {}, 0
    uses, answered = [], set()
    for ob in objs:
        msg = ob.get("message") if isinstance(ob.get("message"), dict) else {}
        content = msg.get("content") if isinstance(msg.get("content"), list) else []
        for block in content:
            if not isinstance(block, dict):
                continue
            if block.get("type") == "tool_use":
                uses.append((block.get("id"), block.get("name") or "?"))
            elif block.get("type") == "tool_result":
                answered.add(block.get("tool_use_id"))
        if ob.get("type") != "assistant" or not isinstance(msg.get("usage"), dict):
            continue
        mid = msg.get("id")
        if mid in seen:
            continue
        seen.add(mid)
        u = msg["usage"]
        tokens += sum(int(u.get(k) or 0) for k, _, _ in SPEND_WEIGHTS)
        model = msg.get("model") or "?"
        per_model[model] = per_model.get(model, 0.0) + sum(
            float(u.get(k) or 0) * f for k, _, f in SPEND_WEIGHTS)

    results = [ob for ob in objs if ob.get("type") == "result"
               and isinstance(ob.get("total_cost_usd"), (int, float))]
    if results:
        spent, basis = float(results[-1]["total_cost_usd"]), "final"
    else:
        rates = spend_rates(runs, os.path.abspath(capture))
        if per_model and all(m in rates for m in per_model):
            spent = sum(w * rates[m][0] for m, w in per_model.items())
            basis = "calibrated:%d" % min(rates[m][1] for m in per_model)
        elif not per_model:
            spent, basis = 0.0, "no-usage"
        else:
            spent, basis = None, "uncalibrated"

    open_tool = "-"
    for uid, name in uses:
        if uid not in answered:
            open_tool = name
    quiet = max(0, int(datetime.now(timezone.utc).timestamp() - os.path.getmtime(capture)))
    print("spent_usd=%s estimate_usd=%.2f crossed=%s basis=%s tokens=%d quiet_s=%d open_tool=%s" % (
        "unknown" if spent is None else "%.4f" % spent, estimate,
        "unknown" if spent is None else ("yes" if spent >= estimate else "no"),
        basis, tokens, quiet, open_tool))
    sys.exit(0)


if mode == "spend":
    spend(sys.argv[3:])
if mode == "loops":
    loops(sys.argv[3:])
if mode == "reading":
    reading(sys.argv[3:])
if mode == "outcome":
    outcome(sys.argv[3:])
if mode == "envelope":
    envelope(sys.argv[3:])

opts = parse(sys.argv[3:])
if not opts["ledger"]:
    die("--ledger is required")
if mode == "estimate":
    print(estimate(opts))
elif mode == "record":
    if not opts["run"] or not opts["transcripts"]:
        die("record needs --run and --transcripts")
    # FR8: every figure carries the source it was read from and the stamp it was true at. A default
    # cannot satisfy that and must not pretend to -- `--estimate-usd` defaulting to 0.0 appended a
    # committed `| usd | 0.00 | 16.00 | unsourced |`, a figure nobody estimated over a source that
    # is an admission of having none. AC1 is what settles REFUSE rather than LABEL: a record with no
    # estimate cannot hold "an estimate and an actual" for that figure, so there is nothing to
    # label. Validated before `record()` runs, so nothing is appended to a committed ledger first.
    #
    # The three time flags (0253) are absent from this list deliberately. Their default is NO_PRIOR,
    # a declaration that no prior exists -- the honest label AC2 requires -- rather than a figure.
    #
    # 0260: `--no-estimate '<reason>'` is the one way past that refusal, and it is a declaration,
    # never a default -- so it must carry a reason, and it cannot stand beside a figure it denies.
    if opts["no_estimate"] is not None:
        if not opts["no_estimate"].strip():
            die("--no-estimate needs a reason: the declaration is the estimate's provenance, and an "
                "empty one sources nothing")
        # The reason lands inside a table cell, where a `|` or a line break would end the row and
        # drop the figures after it from every later read of the ledger.
        if re.search(r"[|\r\n]", opts["no_estimate"]):
            die("--no-estimate's reason cannot hold '|' or a line break: it is written into a "
                "LEDGER.md table cell")
        if opts["passed_estimate"]:
            die("--no-estimate declares no estimate was made, so it cannot be passed with %s; "
                "drop one or the other" % ", ".join(opts["passed_estimate"]))
        print(record(opts))
        sys.exit(0)
    for flag, key in (("--estimate-tickets", "estimate_tickets"),
                      ("--estimate-tokens", "estimate_tokens"),
                      ("--estimate-usd", "estimate_usd"),
                      ("--estimate-source", "estimate_source")):
        if opts[key] is None:
            die("record needs %s: a figure nobody estimated is not an estimate, and a default "
                "would forge one. A run that made no estimate records with --no-estimate "
                "'<reason>' in place of every --estimate-* flag" % flag)
    print(record(opts))
else:
    die("unknown mode: %s (expected estimate, record, tail-cap, effort, reading, outcome, envelope, loops, or spend)" % mode)
PY
