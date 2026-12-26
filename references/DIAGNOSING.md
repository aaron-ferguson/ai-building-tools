# Diagnosing a bug that did not reproduce on the first attempt

Read by `develop` Step 4, only when a `type: bug` item's first reproduction did not go red, or the item
records the symptom as intermittent or not yet reproduced. An ordinary bug never needs this file. Work
the sections in order: each one is the input to the next.

## 1. No hypothesis is tested until a command has gone red

**Build the loop before the theory.** Test no hypothesis about the cause until there is a reproduction
command that you have **already run at least once and seen go red on the reported symptom**. Most of the
effort belongs here, because everything after it is read off this command.

- **One command, and it judges itself**: it exits non-zero on this bug, with no output to interpret.
- **Red on the reported symptom, not on a neighbour.** Compare the failure's own text with the report. A
  different error is a different bug, and fixing it leaves this one in place.
- **Fast enough to run many times.** Cut whatever the symptom survives losing: data, steps, services.
- **An intermittent symptom is a rate, not a verdict.** Loop it, under load where the report had load,
  until it reds at a rate you can state ("3 in 40"). One green run is then no evidence of a fix; the same
  number of runs with none red is.
- **A regression has two ends.** With a commit known good and one known bad, `git bisect run <command>`
  finds the change without a theory.

A command you expect to go red is not one that has. If you cannot get one, go to section 6.

## 2. Rank three to five hypotheses before instrumenting anything

**Jumping to a single hypothesis is the failure this file exists to prevent**: the first plausible cause
gathers supporting evidence, and nobody looks for what would rule it out.

Write down **three to five**, most likely first, each **falsifiable, with its prediction**: "if the
cause is X, then changing Y makes the command go green", or "then the log shows Z before the failure". A
hypothesis that predicts nothing the others do not is not a separate one. Record the list in *Notes &
decisions*, so a later leg does not re-derive it.

## 3. Instrument to tell them apart, one variable at a time

Choose the observation on which the top hypotheses disagree, change **one variable**, and run the
command from section 1. Two changes at once leave a result that belongs to neither. Strike what the
result rules out and re-rank. If all of them fall, write a new list rather than stretching the last one
to fit. Remove the instrumentation before the fix is committed.

## 4. Turn the reproduction into the regression test, at the seam that has the bug

The minimised reproduction becomes the bug's permanent test (`testing-conventions.md`) when a test can
enter by the path that really triggers it.

**Where the only seam available is shallower than that path, write no regression test there.** It would
pass with the bug still present, and read as cover. The missing seam is a finding of its own:

1. Record in *Notes & decisions* the trigger path and the shallowest seam you found.
2. Where an AC requires the regression test, the criterion cannot be met as written: take `develop`
   Step 2's *Only the author changes a criterion* path, `./handoff <id> <token> queue`.

## 5. Redact before you show anything

This work produces logs, traces and captured requests. **Before any command output, log line or captured
artifact goes into a report, an item file or a commit, remove secrets and anything identifying a person
or a specific company, court, case or client.** The rules are `security-conventions.md` and
`data-privacy-conventions.md`. Keep the shape that carries the evidence, such as the error class, the
timing and the count. If redacting would remove the evidence itself, describe it and leave it out.

## 6. When no command will go red

A null result with its attempts recorded is a legitimate outcome. A guessed cause is not: a fix for a bug
nobody reproduced closes the ticket and leaves the symptom.

Record **every attempt** in *Notes & decisions*: the command, how many times it ran, the conditions or
load, and that it stayed green. State no cause. Then release with `./handoff <id> <token> develop`, so
the next leg starts from the record instead of repeating it.
