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
| 0128 | Reshape orchestrate into a sprint that plans, works and closes a slice | verify | ready |  |
| 0260 | Let sprint-ledger record actuals when the run logged no estimate | design | ready |  |
| 0238 | Make prototype levels 2 and 3 work inside a consuming project | design | ready |  |
| 0214 | Add a profile-declared gate that a stage refuses to pass without its artifact | design | ready |  |
| 0069 | Add a live domain-model and decision-record discipline to design and develop | design | ready |  |
| 0070 | Add a structured, feedback-loop-first debugging discipline | design | ready |  |
| 0138 | Decide whether idea capture is a lighter-weight skill than queue's Add, and what triggers it | design | ready |  |
| 0264 | Decide whether conventions resolution gains a rung for a named working directory | design | ready |  |
| 0239 | Codex test | develop | ready |  |
| 0266 | Make the sprint supervisor judge each stage against time and spend estimates instead of killing it at fixed limits | develop | in-progress |  |
| 0267 | Decide how a sprint closes a device AC it cannot deploy, observe whole, or reach production for | design | ready |  |
| 0268 | Have sprint preflight compare a consuming project's backlog scripts with the installed release | develop | ready |  |
| 0269 | Let a session widen touches: on the row it holds, with annotated paths kept whole | develop | ready |  |
| 0270 | Decide where a close_by: develop guard citation lives so it leaves ac_digest alone | design | ready |  |
| 0271 | Decide how a row records being gated on both a person's act and an open ticket | design | ready |  |
| 0272 | Stop handoff counting a gate's other claim commits as the first ticket's undeclared scope | develop | ready |  |
| 0273 | Decide how an unattended design session treats an external fact it cannot check | design | ready |  |

**Read this file with `./next <stage>`, not by eye** — it applies the takeability rules and reads
the graph rather than this cache. Everything that *writes* it is governed by `CONCURRENCY.md` in
the `ai-building-tools` plugin (`references/CONCURRENCY.md` at its root).
