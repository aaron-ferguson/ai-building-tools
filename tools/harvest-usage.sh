#!/bin/sh
#
# Harvest aggregate token usage and cost from Claude Code session transcripts (0026, FR10).
#
# Committed rather than run once in a conversation so that 0037 and 0036 can re-run the same
# method against later sessions instead of re-deriving it. The figures it produced on 2026-08-24
# are recorded, with their verdict, in MEASUREMENT.md.
#
# PRIVACY (0026's data-privacy NFR): this reads full conversation transcripts and its output is
# published in a public repo, so it emits ONLY aggregate numbers, skill names and session id
# prefixes. It never reads or prints message text, file contents, or any path it was not given.
# tests/measurement.test.sh asserts both halves: that a sentinel string in a fixture's message
# text does not reach the output, and that every output line stays inside a character set too
# narrow for prose.
#
# THE ONE THING THAT IS NOT OBVIOUS: a single API response is written to the transcript as
# SEVERAL lines — one per content block — and every one of them repeats the same complete `usage`
# object. Summing lines overcounts cost by roughly 2.2x on a real session. A turn is therefore a
# distinct `message.id`, and the first line carrying an id wins.
#
# Usage:
#   tools/harvest-usage.sh <transcript-dir> [--since YYYY-MM-DD] [--until YYYY-MM-DD]
#                          [--sessions] [--by-session] [--exclude <session-id-prefix>]
#                          [--session <session-id-prefix>]...
#
#   --since / --until  keep turns whose UTC timestamp date falls in the range, inclusive
#   --sessions         one row per session as well as the per-skill table
#   --by-session       one row per session as a CONTEXT WINDOW (0041 FR11): skill, turns, elapsed
#                      minutes, context tokens and USD. Elapsed is first-to-last priced turn in the
#                      transcript, so it excludes process start-up and the wait before the first
#                      turn -- an undercount, and labelled as one. tools/sprint-ledger.sh reads
#                      this table for a run; on its own it attributes no run and no closed ticket.
#   --exclude          drop a session by id prefix, repeatable; for the in-flight session that
#                      produced the harvest, whose own cost is not yet complete
#   --session          keep ONLY these sessions, by id prefix, repeatable. A date window is not a
#                      pin on a live store -- MEASUREMENT.md records the window that once selected
#                      30 sessions now returning 42 -- so a figure that has to stay true is
#                      selected by id set and never by --since/--until (0135 FR3). Applied before
#                      --exclude, which still subtracts from whatever this selected.
#   --run              a supervised run's log (.tickets/runs/<id>.jsonl). Adds the three
#                      figures a supervisor is bounded by (0039 AC13): the per-turn FLOOR, the
#                      per-cycle GROWTH as an absolute number, and TURNS per cycle against a
#                      budget. All three are computed over the ONE session the log's
#                      scope_confirmed names in supervisor_session (0163); where it names none and
#                      no --session is given, no bound is reported, because a figure over the whole
#                      store under a heading naming one run is a different quantity wearing that
#                      run's name. An explicit --session takes precedence, for a log predating it. A RATIO of supervisor to stage spend is deliberately not among
#                      them -- it cannot go red, because a longer run improves it while the
#                      supervisor gets steadily worse.
#   --budget           turns-per-cycle budget to judge against (default DEFAULT_TURN_BUDGET).
#                      Keep it equal to the number skills/sprint/SKILL.md states.
#   --legs             with --run: ONLY one line per leg of that session (0175 FR2) -- leg number,
#                      start stamp, first priced turn's USD and the leg's USD -- split on the
#                      session's `resumed` events in the run log, which the transcript cannot see.
#                      With --stage-cap, a CAP line: sprint Step 7's resume cap, computed here once
#                      so the supervisor reads it rather than doing the arithmetic (0175 FR1).
#
# Requires: sh and python3. No packages — a one-directory JSON read does not earn a dependency.

set -eu

if [ $# -lt 1 ]; then
  echo "usage: $0 <transcript-dir> [--since YYYY-MM-DD] [--until YYYY-MM-DD] [--sessions] [--by-session] [--session <prefix>] [--exclude <prefix>] [--run <run-log.jsonl> [--budget N]]" >&2
  exit 2
fi

DIR="$1"; shift
[ -d "$DIR" ] || { echo "no such transcript directory: $DIR" >&2; exit 2; }

export PYTHONUTF8=1
exec python3 - "$DIR" "$@" <<'PY'
import datetime, json, os, re, sys, glob
sys.stdout.reconfigure(newline="\n")

# Per-million-token list rates as (input, output, cache read), and the cache-write multipliers that
# apply to the input rate. Source: the claude-api skill's model table (cached 2026-06-24) and
# shared/prompt-caching.md, read 2026-09-13, for every model but claude-opus-5-5; claude-opus-5-5 from
# the same table (cached 2026-10-06) and prompt-caching.md's "Economics", read 2026-10-08 (0192).
# claude-opus-5-6 from the same two places (table cached 2026-12-10), read 2026-12-26: the same rates
# as claude-opus-5-5, and checked against the CLI's own per-session cost (MEASUREMENT.md).
# Cache read is a per-model RATE, not a global multiplier: 0.1x input for most models, but 0.05x on
# claude-opus-5-5 and claude-opus-5-6 (USD 0.20 against 4.00), so a shared multiplier would overprice
# every read on them.
# A 5-minute cache write is 1.25x input and a 1-hour write 2x, on every model listed. Every model a
# stage session has actually run on belongs here: an unlisted one is an UNPRICED turn, and
# run-20260913T034946Z recorded USD 0.00 for two real sessions on sonnet-4-6.
# claude-sonnet-5-5 and both claude-haiku-5-5 tiers (0254): Anthropic's published pricing page, the
# Pricing row of the claude-api skill's shared/live-sources.md, read 2026-12-02. Its Model pricing
# table gives Sonnet 5.5 cache hits at 0.05x input (USD 0.10 against 2.00), and Haiku 5.5 two rows:
# prompts up to 100,000 tokens at 0.10 in / 0.50 out / 0.01 cache hit, and over 100,000 at 0.50 /
# 2.50 / 0.05. Its "Long context pricing" section defines the prompt as all input tokens, cache
# reads and cache writes included, each request priced on its own; its 5-minute and 1-hour write
# columns are 1.25x and 2x input for both models, as for every model below.
# A TIERED entry is a tuple of (prompt ceiling, input, output, cache read) tiers, ceiling inclusive
# and None on the last; a flat entry is the bare (input, output, cache read).
RATES = {
    "claude-opus-5-6":   (4.00, 20.00, 0.20),
    "claude-opus-5-5":   (4.00, 20.00, 0.20),
    "claude-opus-5":     (5.00, 25.00, 0.50),
    "claude-opus-4-8":   (5.00, 25.00, 0.50),
    "claude-opus-4-7":   (5.00, 25.00, 0.50),
    "claude-opus-4-6":   (5.00, 25.00, 0.50),
    "claude-sonnet-5-5": (2.00, 10.00, 0.10),
    "claude-sonnet-5":   (2.00, 10.00, 0.20),
    "claude-sonnet-4-6": (3.00, 15.00, 0.30),
    "claude-haiku-5-5":  ((100_000, 0.10, 0.50, 0.01), (None, 0.50, 2.50, 0.05)),
    "claude-haiku-4-5":  (1.00, 5.00, 0.10),
}
# Transcripts record some models with a snapshot date (claude-haiku-4-5-20251001) where the table
# keys the bare id, so every such turn went unpriced until the suffix was stripped for the lookup.
DATE_SUFFIX = re.compile(r'-\d{8}$')
# A model id is read from the transcript and printed in a public output, so it is printed only when
# it has the shape of a model id; anything else is named by this placeholder instead (0186).
MODEL_ID_SHAPE = re.compile(r'^[A-Za-z0-9.-]{1,64}$')
UNSHAPED_MODEL_ID = "unrecognised-model-id"
# The turns-per-cycle budget skills/sprint/SKILL.md states. Two files carry this number and
# tests/sprint.test.sh reads BOTH and compares them, rather than restating it a third time.
DEFAULT_TURN_BUDGET = 3

CACHE_WRITE_5M_MULT = 1.25
CACHE_WRITE_1H_MULT = 2.0
M = 1_000_000

# A command marker only counts when the whole user message IS a command block. The same tag
# appears inside tool inputs and outputs in any session that has grepped a transcript, and one
# of those false positives would silently re-attribute every turn after it. The tags arrive in
# either order — `<command-message>` before `<command-name>` for a plugin skill, the reverse for
# a built-in — so the whole-message test is what does the work, not the position of the name.
CMD_ONLY = re.compile(
    r'^(?:\s*<command-(?:name|message|args)>[^<]*</command-(?:name|message|args)>)+\s*$')
CMD_NAME = re.compile(r'<command-name>\s*([^<]+?)\s*</command-name>')
WRAPPER = re.compile(r'<(local-command-caveat|local-command-stdout)>.*?</\1>', re.S)
SKILL_OF = re.compile(r'^/(?:ai-building-tools:)?(queue|design|develop|verify|retro|prototype)$')


def skill_from(marker):
    m = SKILL_OF.match(marker.strip())
    return m.group(1) if m else None


def text_of(content):
    """The user message as a plain string, for marker detection only. Never emitted."""
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        out = []
        for b in content:
            if isinstance(b, dict) and b.get("type") == "text":
                out.append(b.get("text", ""))
        return "\n".join(out)
    return ""


def tiers_of(rates):
    """A RATES entry as its tiers, (prompt ceiling or None, input, output, cache read) each."""
    if isinstance(rates[0], tuple):
        return list(rates)
    return [(None,) + tuple(rates)]


def cost_of(usage, model):
    """(total, output-only) cost in dollars, or None on a model with no published rate."""
    rates = RATES.get(model) or RATES.get(DATE_SUFFIX.sub("", model or ""))
    if rates is None:
        return None
    creation = usage.get("cache_creation") or {}
    w1h = creation.get("ephemeral_1h_input_tokens", 0) or 0
    w5m = creation.get("ephemeral_5m_input_tokens", 0) or 0
    total_creation = usage.get("cache_creation_input_tokens", 0) or 0
    # The tier is chosen by the whole prompt, cache reads and writes included: a turn of 1,000 new
    # tokens over a 120,000-token cached context is a long prompt, priced as one.
    prompt = ((usage.get("input_tokens", 0) or 0) + (usage.get("cache_read_input_tokens", 0) or 0)
              + max(total_creation, w1h + w5m))
    tiers = tiers_of(rates)
    _, inp, outp, cache_read = next(
        (t for t in tiers if t[0] is None or prompt <= t[0]), tiers[-1])
    # Where the split is absent, price the whole write at the cheaper 5-minute rate: a harvest
    # should understate a cost it cannot see rather than invent the expensive half.
    if w1h + w5m == 0:
        w5m = total_creation
    output_cost = (usage.get("output_tokens", 0) or 0) * outp / M
    input_cost = (
        (usage.get("input_tokens", 0) or 0) * inp
        + (usage.get("cache_read_input_tokens", 0) or 0) * cache_read
        + w5m * inp * CACHE_WRITE_5M_MULT
        + w1h * inp * CACHE_WRITE_1H_MULT
    ) / M
    return input_cost + output_cost, output_cost


def context_of(usage):
    return ((usage.get("input_tokens", 0) or 0)
            + (usage.get("cache_read_input_tokens", 0) or 0)
            + (usage.get("cache_creation_input_tokens", 0) or 0))


def marker_skill(message):
    """The skill a command-block user message invokes, or None if it is not one."""
    body = WRAPPER.sub("", text_of(message.get("content"))).strip()
    if not body or not CMD_ONLY.match(body):
        return None
    # Last marker wins: a session opens `/clear` and then the skill, in that order.
    for name in reversed(CMD_NAME.findall(body)):
        skill = skill_from(name)
        if skill:
            return skill
    return None


def parse_args(argv):
    opts = {"since": None, "until": None, "sessions": False, "by_session": False,
            "exclude": [], "session": [],
            "run": None, "budget": DEFAULT_TURN_BUDGET, "legs": None, "stage_cap": None}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--sessions":
            opts["sessions"] = True
        elif a == "--by-session":
            opts["by_session"] = True
        elif a in ("--since", "--until", "--exclude", "--session", "--run", "--budget",
                   "--legs", "--stage-cap"):
            i += 1
            if i >= len(argv):
                sys.exit("%s needs a value" % a)
            if a == "--exclude":
                opts["exclude"].append(argv[i])
            elif a == "--session":
                opts["session"].append(argv[i])
            elif a == "--budget":
                opts["budget"] = int(argv[i])
            elif a == "--stage-cap":
                opts["stage_cap"] = float(argv[i])
            else:
                opts[a[2:]] = argv[i]
        else:
            sys.exit("unknown argument: %s" % a)
        i += 1
    return opts


def harvest_session(path, opts):
    """One session: turns deduplicated by message id, split by the skill in force at the time."""
    per_skill = {}
    current = "unmarked"
    seen = set()
    unpriced = 0
    unpriced_models, unpriced_skills = set(), {}
    for line in open(path, errors="replace"):
        line = line.strip()
        if not line:
            continue
        try:
            d = json.loads(line)
        except ValueError:
            # A transcript being written to right now ends in a partial line. Skipping it loses
            # at most the turn in flight, which is excluded from a pinned harvest anyway; raising
            # would make every harvest of a live store fail.
            continue
        kind = d.get("type")
        if kind == "user":
            current = marker_skill(d.get("message", {})) or current
            continue
        if kind != "assistant":
            continue
        msg = d.get("message", {})
        usage = msg.get("usage")
        if not usage:
            continue
        mid = msg.get("id")
        if mid in seen:          # same response, another content block, same usage object
            continue
        seen.add(mid)
        day = (d.get("timestamp") or "")[:10]
        if opts["since"] and day and day < opts["since"]:
            continue
        if opts["until"] and day and day > opts["until"]:
            continue
        cost = cost_of(usage, msg.get("model"))
        if cost is None:
            unpriced += 1
            unpriced_models.add(printable_model(msg.get("model")))
            unpriced_skills[current] = unpriced_skills.get(current, 0) + 1
            continue
        total_cost, output_cost = cost
        row = per_skill.setdefault(current, blank())
        row["turns"] += 1
        row["cost"] += total_cost
        row["outcost"] += output_cost
        row["ctx"] += context_of(usage)
        row["out"] += usage.get("output_tokens", 0) or 0
        row["read"] += usage.get("cache_read_input_tokens", 0) or 0
        row["write"] += usage.get("cache_creation_input_tokens", 0) or 0
        if day:
            row["days"].add(day)
        stamp = d.get("timestamp") or ""
        if stamp:
            row["first"] = min(row["first"] or stamp, stamp)
            row["last"] = max(row["last"] or stamp, stamp)
    return per_skill, unpriced, unpriced_models, unpriced_skills


def elapsed_minutes(first, last):
    """Minutes between two transcript timestamps, `2026-09-20T10:01:00.000Z` shaped."""
    if not first or not last:
        return 0.0
    def parse(stamp):
        return datetime.datetime.strptime(stamp[:19], "%Y-%m-%dT%H:%M:%S")
    return (parse(last) - parse(first)).total_seconds() / 60.0


def printable_model(model):
    return model if model and MODEL_ID_SHAPE.match(model) else UNSHAPED_MODEL_ID


def blank():
    return {"turns": 0, "cost": 0.0, "outcost": 0.0, "ctx": 0, "out": 0, "read": 0, "write": 0,
            "days": set(), "sessions": 0, "unpriced": 0, "first": None, "last": None}


def add_into(dst, src):
    """Accumulate src into dst. Named for the mutation because it is the point of the function."""
    for key in ("turns", "cost", "outcost", "ctx", "out", "read", "write"):
        dst[key] += src[key]
    dst["days"] |= src["days"]
    # ISO-8601 UTC stamps order as strings, so the window's ends are a min and a max of text.
    for key, pick in (("first", min), ("last", max)):
        both = [v for v in (dst.get(key), src.get(key)) if v]
        dst[key] = pick(both) if both else None


def turn_contexts(path, opts):
    """Every turn's context on one session's transcript, in order. Order is the whole point: the
    FLOOR is the first turn, never the smallest and never the last, and a run that read the wrong
    end would still print a plausible number."""
    out, seen = [], set()
    for line in open(path, errors="replace"):
        line = line.strip()
        if not line:
            continue
        try:
            d = json.loads(line)
        except ValueError:
            continue
        if d.get("type") != "assistant":
            continue
        msg = d.get("message", {})
        usage = msg.get("usage")
        if not usage:
            continue
        mid = msg.get("id")
        if mid in seen:
            continue
        seen.add(mid)
        out.append(context_of(usage))
    return out


def cycles_in(path):
    """How many stage dispatches the run log records. A cycle is a dispatch: the supervisor's
    turn count is divided by this, so counting outcomes instead would undercount a run that was
    killed with a stage in flight -- exactly the run whose figures matter most."""
    n = 0
    for line in open(path, errors="replace"):
        line = line.strip()
        if not line:
            continue
        try:
            d = json.loads(line)
        except ValueError:
            continue
        if d.get("event") == "dispatch":
            n += 1
    return n


def supervisor_session_in(path):
    """The supervising session's id, from the run log's scope_confirmed event, or None.

    0163: the id comes from the LOG rather than a flag because the log is where the ledger already
    pins every other session id, and a bound that depends on someone remembering a flag goes back
    to spanning the whole directory the first time they forget."""
    for line in open(path, errors="replace"):
        line = line.strip()
        if not line:
            continue
        try:
            d = json.loads(line)
        except ValueError:
            continue
        if d.get("event") == "scope_confirmed" and d.get("supervisor_session"):
            return d["supervisor_session"]
    return None


def report_run_bound(directory, opts):
    """FR7's three figures for one supervised run. Prints nothing and returns False when the log
    names no dispatch -- a floor divided by zero cycles is not a bound, and printing a placeholder
    for it is how an unmeasured run comes to look measured."""
    log = opts["run"]
    if not os.path.exists(log):
        print("RUN LOG %s does not exist; no bound reported" % log)
        return False
    cycles = cycles_in(log)
    # 0163: an explicit --session still wins, so the flag remains the escape hatch for a log
    # written before scope_confirmed carried the id. Otherwise the log names the session, and where
    # it names none there is NO BOUND TO REPORT -- a figure over the whole store, printed under a
    # heading naming one run, is a different quantity wearing the run's name. That is how
    # run-20260913T034946Z came to report 4,249 turns for a single run.
    sessions = opts["session"] or []
    if not sessions:
        supervisor = supervisor_session_in(log)
        if not supervisor:
            print("RUN LOG %s: no supervisor session named; no bound reported" % log)
            return False
        sessions = [supervisor]
    contexts = []
    for path in sorted(glob.glob(os.path.join(directory, "*.jsonl"))):
        # The same narrowing the per-skill table gets. Without it a --run bound computed over a
        # shared store reads its FLOOR off whichever session sorts first, which is very often not
        # one of the run's at all.
        sid = os.path.basename(path).split("-")[0]
        if not any(sid.startswith(x) or x.startswith(sid) for x in sessions):
            continue
        contexts.extend(turn_contexts(path, opts))
    if not contexts:
        print("RUN no priced turns in %s; no bound reported" % directory)
        return False
    if cycles < 1:
        print("RUN LOG %s records no dispatch; no bound reported" % log)
        return False
    floor = contexts[0]
    turns = len(contexts)
    growth = (contexts[-1] - floor) / float(cycles)
    per_cycle = turns / float(cycles)
    print("")
    print("RUN BOUND over %d cycles and %d turns, from %s" % (cycles, turns, os.path.basename(log)))
    print("FLOOR    %d tokens — the first turn's context, before any run state exists" % floor)
    print("GROWTH   %.0f tokens per cycle — absolute, not a share of anything" % growth)
    print("TURNS    %.1f per cycle against a budget of %d — %s"
          % (per_cycle, opts["budget"],
             "within" if per_cycle <= opts["budget"] else "OVER"))
    return True


def row(name, r):
    turns = r["turns"] or 1
    return "%-10s| %6d | %7d | %10.2f | %8.4f | %12d | %10d" % (
        name[:10], r.get("sessions", 0), r["turns"], r["cost"], r["cost"] / turns,
        r["ctx"], r["ctx"] // turns)


def skill_row(name, r):
    """One skill's row. A skill whose every turn went unpriced has a row and no dollar figure, and
    any skill with unpriced turns says how many: otherwise a wholly unpriced skill had no row at
    all, and its turns reached only the global UNPRICED line (0192 FR2)."""
    if r["turns"] == 0:
        line = "%-10s| %6d | %7d | %10s | %8s | %12s | %10s" % (
            name[:10], r["sessions"], 0, "unpriced", "-", "-", "-")
    else:
        line = row(name, r)
    if r["unpriced"]:
        line += " | unpriced turns: %d" % r["unpriced"]
    return line


def session_row(sid, skills, r):
    """One session's row. A session with no priced turn prints no dollar figure at all: USD 0.00
    there would be a measured zero for a session that really spent money (0186)."""
    if r["turns"] == 0:
        line = "%-10s| %6d | %7d | %10s | %8s | %12s | %10s" % (
            sid[:10], r["sessions"], 0, "unpriced", "-", "-", "-")
    else:
        line = row(sid, r)
    line += " | " + skills
    if r["unpriced"]:
        line += " | unpriced turns: %d" % r["unpriced"]
    return line


def stamp_of(text):
    """`2026-10-25T09:01:00.000Z` and `2026-10-25T09:01:00Z` alike, as `2026-10-25T09:01:00Z`."""
    return text[:19] + "Z" if text and len(text) >= 19 else None


def resumed_stamps(log, session):
    """When each resumed leg of `session` began: its `resumed` events in the run log, in order."""
    out = []
    for line in open(log, errors="replace"):
        try:
            d = json.loads(line)
        except ValueError:
            continue
        sid = d.get("session_id") or ""
        if d.get("event") != "resumed" or not (sid.startswith(session) or session.startswith(sid)):
            continue
        when = stamp_of(d.get("ts") or d.get("at") or d.get("timestamp") or "")
        if when:
            out.append(when)
    return sorted(out)


def session_turns(directory, session):
    """(stamp, cost or None) for every turn of one session, deduplicated by message id, in time
    order. None is an unpriced turn, kept so a leg containing one is never priced as cheaper."""
    turns, seen = [], set()
    for path in sorted(glob.glob(os.path.join(directory, "*.jsonl"))):
        sid = os.path.basename(path).split("-")[0]
        if not (sid.startswith(session.split("-")[0]) or session.startswith(sid)):
            continue
        for line in open(path, errors="replace"):
            try:
                d = json.loads(line)
            except ValueError:
                continue
            msg = d.get("message", {}) if d.get("type") == "assistant" else {}
            if not msg.get("usage") or msg.get("id") in seen:
                continue
            seen.add(msg.get("id"))
            cost = cost_of(msg["usage"], msg.get("model"))
            turns.append((stamp_of(d.get("timestamp") or ""), None if cost is None else cost[0]))
    return sorted(turns, key=lambda t: t[0] or "")


def report_legs(directory, opts):
    """0175 FR1-FR2. A resume re-pays the session's context floor -- its first priced turn -- so a
    cap of `stage cap - spent` shrinks toward zero across resumes while the unfinished scope does
    not. The floor is a cost of being interrupted, not of scope: every resumed leg's first turn is
    excluded from the spend, and the largest first turn so far is granted back for the next leg."""
    if not opts["run"] or not os.path.exists(opts["run"]):
        sys.exit("--legs needs --run <run-log.jsonl> that exists: the legs are split on its resumed events")
    starts = resumed_stamps(opts["run"], opts["legs"])
    turns = session_turns(directory, opts["legs"])
    if not turns:
        sys.exit("--legs: no turns for session %s in %s" % (opts["legs"], directory))
    bounds = [turns[0][0]] + starts
    legs = []
    for n, start in enumerate(bounds):
        end = bounds[n + 1] if n + 1 < len(bounds) else None
        legs.append([c for when, c in turns if when >= start and (end is None or when < end)])
    for n, costs in enumerate(legs):
        first = "unpriced" if not costs or costs[0] is None else "%.2f" % costs[0]
        total = "unpriced" if not costs or None in costs else "%.2f" % sum(costs)
        print("LEG %d start %s first USD %s leg USD %s" % (n + 1, bounds[n], first, total))
    if opts["stage_cap"] is None:
        return
    if any(not costs or None in costs for costs in legs):
        print("CAP %.2f cap basis unpriced" % opts["stage_cap"])
        return
    spent = sum(sum(costs) for costs in legs)
    repaid = sum(costs[0] for costs in legs[1:])
    repay_next = max(costs[0] for costs in legs)
    cap = opts["stage_cap"] - (spent - repaid) + repay_next
    print("CAP %.2f stage cap %.2f spent %.2f repaid %.2f repay next %.2f"
          % (cap, opts["stage_cap"], spent, repaid, repay_next))


directory = sys.argv[1]
opts = parse_args(sys.argv[2:])
if opts["legs"]:
    report_legs(directory, opts)
    sys.exit(0)

totals, by_skill, session_rows = blank(), {}, []
unpriced_total, unpriced_models = 0, set()
for path in sorted(glob.glob(os.path.join(directory, "*.jsonl"))):
    sid = os.path.basename(path).split("-")[0]
    # --session NARROWS first, --exclude then subtracts. Two filters rather than one because they
    # answer different questions: "which run was this" and "whose cost is not finished yet", and a
    # harvest of a run that also produced the harvest needs both.
    if opts["session"] and not any(sid.startswith(x) or x.startswith(sid)
                                   for x in opts["session"]):
        continue
    if any(sid.startswith(x) or x.startswith(sid) for x in opts["exclude"]):
        continue
    per_skill, unpriced, models, unpriced_skills = harvest_session(path, opts)
    unpriced_total += unpriced
    unpriced_models |= models
    # A session with no priced turn is still a session: dropping it made a five-transcript run
    # harvest as four, and its unpriced turns reached no row (0186).
    if not per_skill and not unpriced:
        continue
    merged = blank()
    for name, r in per_skill.items():
        add_into(merged, r)
        add_into(by_skill.setdefault(name, blank()), r)
    for name in set(per_skill) | set(unpriced_skills):
        by_skill.setdefault(name, blank())["sessions"] += 1
    for name, n in unpriced_skills.items():
        by_skill[name]["unpriced"] += n
    add_into(totals, merged)
    totals["sessions"] += 1
    merged["sessions"] = 1
    merged["unpriced"] = unpriced
    session_rows.append((sid, "/".join(sorted(set(per_skill) | set(unpriced_skills))), merged))

header = "HARVEST of %d sessions" % totals["sessions"]
if unpriced_models:
    header += ", unpriced models: " + " ".join(sorted(unpriced_models))
print(header)
print("RANGE %s to %s" % (min(totals["days"]) if totals["days"] else "none",
                          max(totals["days"]) if totals["days"] else "none"))
def rate_label(model, tiers):
    """One header clause per tier; a tiered model's clauses name the prompt size each covers."""
    out, floor = [], None
    for ceiling, inp, outp, read in tiers:
        clause = "%s in %.2f out %.2f cache read %.2f" % (model, inp, outp, read)
        if ceiling is not None:
            clause += " up to %d prompt tokens" % ceiling
        elif floor is not None:
            clause += " above %d prompt tokens" % floor
        out.append(clause)
        floor = ceiling
    return out


# Derived, never restated: a literal here once named "opus 5" for a run that used only a model the
# table did not carry, so the header and the pricing disagreed with nothing to say so (0192).
print("RATES per million: "
      + ", ".join(clause for model, rates in RATES.items()
                  for clause in rate_label(model, tiers_of(rates)))
      + ", cache write %sx in at 5m and %sx at 1h" % (CACHE_WRITE_5M_MULT, CACHE_WRITE_1H_MULT))
print("")
print("%-10s| %6s | %7s | %10s | %8s | %12s | %10s"
      % ("SKILL", "SESSNS", "TURNS", "COST USD", "USD/TURN", "CONTEXT TOK", "CTX/TURN"))
for name in sorted(by_skill, key=lambda n: -by_skill[n]["cost"]):
    print(skill_row(name, by_skill[name]))
print(row("TOTAL", totals))
if unpriced_total:
    print("UNPRICED turns on a model with no published rate: %d" % unpriced_total)

# Where the context money actually goes. Isolation trades cache READS, at 0.05x-0.1x input, for cache
# WRITES at 1.25x-2x — so a fall in context per turn does not buy a proportional fall in cost,
# and this block is what shows that rather than asserting it.
print("")
print("%-10s| %12s | %12s | %12s | %8s | %8s"
      % ("SKILL", "READ TOK", "WRITE TOK", "OUTPUT TOK", "READ PCT", "OUT PCT"))
for name in sorted(by_skill, key=lambda n: -by_skill[n]["cost"]) + ["TOTAL"]:
    r = totals if name == "TOTAL" else by_skill[name]
    # Its figures are priced turns only, so a wholly unpriced skill has nothing to break down here.
    if r["turns"] == 0 and name != "TOTAL":
        continue
    ctx_tok = r["ctx"] or 1
    cost_usd = r["cost"] or 1.0
    print("%-10s| %12d | %12d | %12d | %7.1f%% | %7.1f%%"
          % (name[:10], r["read"], r["write"], r["out"],
             100.0 * r["read"] / ctx_tok, 100.0 * r["outcost"] / cost_usd))

if opts["sessions"]:
    print("")
    print("%-10s| %6s | %7s | %10s | %8s | %12s | %10s"
          % ("SESSION", "SESSNS", "TURNS", "COST USD", "USD/TURN", "CONTEXT TOK", "CTX/TURN"))
    for sid, skills, r in sorted(session_rows, key=lambda x: -x[2]["cost"]):
        print(session_row(sid, skills, r))

if opts["by_session"]:
    print("")
    print("%-10s| %-10s | %7s | %11s | %12s | %10s"
          % ("SESSION", "SKILL", "TURNS", "ELAPSED MIN", "CONTEXT TOK", "COST USD"))
    for sid, skills, r in sorted(session_rows, key=lambda x: x[2]["first"] or ""):
        if r["turns"] == 0:
            print("%-10s| %-10s | %7d | %11s | %12s | %10s" % (sid[:10], skills[:10], 0, "-", "-", "unpriced"))
            continue
        print("%-10s| %-10s | %7d | %11.1f | %12d | %10.2f"
              % (sid[:10], skills[:10], r["turns"], elapsed_minutes(r["first"], r["last"]),
                 r["ctx"], r["cost"]))
    print("ELAPSED is first to last turn, so it excludes start-up before the first turn")
    print("BY-SESSION attributes no run and no closed tickets, tools/sprint-ledger.sh record does from a run log")

if opts["run"]:
    report_run_bound(directory, opts)
PY
