# Artifact gates — a stage that cannot be left until something exists

Read by `queue` when the project's `CLAUDE.md` names a company, and by any stage a backlog script
refuses over one. A project with no profile, or a profile declaring no gate, never meets this file.

An organization can require that a change of some kind does not leave a stage until an artifact
exists. What the gate is called, what it asks and what it demands are the organization's, so they live
in its profile and never in this repo. What is here is the generic mechanism: a declaration, a cached
copy, and scripts that refuse. "Artifact gate" in full, because `gate_max_rows` and the findings gate
already use the short word.

## The declaration

The profile declares its gates under a heading `## Artifact gates`, in one fenced `yaml` block:

```yaml
artifact_gates:
  - name: <gate_name>
    field: <item_field>
    blocks: develop
    question: "<the question that decides whether this change triggers the gate>"
```

Each gate has these four keys, each exactly once:

- **`name`** — what a refusal calls it. Lowercase letters, digits and underscores, a letter first.
- **`field`** — the frontmatter key an item answers it in, of the same form. It may not be a key
  `skills/queue/templates/item.md` already defines.
- **`blocks`** — the stage an item cannot leave while the gate is unmet: `queue`, `design`, `develop`
  or `verify`.
- **`question`** — one quoted string, asked of every new item. Phrase it so yes means the artifact is
  needed.

## The cache

**`.tickets/config.yml` holds the same block at its top level, and that copy is the contract.** No
script reads the profile or `CLAUDE.md`: a profile is prose at a path that differs by machine, and a
machine without it would fail every move over a gate already known here.

`queue` keeps the copy true, as `TRACKER.md` rung 2 does for a tracker. When it opens a backlog whose
`CLAUDE.md` names a company:

1. Resolve the profile. One that cannot be read stops `queue`, by the fail-closed resolution in the
   conventions' `companies/_template.md`.
2. Read its gate block. One that is not exactly the shape above stops `queue` the same way, naming the
   line. In both cases `config.yml` is left as it was.
3. Where the cached block differs, rewrite it whole, commit `config.yml` by pathspec under the backlog
   lock (`CONCURRENCY.md`, *Lock every write to the backlog directory*), and report what changed. A
   profile declaring no gate leaves no block, not an empty one.

The cost is staleness: a gate added to the profile is enforced from the next `queue` pass, and one
removed keeps refusing until then.

## Answering a gate

`queue` asks each cached gate's `question` when it adds an item, and writes the gate's field:

| The field reads | It means | A move past the gate |
|---|---|---|
| no such key | never asked | refused |
| empty | yes: triggered, the artifact does not exist yet | refused |
| `n/a` | no: asked, not triggered | passes |
| anything else | where the artifact is | passes |

An empty field does not hold the item at `queue` unless the gate's `blocks` is `queue`. The stage named
in `blocks` produces the artifact and fills the field before it hands off or closes. The scripts check
that the field is filled; whether the artifact is adequate is that stage's reading.

## The pass rule

**A move passes a gate when it takes an item from the gate's `blocks` stage, or an earlier one, to a
later stage or to `done`**, in the order `queue`, `design`, `develop`, `verify`. Every script that
writes such a move refuses it while the gate is unmet, before it takes the lock:

- `./handoff`, to a later stage;
- `./close`, which leaves `verify`, and on a `close_by: develop` ticket leaves `develop` as well;
- `./capture`, for a draft or a `--split` slice created past the stage, since a new item starts at
  `queue`. A slice is given the answers of the item it is split from;
- `./reopen --resume <stage>`, where the stage is later than the item's own.

A move backwards or within a stage is never checked. An outcome with slices stands at no stage, so its
slices answer the gates and it does not.

`./next` prints a line naming the gate and its field on a row standing at the `blocks` stage unmet. The
row is still offered, because working it may be what produces the artifact.

**A block the scripts cannot read is not "no gate".** Every forward move is refused and `./next` exits
non-zero, each naming the line at fault, until the block is corrected or `queue` rewrites it. An item
open when a gate is first declared has no field, so it is refused at the gate until someone answers.
