---
id: "0267"
title: Decide how a sprint closes a device AC it cannot deploy, observe whole, or reach production for
type: feature
next:
status: done
qa_level: verify
close_by: verify
qa_manual:
size: m
created: 2026-12-09
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/verify/SKILL.md  # Step 3, Step 5
  - skills/queue/SKILL.md  # qa_manual
  - skills/sprint/SKILL.md
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=d4a24504 AC2=a4e81466 AC3=81003585 AC4=5c5bfa19 AC5=86b38dc8
closed: 2026-12-11
---

## Problem

Three verify passes in a consuming project's sprint, 2026-12-08 (verify 0070: 5cd9, e4de, c7a0; verify 0082: b112), from the retro hand-off `.tickets/runs/retro-to-queue-2026-12-09.md` in Traitors-and-Allies (sprint run-20261202T013757Z) (U6):

> (a) verify Step 5's "the deploy belongs to this branch" assumes a deploy separate from a push;
> here a preview is built only by pushing the branch, and a driven dispatch says "do not push", so
> two passes handed off a device AC with no surface carrying the change. (b) A `qa_manual` AC naming
> four platforms closed on one observed plus the owner's acceptance of the rest; verify Step 3 ("an
> AC you cannot verify is a fail") and Step 5's waiting branch do not name partial observation with
> explicit acceptance. (c) An AC whose Given names production (0082 AC6) cannot close in a sprint
> confined to a `shared_branch`; the device check landed on the staging preview and was read as
> closing evidence.

## Functional requirements

- FR1 — (a) `skills/verify/SKILL.md` Step 5: where the surface a `qa_manual` AC names is built only by
  pushing a branch, `verify` does not push it. A push that builds a preview is a push that can trigger a
  deploy, which `git-conventions.md` *Pushing* gates on the person's approval every time, attended or
  not. The AC goes `waiting`, and `## Waiting on` names the person, the push (the branch and the verified
  SHA), the surface it builds and the check to make there. The text says that "the deploy belongs to
  this branch" does not cover a deploy that is a push.
- FR2 — (b) `skills/verify/SKILL.md` Step 3: an AC naming several surfaces (platforms, devices) is
  verified on the surfaces actually observed and on no others. A person's acceptance of a surface nobody
  observed is not evidence. It does not tick the AC, and `verify` does not close on it. If the item
  records that acceptance explicitly (dated, in *Notes & decisions* or an answered `## Waiting on`), the
  route is `queue`, `ready`: the contract the person now wants is narrower than the written one. If no
  acceptance is recorded, the route is `waiting`, and `## Waiting on` names the surfaces nobody observed.
- FR3 — (b) `skills/queue/SKILL.md` Step 1 (narrowing): a narrowing the person has already made
  explicitly in the item is written even when no person is in the session. The AC is rewritten to the
  observed surfaces, and the accepted remainder moves to *Out of scope*, citing the person's dated
  acceptance. A narrowing nobody has made yet still goes `waiting`, as now.
- FR4 — (c) `skills/queue/SKILL.md`, `qa_manual:`: the surface named for each AC is the environment
  the check runs in (branch preview, staging or production), and it is the one the AC's Given names.
  `skills/verify/SKILL.md` Step 3: evidence observed in a different environment from the one the AC's
  Given names is not closing evidence for that AC. Where that environment is out of the session's reach
  (production, from a sprint confined to a shared branch), the route is `waiting`, naming the person
  and the environment. It is never a close and never a fail.

## Acceptance criteria

- [x] AC1 — Given (a), a `qa_manual` device AC whose preview is built only by pushing the branch, in a
  driven `verify`, when a reviewer follows the changed `skills/verify/SKILL.md`, then the one outcome is
  `waiting`, with `## Waiting on` naming the person, the branch, the verified SHA, the surface and the
  check, and no push. Red: the text permits a push, or leaves it unclear whether a push is permitted.
- [x] AC2 — Given (b), a `qa_manual` AC naming four platforms with one observed and the owner's explicit
  acceptance of the rest recorded in the item, when a reviewer follows the changed
  `skills/verify/SKILL.md`, then the one outcome is `queue`, `ready` (re-spec), and the AC is not
  ticked. With no acceptance recorded, the one outcome is `waiting`. Red: either reading allows a close.
- [x] AC3 — Given the re-spec from AC2 arriving at `queue` in a session with no person, when a reviewer
  follows the changed `skills/queue/SKILL.md` Step 1, then `queue` writes the narrowing (the AC rewritten
  to the observed platform, the rest in *Out of scope* citing the dated acceptance) rather than
  re-parking it `waiting`. Red: the text leaves both readings open.
- [x] AC4 — Given (c), an AC whose Given names production, checked only on a staging preview in a
  sprint confined to a shared branch, when a reviewer follows the changed `skills/verify/SKILL.md`, then
  the one outcome is `waiting`, naming the person and production, and the staging check is recorded as
  not closing evidence. Red: a close on the staging evidence, or a fail.
- [x] AC5 — Given the changed `skills/queue/SKILL.md`, when a reviewer reads the `qa_manual:` rule, then
  it requires the surface for each AC to name its environment (branch preview, staging or production),
  matching the AC's Given.

## QA plan

- **Specific checks:** walk situations (a), (b) with and without recorded acceptance, and (c) through
  the changed text, and record the single outcome each one reaches. Confirm that
  `skills/sprint/SKILL.md` needs no change: its push rule already grades a branch push under
  `git-conventions.md` *Pushing*, and FR1 adds no push.
- Run `tests/item-ac-form.test.sh` and the suite green.

## Out of scope

- Building any deploy or preview mechanism; this is about what a stage may conclude.
- Whether verify Step 5's existing CLI deploy (no push) needs the person's approval under
  `deployment-conventions.md`. That question is adjacent, and this ticket does not settle it.

## Notes & decisions

- 2026-12-09 — queue: **minted, `next: design`** — the retro marked it a decision for the person, and
  trigger 1 applies (a decision blocks writing the criteria). Filed, not held: observed in three passes in
  a consuming project. Amend-first: no open row covers device ACs or `qa_manual` close rules.
- 2026-12-11 — design db37: **decided on fact, not taste**. Each of the three questions is settled by a
  rule already written, so nothing waits on a person. A person may reopen any of them.
  1. **Partial observation plus acceptance (b) is a narrowing, not a close.** `queue` Step 1 defines a
     narrowing as weakening what an AC's outcome asserts, and verify Step 3 ticks only on evidence. So
     the owner's acceptance is a person's narrowing, and it goes through `queue` (FR2, FR3).
     *Rejected:* "close with the acceptance recorded beside the tick". It would make a tick mean
     "accepted" in one item and "observed" in another, and verify closes on ticks.
     *Cost accepted:* one extra queue and verify round trip per narrowed AC. FR3 keeps that round trip
     unattended, because the person's decision is already on the record.
  2. **Name the environment per device AC (c): yes, through the existing `qa_manual:` surface field**
     (FR4), not a new field. An AC whose Given names production is still written. It routes to
     `waiting`, which is the 0263 rule (an action reserved to a person goes in `qa_manual`).
     *Rejected:* refusing to write such an AC into a sprint. The AC is correct, and the sprint just
     cannot discharge it.
  3. **Push to build a preview (a): no.** `git-conventions.md` *Pushing* gates a push that can trigger a
     deploy on approval every time, and a preview build is a deploy. So the AC goes `waiting` and names
     the push (FR1). *Rejected:* treating the push as a sync push. That holds only where the push
     triggers nothing, and this one does. `skills/sprint/SKILL.md` needs no change, because its push rule
     already defers to *Pushing*.
  - **Criteria:** the original AC1 is replaced by AC1–AC5, one or more per situation, as the QA plan
    asked. FR1 is replaced by FR1–FR4. `qa_level: verify` and `close_by: verify` still fit: the
    deliverable is skill prose that a reviewer walks.
  - **Depends on:** the reading that a preview deploy is "a deploy" under *Pushing*. Both
    `environment-conventions.md` (ephemeral preview environments) and `deployment-conventions.md` call a
    preview a deploy.
- 2026-12-11 — develop 7483: **built in f885223**. `skills/verify/SKILL.md` Step 3 gains *A device AC
  is verified where it was observed* (FR2, FR4's verify half); Step 5 gains *A deploy that is a push is
  not this branch's* after the deploy paragraph (FR1); `skills/queue/SKILL.md` Step 1's narrowing rule
  writes an explicit, dated narrowing unattended (FR3), and `qa_manual:` requires the surface to name
  its environment matching the Given (FR4, AC5). Walk-through, reasoned from the text, for verify to
  re-walk: (a) → `waiting`, no push, brief names person/branch/SHA/surface/check (AC1); (b) with
  recorded acceptance → `queue`, `ready`, AC unticked; without → `waiting` (AC2); the re-spec at an
  unattended `queue` writes the narrowing (AC3); (c) → `waiting` naming person and production, staging
  evidence recorded as not closing (AC4). The new Step 3 paragraph says outright that the "cannot verify
  is a fail" sentence above it does not apply, so AC4's "never a fail" has no competing reading.
  `skills/sprint/SKILL.md` untouched, per the QA plan. Not changed, outside FR4's named file:
  `skills/queue/templates/item.md`'s `qa_manual:` comment still shows the environment-less example
  `AC1-AC3 — iPhone Safari, the author`. No guard added: every AC is prose a reviewer walks, and the
  repo forbids new prose greps. Suite green at f885223 (clean tree). Size: verify 48851 and queue 56252
  bytes, both inside their argued-at + margin bounds.
- 2026-12-11 — verify c474: **FAIL on AC3; AC1, AC2, AC4, AC5 hold.** The new exception at
  `skills/queue/SKILL.md:185-188` (an explicit, dated narrowing is written unattended) sits beside two
  unchanged sentences that forbid it, so AC3's red holds: "the text leaves both readings open".
  (1) `skills/queue/SKILL.md:180`, the bullet's own bold headline, still reads **"A re-specify repairs
  or narrows, and only a repair may be written unattended."** That is categorical, and the exception
  five lines below contradicts it. (2) `skills/sprint/SKILL.md:614-618`, the bounce `queue` prompt.
  This is the text an unattended queue session in AC3's Given actually receives. It still says "where
  only a narrowing would make them meetable the session writes no criteria and hands off: `status:
  waiting`". **The constraint:** no sentence that an unattended `queue` re-spec session reads may
  forbid writing a narrowing the person has already recorded explicitly and dated in the item. Line 180
  and the sprint bounce prompt must both admit that case, as the new sentence already does. Nothing else
  changes. The QA plan's "sprint needs no change" was about the push rule (FR1), and that still holds.
  Not part of the verdict: `skills/queue/templates/item.md:53`'s `qa_manual:` example still has no
  environment. Develop recorded this, and AC5 names only the queue skill.
- 2026-12-11 — develop 5d6c: **re-built to verify c474 in 9ec20a8**. Both sentences it named now admit
  the case: `skills/queue/SKILL.md` Step 1's *Re-specify* headline reads "Unattended, it writes a
  repair, and a narrowing only when the person has already made it explicitly and dated it in the
  item", and the sprint bounce `queue` prompt (`skills/sprint/SKILL.md`, the "A dispatch after a
  bounce" bullet) says the session writes that narrowing when it is recorded and dated in the item,
  and otherwise hands off `waiting` as before. Grepped `skills/queue/`, `skills/sprint/` and
  `references/` for every other "narrow" sentence (run): the rest are the supervisor's own escalation
  rule (`skills/sprint/SKILL.md`, *It escalates a design question or a narrowed contract*), which is
  read by the supervisor, not by the queue session, and defers to `queue`'s *Re-specify* for where
  repair ends and narrowing starts. It is left unchanged, per c474's "nothing else changes". No
  guard matched either old phrase (grep of `tests/`, run). Suite green at 9ec20a8, tree clean.
- 2026-12-11 — verify f896: **PASS, all five ACs**, re-walked from the text at fd40f76 (ticks from
  c474 not reused). AC3 now holds: `skills/queue/SKILL.md` Step 1's *Re-specify* headline, its detail
  sentence and the sprint bounce `queue` prompt all say an unattended session writes a narrowing the
  person already recorded and dated, and hands off `waiting` otherwise; no sentence an unattended
  `queue` session reads forbids it. Not part of the verdict: the supervisor's own escalation list
  (`skills/sprint/SKILL.md`, *It escalates a design question or a narrowed contract*) still names "a
  repair that would narrow the outcome" as an escalation without the recorded-acceptance exception, so
  a supervisor could stop before dispatching the `queue` session AC3 describes; parked as a finding.
  `skills/queue/templates/item.md`'s environment-less `qa_manual:` example likewise remains (c474).

## QA evidence

Conventions: ../ai-building-conventions
Command: `git status --porcelain; for t in tests/*.test.sh; do "$t" || true; done` (`commands.unit_by_file`, each file's rc and tally captured)
at fd40f76, tree clean. `qa_level: verify`: the scripted assertion the QA plan names,
`tests/item-ac-form.test.sh`, printed `8 passed, 0 failed`; all 52 files exited 0. Copy executed: the
repo copy was walked; the installed 0.9.59 skill loaded this session predates f885223.
`ac_digest`: `./next --ac-digest 0267 --check` → `0267: ac_digest matches`.

| AC | How checked | Result |
|---|---|---|
| AC1 (a) push-built preview | Walked `skills/verify/SKILL.md` Step 5, *A deploy that is a push is not this branch's*: `verify` does not push; the AC goes `waiting`; `## Waiting on` names person, branch, verified SHA, surface, check; "the deploy belongs to this branch" excluded by name. Step 5 *Do not push* and the sprint push rule agree. | pass — one outcome, `waiting`, no push |
| AC2 (b) four platforms, one observed | Walked Step 3, *A device AC is verified where it was observed*: acceptance "ticks nothing and is never closed on"; recorded dated acceptance → `queue`, `ready`; none → `waiting` naming unobserved surfaces. | pass — no reading closes |
| AC3 (b) re-spec at unattended queue | Walked `skills/queue/SKILL.md` Step 1 *Re-specify* (headline now "Unattended, it writes a repair, and a narrowing only when the person has already made it explicitly and dated it in the item", detail sentence writes AC to observed surface + remainder to *Out of scope* citing dated acceptance) and the sprint bounce `queue` prompt (writes that narrowing if recorded and dated, else `waiting`). Grepped `narrow` across `skills/queue`, `skills/sprint`, `skills/verify`, `references/`: no sentence read by the `queue` session forbids it. | pass — one reading (c474's two contradictions gone) |
| AC4 (c) production Given, staging evidence | Walked Step 3, same paragraph: staging evidence "not closing evidence", recorded as such; out-of-reach production → `waiting` naming person and environment, "never a close and never a fail", overriding the cannot-verify-is-fail sentence. | pass |
| AC5 `qa_manual:` environment | Read `skills/queue/SKILL.md` `qa_manual:` rule: "The surface names the environment the check runs in (branch preview, staging or production), and it is the one the AC's Given names"; example names "on the branch preview". | pass |
| Clause table / mutation | Every AC is prose a reviewer walks; no automated check exists and the repo forbids new prose guards (CLAUDE.md, *Tests*). No mutation possible; the walk is the evidence. | n/a — unguarded by design |
| NFRs | None declared. Always-on pass (`CONVENTIONS_CORE.md`): prose-only change, no company material, repo-relative paths. | pass |

Evidence set: `skills/verify/SKILL.md`, `skills/queue/SKILL.md`, `skills/sprint/SKILL.md`, `references/`, `tests/item-ac-form.test.sh`.
Dirty set at Step 2: empty. Final capture: empty. Intersection: empty, so not advisory.
