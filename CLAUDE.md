# ai-building-tools

The `queue` · `design` · `prototype` · `develop` · `verify` · `retro` skill suite, and the
backlog scripts they drive. **This repo is public.**

## Conventions
@../ai-building-conventions/CONVENTIONS_CORE.md

## Profile
- collaboration: solo
- company: none
- release: released

`company: none` is not a default — it is the constraint. This repo is public, so **no company
material reaches it**: no court, case or client data, no internal names, no company profile.
`.tickets/config.yml` carries the same rule as `routing.company: none`, and a ticket that
would need a company profile does not belong here.

`release: released` because other machines install this plugin and this project's own sessions run
it. The release is the version bump and the install, not a deploy — see below.

## This project is the tool its sessions are running

Sessions here work a backlog **using** the skills stored in this repo, so an edit to
`skills/**` changes the instructions the *next* session receives and nothing about the current one.
Two consequences, and both have cost real work:

- **For skills, the installed copy is what runs** (the suites run the backlog scripts' *templates*),
  **and the version number does not prove it matches.** Skills
  resolve once at session start from `~/.claude/plugins/cache/`, which can sit at a different
  version than the checkout, or the same version with different bytes. A session has reported a
  rule missing that had shipped the same day. Diff the trees before concluding a rule is absent:
  `diff -rq skills/ ~/.claude/plugins/cache/ai-building-tools/ai-building-tools/<version>/skills/`
  **Nor does the skill's name prove *which* skill answered** — the same failure, a session running
  something other than what this repo holds. A bare `/verify` or `/design` can resolve to a built-in
  or another plugin's skill of that name, silently: `/verify` has loaded a bundled skill whose rules
  are the inverse of this one's. Invoke the stages as `/ai-building-tools:<name>`, and check the
  loaded skill opens with that heading; each `skills/*/SKILL.md` does (0064).
- **When asked to release, or to bump the plugin version, run `tools/release` from the repo root.**
  The chain is push → bump `.claude-plugin/plugin.json` → update the install → restart,
  and every step is silent when skipped. Worse, a step can be *performed*, report success, and
  still not have happened:
  **`claude plugin update` reporting success is not evidence the bytes changed**, and neither is
  the `gitCommitSha` it then writes into `installed_plugins.json` — the cache directory is keyed by
  version, so if the version did not move nothing is re-extracted and the record is updated anyway.
  Both halves of that record were observed wrong on the same evening, in opposite directions.
  `tools/release` does the whole chain in one invocation, refuses before pushing when the version
  has not been bumped, and ends by diffing the resolved install directory against the pushed
  commit; `tools/release verify` makes that comparison on its own.
  A bump refuses on an empty `## Unreleased` in `CHANGELOG.md`: add the notes there first, one per
  behaviour a session will now see differently, and pass `--no-behaviour-change` only when the
  release changes none.

## Where toolkit work comes from

This repo runs its own skills on itself, so every friction it notices is about itself, and a
backlog fed only by that grows without end: on 2026-10-27, 83% of tickets were agent- or
retro-filed and the triage withdrew 67 of them. So a finding from this repo's own sessions is
**held** (`retro` Step 4), not filed, until a project that uses these tools to build something
confirms it, or the user asks. v1 is the capability rows the triage kept (0069, 0070, 0071,
0214); work outside v1 and outside a confirmed finding needs a stated reason.

## Tests

**No new guard greps prose.** Natural language is vague by nature, and a matcher over it grows its
own defect classes faster than it catches regressions: needles a larger figure satisfies, phrases a
rewrap splits, absences nothing can assert. A rule that must hold exactly goes in a script that
refuses when it is broken, with a behaviour test; anything else stays prose, unguarded. An existing
prose guard that reds on a correct rewording is deleted, not re-anchored.

No test runner. The suite is `tests/*.test.sh`, each self-contained (the four `next*` files share
`tests/next-fixture.sh`) and printing its own tally:
`for t in tests/*.test.sh; do "$t" || exit 1; done`. `tools/run-suite` is the faster way, and CI's:
files run several at once, and any file that calls `sleep` runs alone after them, since a busy
machine fails a timed check falsely. The pre-push hook and `tools/release` stay one at a time.
Every guard greps prose, which is why
`testing-conventions.md`'s rules on guards that cannot fail carry unusual weight here — and why
**rewrapping a guarded paragraph is a breaking change**: `grep` is line-based, so an asserted
phrase that straddles a line break cannot be matched at all.

Every file carries the same announce-on-abort block directly after `set -eu` and sets `TALLIED=1`
on the line after its tally, so a file that dies early prints `ABORTED` with its counts so far and
never exits 0. A new file copies the block from a sibling; `tests/abort-announce.test.sh` reds until
it does (0169).

## Portability traps

Scripts and suites run on macOS, Linux and Windows (Git Bash). The pre-push hook tests only the
machine pushing. **Nothing reaches `main` until Linux, Windows and macOS have all passed in CI on that
exact commit, and there is no exception for a run GitHub had no Mac for** (the user's decision,
2026-12-29: security and stability over speed; it replaces the 2026-12-26 waiver). A GitHub ruleset on
`main` enforces it for every push. Open a pull request, wait for the three jobs, then fast-forward
`main` to the tested commit; a squash or the merge button makes a commit CI has not tested. GitHub
cancels the macOS job after about 15 minutes when no Mac is free ("not acquired by Runner"): that is
not a pass, so re-run that job alone and wait, however long it takes. `tools/release` still pushes a new
version commit straight to `main`, which the ruleset refuses, so no release can go out until 0284.
Each of these has been red here:

- **macOS awk** refuses a line break in a `-v` value: pass it through the environment.
- **BSD sed** reads `[ \t]` as including a `t`: use `[[:blank:]]`.
- **BSD grep** without `-E` silently misses an alternative that ends in `$` before a `\|`: use
  `grep -E`.
- **macOS bash 3.2** puts a process between a script and a command it runs in `$(...)`, where dash and
  newer bash do not: a test's stand-in command never takes `$PPID` for the script (2027-01-02).
- **Sort order** follows the locale: `| LC_ALL=C sort` wherever output is compared.
- **Git Bash** rewrites a `<rev>:<path>` argument into a Windows path list: use `git ls-tree`, then
  `cat-file blob`.
- **Python on Windows** writes CRLF, may not default to UTF-8, and reads `USERPROFILE`, not `HOME`:
  set `newline="\n"` and `PYTHONUTF8=1`.
- **Git Bash** has no `pgrep`, `pkill` or `ps -o`; a symlinked `.exe` is a copy without its DLLs;
  `chmod +x` does not set git's index mode; and a directory holding a running script cannot be
  renamed.

## Concurrency

Several sessions work this backlog at once. `references/CONCURRENCY.md` governs every write;
`.tickets/{claim,close,next}` are the scripts that make claims durable. In a plugin repo the
skill and reference files **are** the product, so they are structurally multi-writer and the
file-scope rule is weaker here than it reads. What holds instead is one session per shared file, a
designed wait when every row collides, and no opening a `verify`-held file mid-session:
`references/CONCURRENCY.md`, *The working tree is shared too*.

**One branch per session, pushed as you go; `main` is the gated push** (the user's decision,
2026-11-30, 0257). A session works and commits on the one branch it was given, `main` or its
assigned `claude/*` branch, and creates no further branch; a `claude/*` assignment is not a reason
to switch to `main`. The backlog scripts accept that branch unless the shared branch holds backlog
commits it lacks, and then name `git merge <ref>` as the fix (`references/CONCURRENCY.md`, *The
backlog is written on one branch*). It pushes that branch when a build or verify finishes and when it ends, as
sync that deploys nothing, since a claim made there exists nowhere else until merged. A push to
`main` is the gated step, taken only through `tools/release` or the person's approval of that push.
`.githooks/pre-push` runs the suite on any commit pushed to `main` and refuses a red, so a red
found at that push is fixed before `main` moves, never pushed past with `--no-verify`.
