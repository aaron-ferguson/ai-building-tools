# Backlog — ai-building-tools

**Stack ranked: line order is the rank**, and reprioritising means moving the line. There is no
priority column — a priority and a position can disagree, and then neither is authoritative — and
no position number (`CONCURRENCY.md`, *Never rewrite `QUEUE.md` by hand*). Do not add either.

**Two columns, because they answer different questions.** `Next` is the *stage* — which skill acts
on the row. `Status` is the *state* — whether anything can act at all. Merged into one column a
reader cannot filter for "work I can start" without already knowing which values are which. Both
vocabularies are defined once, in the `next:` and `status:` comments of an item's frontmatter
(`templates/item.md`), and are **not restated here**: a restated rule is a rule that drifts, and
this file has drifted from that one before. `blocked` is derived from `blocked_by` and never
authored — this column only caches it, `./next --drift` reports where cache and graph disagree,
and the graph wins.

**Only tasks appear here.** A ticket with children is a *project*: never ranked, claimed or built,
and its row leaves this file the moment it gains one (`templates/item.md`, `parent:`). Completed
tickets move to `DONE.md`; dormant scheduled ones live in `SCHEDULED.md`.

The columns are `ID`, `Title`, `Next`, `Status` and `Parent`, and there are no more: **the `ID`
resolves to `items/<id>-*.md` by glob**, and ownership is not a column (`CONCURRENCY.md`,
*Claim tokens*).

| ID | Title | Next | Status | Parent |
|------|-------|------|--------|--------|
| 0274 | Hold the findings gate off while an in-scope row is re-entering queue | develop | ready |  |
| 0281 | Refuse a develop to verify hand-off that names no slice on a ticket with its own Progress | develop | ready |  |
| 0282 | Decide how a criteria contradiction found mid-slice reaches queue without re-dispatching develop | design | in-progress |  |
| 0277 | Resume a waiting row through a script once its person has answered | queue | ready |  |
| 0278 | Release the backlog lock when a backlog script dies writing to a closed pipe | queue | ready |  |
| 0279 | Decide where ./park --repo commits when the tools checkout sits on a main only a release may push | design | ready |  |
| 0280 | Have the sprint supervisor read a deployment's state before relaying its preview URL | queue | ready |  |
| 0238 | Make prototype levels 2 and 3 work inside a consuming project | develop | ready |  |
| 0276 | Decide how queue's script re-sync tells an older install from a newer backlog | design | in-progress |  |
| 0214 | Add a profile-declared gate that a stage refuses to pass without its artifact | develop | ready |  |
| 0069 | Add a live domain-model and decision-record discipline to design and develop | develop | ready |  |
| 0070 | Add a structured, feedback-loop-first debugging discipline | develop | ready |  |
| 0138 | Decide whether idea capture is a lighter-weight skill than queue's Add, and what triggers it | develop | ready |  |
| 0264 | Decide whether conventions resolution gains a rung for a named working directory | design | ready |  |

**Read this file with `./next <stage>`, not by eye** — it applies the takeability rules and reads
the graph rather than this cache. Everything that *writes* it is governed by `CONCURRENCY.md` in
the `ai-building-tools` plugin (`references/CONCURRENCY.md` at its root).
