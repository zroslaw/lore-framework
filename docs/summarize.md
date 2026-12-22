# Session Summarization Process

This process is triggered at the end of a session, as the final phase of finalization (after reflect + merge) or directly via `/lr:summarize`. It writes short, committable markdown records of what happened during the session.

Here, `<framework-root>` means the parent directory of the `docs/` directory containing this file. If you read this file from an absolute path, use scripts and `VERSION` from that same checkout; do not substitute a different installed plugin cache path.

The host agent always receives a **full summary** in its own `sessions/` directory. Each guest (attached via `/lr:attach`, or retained by `/lr:finalize` participant revision) that had lore updates during merge additionally receives a **short guest summary** in its own repo, linking back to the host's canonical record. All summaries for a session share the same UUID. Consulted agents receive nothing — their involvement is recorded in the host summary only.

Summaries are **public artifacts** (committed to each respective agent repo). Lore remains the
durable knowledge; summaries capture *what happened* and include a compact audit of what reflection
selected and how merge changed Lore. The audit is not a second copy of the learned knowledge.

## Step 0 — Announce

**Skip this announcement when another procedure reached this doc** rather than the user
invoking the skill directly — that caller has already announced, and `conventions.md`
§ Skill Purpose Announcement allows one announcement per user invocation.

Print this to the user before doing anything else, filling in any `<placeholder>`:

> Writing a record of this session into the agent's `sessions/` folder. **A summary is not lore**:
> lore is durable knowledge the agent reuses later, a summary is the story of what happened here —
> what changed, what was decided, what was learned. It's a shared artifact your team can read back.

## Relationship to reflect and merge

- **Reflect and merge** iterate per active agent (host plus each guest — attached or retained by participant revision) and update each agent's lore.
- **Summarize** runs **once, session-wide**, composed by the host from its perspective. The host summary is the canonical narrative; short guest summaries link back to it.
- The host summary's **Learning** section is composed from each active agent's retained Reflection
  outcome and Merge handoff. It records the reflection-to-merge outcome without reconstructing
  deleted reflections or duplicating Lore.
- Summarize is **additive and non-blocking**: if it fails (disk, model), reflect and merge stay committed.
- Summarize runs **after** merge so the host narrative can reference the lore changes just made, and so guest summaries can enumerate those changes.

## File layout

**Host summary:**
```
<lore-agent-repo>/agents/<host-agent>/sessions/<YYYY>/<MM>/<YYYY-MM-DD>-<short-uuid>.md
```

**Guest summary (per guest with lore updates — attached or retained by participant revision):**
```
<guest-repo>/agents/<guest-agent>/sessions/<YYYY>/<MM>/<YYYY-MM-DD>-<short-uuid>.md
```

- `<lore-agent-repo>` / `<guest-repo>` — the respective agent's repo (may be the same repo if host and guest share one)
- `<host-agent>` / `<guest-agent>` — the respective agent's directory name
- `<YYYY>/<MM>/` — year and zero-padded month, avoids single-directory bloat over time
- `<short-uuid>` — first 8 hex characters of the session UUIDv4; the full UUID lives in frontmatter and is shared across host and guest summaries for the same session

Directories are created on demand by this process. No pre-existing `sessions/` directory or migration is required.

## Frontmatter schema

```yaml
---
uuid: 550e8400-e29b-41d4-a716-446655440000
framework_version: "29"
start: 2026-04-18T07:40:00Z
end: 2026-04-18T09:30:00Z
host_agent: lore-architect
host_repo: lore-agents
participants:
  - agent: lore-architect
    repo: lore-agents
    role: host
  - agent: masschallenge-judge
    repo: lore-agents
    role: guest
username: yaroslav
full_name: Yaroslav Panasyuk
topics: [session-summaries, finalization]
artifacts:
  - { path: lore-framework/docs/summarize.md, kind: created }
  - { path: lore-framework/skills/summarize/SKILL.md, kind: created }
consulted: []
session:                          # flat map of strings; only known keys appear
  engine: "claude"
  engine_session_id: "0bec15b4-6f6e-4a52-9c2b-3d6a0f1e7a11"
  runner_id: "run-8841"           # any key from whoever ran the session
usage:
  models: [claude-sonnet-5]
  models_source: per-message   # per-message | session-level-last-used | unavailable
  tokens:
    input: 123456
    output: 45678
    cache_read: 90000
    cache_creation: 12000
  cost_usd: 4.32
  cost_source: computed        # reported | computed | unavailable
---
```

Field notes:
- **`uuid`** — UUIDv4 generated this session. Required.
- **`framework_version`** — the framework `VERSION` used to write the summary.
- **`start`** / **`end`** — ISO 8601 UTC. `end` is the time summarize runs. `start` is best-effort from the agent's memory of when the session began — acceptable to round to nearest 5 minutes. See framework improvements backlog for planned reliable capture.
- **`host_agent`** / **`host_repo`** — the agent that hosted this session (the finalization host).
- **`participants`** — host + guests. `role` is `host` or `guest`. `repo` may differ across participants when guests come from a different lore agent repo.
- **`username`** / **`full_name`** — identity of the user running the session. Optional; omit fields that can't be determined.
- **`topics`** — free-form kebab-case tags for later analysis. Reuse tags already seen in prior summaries rather than inventing synonyms.
- **`artifacts`** — files created, modified, or deleted during the session. `kind` is `created`, `modified`, or `deleted`. Paths relative to the workspace root.
- **`consulted`** — agents queried via `/lr:consult` during this session. List of `{ agent, repo }` entries. Empty array if no consults.
- **`session`** — an open, flat key/value map about where this session ran and who started it. Host schema only (guests follow `host_summary_path`, as for `usage`). Every value is a string. An unknown value is an **absent key** (no `null`). Nothing in it is required, a missing value never blocks a summary, and summaries written before v49 have none, so a reader shows "unknown", not an error. The values come from `session-takeover identity` (Step 2b); copy its output as is.
  - **`engine`** — the engine that ran this summarize/finalize. One summary per finalize run: after an engine move it records the engine that ran finalize.
  - **`engine_session_id`** — the engine's own id for this session, when found.
  - **Every other key** belongs to whoever starts or runs the session (a program, a script, a person). The framework copies it and does not interpret it; a new key needs no framework change. Channels: environment variable `LORE_SESSION_<KEY>` (key = the rest, in lower case), or a line `Session <key>: <value>` in the text that started finalize. The line wins over the variable. A given `engine` or `engine_session_id` wins over the framework's own.
  - **Rules** — key `[a-z][a-z0-9_]{0,47}`; value on one line, trimmed, 1–512 characters; at most 32 keys. A bad item is dropped with a warning, never cut. The summary is committed and pushed: **never put secrets in these values.**
- **`usage`** — token/cost/model totals for the session, from Step 2's stats JSON. Host schema only (guests follow `host_summary_path` to reach it — not duplicated). Sub-fields:
  - **`models`** — ordered-unique list of model ids observed this session.
  - **`models_source`** — how the list was gathered: `per-message` (Claude/Codex, full fidelity), `session-level-last-used` (Cursor, only a single session-level `lastUsedModel` is available — not per-message), or `unavailable`.
  - **`tokens`** — `input` / `output` / `cache_read` / `cache_creation` sums. Omitted for engines with no token data (Cursor).
  - **`cost_usd`** — total USD cost. Present only when `cost_source: computed`; omitted otherwise.
  - **`cost_source`** — provenance of the cost: `reported` (engine reported an authoritative dollar figure), `computed` (derived from token totals × a confirmed, cited per-model price — Claude only in v1, and only for models with a known price), or `unavailable` (Codex/Cursor, or any Claude model whose price couldn't be confirmed — no number is guessed).

Unknown fields are tolerated by design — the schema is additive. The `usage` block is additive and tolerant: it is **omitted entirely** when Step 2 was skipped or failed, and a consumer that doesn't know it ignores it.

## Guest frontmatter schema

Guests use a slimmer schema that references the host summary:

```yaml
---
uuid: 550e8400-e29b-41d4-a716-446655440000
date: 2026-04-18
role: guest
host_agent: lore-architect
host_summary_repo: lore-agents
host_summary_path: agents/lore-architect/sessions/2026/04/2026-04-18-550e8400.md
lore_changes:
  - { path: lore/api-retry-behavior.md, kind: created }
  - { path: lore-context.md, kind: modified }
---
```

Field notes (guest schema):
- **`uuid`** — same UUIDv4 as the host summary. This is the correlation key across host and guest summaries.
- **`date`** — session date (same `YYYY-MM-DD` as the host summary).
- **`role`** — always `guest` in guest summaries.
- **`host_agent`** — directory name of the agent that hosted this session.
- **`host_summary_repo`** — repo directory name that owns the host summary (e.g., `lore-agents`). Separate from path so consumers can resolve the repo root in their own checkout.
- **`host_summary_path`** — path to the host summary **relative to the `host_summary_repo` root**, not workspace root. Robust across different checkout layouts.
- **`lore_changes`** — files the guest's merge subagent touched during this session. Paths are relative to the guest's `agents/<guest-name>/` directory. `kind` is `created`, `modified`, or `deleted`.

Guest summaries deliberately omit `start`/`end`/`artifacts`/`consulted`/`topics`/`username`/`full_name` — those belong to the host's canonical record and are one `host_summary_path` hop away.

## Body structure

```markdown
# <one-line descriptive title>

<narrative — 3–7 paragraphs, past tense, third person>

## Learning

### <agent-name>

- **What mattered:** <durable lessons, decisions, or operational insights selected in reflection>
- **Lore changes:** <material paths created, updated, consolidated, simplified, or deleted by merge>
- **Not merged:** <remaining reflection topics and reasons, or None.>
- **Issues:** <confidence-affecting merge anomalies or unavailable evidence, or None.>

## Consultations
<only if any /lr:consult calls occurred during the session>
- **<agent-name>** — brief summary of what was asked and what came back,
  if the exchange materially shaped the session.
```

Title style: verb-led or noun-phrase, under ~10 words, specific (e.g., "Designed session summary feature for lore framework", not "Session work").

The **Learning** section is mandatory in every host summary. It is a concise audit, not part of the
3–7 narrative paragraphs. A finalize summary uses one subsection per active agent, in host-first
order, including agents whose reflection or merge failed. The unavailable-state wording is defined
in Process Step 8.

## Guest body structure

```markdown
# <title — typically the same as the host summary title>

Participated as a guest in a session hosted by **<host-agent>** (`<host_summary_repo>`).
Helped with <one-line summary of contribution>.

## Lore updates

- `<path>` — <one-line why this was added/updated>
- `<path>` — <one-line why this was added/updated>

Full session narrative: `<host_summary_repo>/<host_summary_path>` (same UUID).
```

Keep guest bodies short: one participation sentence, one contribution sentence, a bulleted list of lore updates with one-line reasons, and the back-reference to the host summary. No plot-twists section, no next-steps section — those belong in the host's canonical record. If a reader wants the full story, the back-reference takes them there.

## Narrative prompt

When composing the narrative paragraphs, use this exact structure:

```
Write the session summary in 3–7 paragraphs, past tense, third person
("The session opened with…", "The user pushed back when…"). Cover, in order:

1. Context — what the user came in with: the problem, idea, question,
   or task. What was the starting state and motivation?

2. What happened — the substantive work and decisions. Files touched,
   approaches tried, things decided or built. Focus on outcomes, not every
   keystroke.

3. Plot twists — surprises, corrections, dead ends, assumptions that got
   overturned mid-session. If the direction changed, say why.

4. Where it landed — end state. What was committed, what's deferred, what's
   unresolved. Be honest about incomplete pieces.

5. Next steps — open threads, pending decisions, follow-ups.

Guidance:
- Specific over abstract: name files, decisions, components.
- Public-audience aware: before writing, explicitly check the summary for
  private PII, secrets, credentials, internal client names, or details the
  user would not want shared. Do not include them. If unsure, ask before writing.
- Avoid listicles — flowing prose reads better across many summaries.
- If earlier parts of the session are hazy (context compaction), say so
  plainly rather than inventing detail.
```

## Process

### Step 1: Generate the session UUID

```bash
python3 -c "import uuid; print(uuid.uuid4())"
```

Record the full UUID. Derive `<short-uuid>` = first 8 hex chars (before the first `-`).

### Step 2: Resolve usage metadata from the native session log

This step captures aggregate token, cost, and model usage for the host summary. It is a **required attempt** in every summarize/finalize run, but is additive and non-blocking: every failure is warn-and-continue, and summarize proceeds without the `usage` frontmatter block. This step must never write a transcript or archive to an agent repo.

**"Non-blocking" governs what happens when the commands fail — it is not permission to skip
them.** The two sub-steps below are the attempt; not running them at all is a defect, not a
permitted outcome. A summary whose frontmatter has no `usage:` block and whose run shows no
`session-takeover` invocation is the signature of that defect. If you genuinely cannot complete
the step, you must say so in one line — `warning: usage metadata unavailable — <reason>` — so
the omission is visible rather than silent.

**Run both commands as one shell invocation.** The UUID generated in Step 1 has, by now, already
appeared in the engine's transcript (the `python3` command that printed it *is* a recorded tool
call), so the log can be resolved and consumed in a single pipeline:

```bash
LR_LOG=$("<framework-root>/scripts/session-takeover" --find-by-uuid "<full-uuid>" --engine <engine>) \
  && "<framework-root>/scripts/session-takeover" stats "$LR_LOG" \
       --stats "<scratch>/session-stats.json" \
       --engine <engine>
```

where `<framework-root>` is the framework root resolved at boot (the dir holding `VERSION`) and
`<engine>` is the current engine (`claude`, `codex`, or `cursor`).

**Do not run these as two separate calls, and never retype the resolved path.** Pass it through
the variable. The resolved path is an *encoded* project-directory name in which the engine has
already rewritten characters — Claude Code, for example, replaces `_` with `-`, so a log under
`/var/folders/hg/qg98pkvd2_b36f68gr_qqp7w0000gn/` resolves to a directory spelled
`...-hg-qg98pkvd2-b36f68gr-qqp7w0000gn-...`. Retyped by hand, that reads like a typo of a path
you have seen all session, and "correcting" the hyphens back to underscores yields
`is neither a file nor a known session id` — the observed failure this pipeline exists to
prevent. The path is opaque: copy it, never normalize it.

**How to read the result:**
- **The pipeline printed stats → continue to Step 2b.** This is the success case.
- **Only skip the rest of this step (warn and continue to Step 2b) if `--find-by-uuid` printed _no
  path at all_ on stdout, or exited non-zero.** Since v49 `--find-by-uuid` accepts only a log that
  contains the UUID; it never falls back to another log, because under concurrent sessions that log
  belongs to a different session and would put its usage in this summary. No match means
  `usage` is omitted and the one-line warning is owed — for example Cursor when its printed output
  is not yet in the store, or an engine whose transcript has not flushed the UUID line yet.

The stats verb, for reference — you do not invoke it separately:

   ```bash
   <framework-root>/scripts/session-takeover stats <resolved-log> \
     --stats <scratch>/session-stats.json \
     --engine <engine>
   ```

   The stats JSON carries the models list and `models_source`, token totals (or `tokens: null` when the engine doesn't expose them), cost (`cost_usd` + `cost_source`, the latter one of `reported` / `computed` / `unavailable`), `framework_version`, and `started` — the native log's earliest message timestamp, which also feeds Step 3's `start` (see Step 3). The file remains in `<scratch>` and is never committed.

**Carry the result forward from here.** The stats JSON only matters if it reaches the document, so
record now, as a pending frontmatter field, that the host summary gets a `usage:` block built from
this JSON — `models`, `models_source`, `tokens`, and `cost_usd` / `cost_source` per the schema
above — when you assemble frontmatter in Step 10. Do not rely on reading that later section to
remind you: this document is long, and an agent that pages through it can reach the assembly step
having forgotten that a `usage:` block is owed. If Step 2 produced a stats JSON, a host summary
without `usage:` is incomplete; if it did not, the warning line above is owed instead.

### Step 2b: Resolve the session identity

This step produces the host summary's `session:` block. It is a required attempt and
non-blocking: it never fails a summary and needs no network. Run it once, after Step 2.

Look at the text that started finalize (or this summarize run) for lines of the form
`Session <key>: <value>`. Pass **only those lines, copied exactly**, on standard input. Keep the
quoted `'LORE_SESSION_INPUT'` delimiter, so the shell does not expand the values:

```bash
"<framework-root>/scripts/session-takeover" identity --engine <engine> --lore-uuid "<full-uuid>" --input - <<'LORE_SESSION_INPUT'
Session <key>: <value>
LORE_SESSION_INPUT
```

- No such line → run the same command without `--input -` and without the here-document. Do not
  invent a line, a key, or a value.
- The script also reads the `LORE_SESSION_<KEY>` environment variables. It prints the
  `session:` block as YAML. **Copy it into the frontmatter as is.**
- A `warning:` line on stderr names a dropped item. Say it in one line and continue.
- If the command itself fails, write `session:` with only `engine: "<engine>"` and continue.

`session-takeover archive` remains available as a manual, dormant maintenance command. Summarize and finalize must not invoke it; any future use or redesign requires an explicit feature decision.

### Step 3: Resolve host, participants, and timestamps

- **Host agent and repo** — inside `/lr:finalize`, the finalization host (`finalize.md` § Before Phase 1 — Revise the participants); run standalone, the booted agent.
- **Participants** — the host, plus every other active agent as `guest` — a booted agent that finalize re-designated included; later steps treat every guest as an attached guest. For each, record `agent`, `repo`, `role`.
- **`end`** — now, ISO 8601 UTC: `date -u +%Y-%m-%dT%H:%M:%SZ`.
- **`start`** — if Step 2 succeeded, prefer the native log's earliest message timestamp from the stats JSON — it's the true session start, strictly more accurate and free (already computed). Otherwise, best-effort from session memory, rounded to nearest 5 minutes; if memory is unclear, estimate from observable artifacts (e.g., the earliest timestamp on a file you created this session).

### Step 4: Identify the user

Run, in order, until you have a username:

```bash
id -un 2>/dev/null
```

For full name, try in order, stopping at first non-empty result:

```bash
id -F 2>/dev/null                       # macOS real name
git config user.name 2>/dev/null        # fallback
```

If the username is empty, omit `username`. If full name is empty, omit `full_name`. Do not prompt the user for missing identity fields.

### Step 5: Collect the artifacts list

From the session's in-context memory, list files created, modified, or deleted during the session. For each: `path` (relative to workspace root) and `kind` (`created` / `modified` / `deleted`).

When uncertain, cross-check with `git -C <lore-agent-repo> status` and `git -C <lore-agent-repo> diff --name-status <base>..HEAD` in the relevant repos. The artifacts list is a curated record, not an exhaustive git diff — include files that matter to the session's story, skip incidental touch-ups.

### Step 6: Collect consulted agents

List all agents queried via `/lr:consult` during this session, with their repo. Empty list if none.

### Step 7: Compose the host narrative

Use the narrative prompt above. 3–7 paragraphs, past tense, third person. Title under 10 words.

### Step 8: Compose the Learning section

Always add `## Learning` after the narrative and before optional `## Consultations`.

For a finalize run, compose one subsection per active agent, in host-first order, from that agent's
retained **Reflection outcome** and **Merge handoff**. Use the current-session reflection themes,
as retained by the host and distilled in the handoff, for **What mattered**; use the handoff's file
actions for **Lore changes**, its residual reflection list for **Not merged**, and its anomalies for
**Issues**. The Reflection outcome distinguishes a real zero-topic result from a failed or
unavailable reflection. Never put a carried-over reflection theme under **What mattered**; preserve
its origin when summarizing a Lore change or residual.

Keep each field to one compact bullet; name material agent-relative paths. Preserve meaningful
merge actions: if the merge consolidated or simplified Lore, say so rather than flattening the
action to "updated." Keep the concrete learned fact or decision and its useful reason in **What
mattered**; a category-only phrase such as "updated the monitoring-tool knowledge" is not enough for
this audit. Include `lore-context.md` and `role.md` only when they materially changed. Summarize the
handoffs; do not reproduce reflection files or Lore prose.

Render empty and unavailable states honestly:

- Reflection completed and produced no topics → **What mattered:** `No durable learning identified.`
- Reflection failed or its outcome is missing → say the reflection outcome is unavailable under
  **What mattered** and explain the failure or missing evidence under **Issues**.
- Merge completed without changing Lore → **Lore changes:** `None.`
- Nothing remained after a successful merge → **Not merged:** `None.`
- Merge failed or its handoff is missing → say the merge outcome is unavailable and identify any
  known pending reflections under **Not merged**; record the failure or missing handoff under
  **Issues**. Never translate absence into "no learning."
- Merge did not run after reflection → report the retained reflection outcome, say **Lore changes:**
  `Not assessed; merge did not run.`, and name pending topics under **Not merged**.
- Both phase outcomes are available, reflection succeeded, and merge completed without anomalies →
  **Issues:** `None.` Earlier missing or failed phase evidence always takes precedence.

When `/lr:summarize` is invoked directly and neither reflection nor merge ran in the current
workflow, write exactly:

```markdown
## Learning

Learning was not assessed because no completed reflection-and-merge handoff was available.
```

**That sentence is the entire body of the Learning section in this case.** Do not also emit the
per-agent bullet block (`**What mattered:**` / `**Lore changes:**` / `**Not merged:**` /
`**Issues:**`) described above, and do not merge the two shapes — the bullet block makes
per-phase claims, which is exactly what this case has no evidence for. One heading, one sentence,
nothing else.

If standalone reflection or merge ran earlier in the same session, branch on their retained phase
states using the rules above; do not use the direct-invocation sentence to make a claim about phases
whose state is unknown. Never infer the learning result from a diff.

### Step 9: Choose topics tags

Glance at existing frontmatter in prior summaries to reuse established tags:

```bash
ls <lore-agent-repo>/agents/<host-agent>/sessions/**/*.md 2>/dev/null | head -20
```

If any matches exist, read a few to scan their `topics` field. Prefer reuse over invention. Tags are kebab-case lowercase, typically 3–7 per summary.

Fresh repos with no prior summaries naturally introduce their own tag vocabulary — that's expected.

### Step 10: Assemble the host document

Combine frontmatter + title + narrative + mandatory Learning section + optional Consultations
section.

Add `framework_version` from `<framework-root>/VERSION`.

Add the `session:` block that Step 2b printed, as is.

If Step 2 succeeded, add `usage:` from the stats JSON. Include `cost_usd` only when the stats JSON has a non-null value.

**Before writing the file, confirm Step 2 actually ran.** You should be able to point at a
`session-takeover --find-by-uuid` call in this session, and — unless it printed no path — a
`session-takeover stats` call after it. If neither appears, you skipped a required step: go back
and run Step 2 now. If it ran and failed, the `usage:` block is correctly absent and the
warning line from Step 2 belongs in your output.

### Step 11: Compose guest summaries (if applicable)

For each guest in Step 3's participant list (every `role: guest`) whose merge subagent reported
lore updates (any topic added/modified, or `lore-context.md`/`role.md` modified), compose a short
guest summary. A guest with no lore updates gets no summary. If the session had only a host, skip
this step.

Derive each guest summary from:

- **The host summary** you just composed — title, overarching framing.
- **Your session memory** — what this guest specifically contributed during the session.
- **The merge subagent's return for this guest** — which files changed and why.

Assemble guest frontmatter (see **Guest frontmatter schema** above) and guest body (see **Guest body structure** above). Keep each one short — a participation sentence, a one-line contribution summary, a bulleted list of lore updates with one-line reasons, and the back-reference.

For guest frontmatter, normalize the Merge handoff's semantic action into the closed `kind` schema:
`created` → `created`; `deleted` → `deleted`; and `updated`, `consolidated`, or `simplified` →
`modified`. Preserve the more precise semantic action in the guest body's human-readable reason.

### Step 12: Write the files

Write the host summary first, then each guest summary. Create directories as needed, e.g.:

```bash
mkdir -p <lore-agent-repo>/agents/<host-agent>/sessions/<YYYY>/<MM>
mkdir -p <guest-repo>/agents/<guest-agent>/sessions/<YYYY>/<MM>
```

Use the Write tool for each file on its final path; it overwrites if needed.

### Step 13: Do not commit

Summarize does not commit. When invoked as part of `/lr:finalize`, the final commit+push step covers the host and guest summaries along with reflect/merge output (each repo's changes go into its own commit). When invoked standalone via `/lr:summarize`, leave the new files uncommitted and let the user commit them themselves.

### Step 14: Emit the UUID and display the host summary

Close the summarize step with a block that prints the paths, the UUID, and the host summary contents inline:

```
✓ Host summary written: <path-to-host-summary>
✓ Guest summaries written: <count>
  - <path-to-guest-summary-1>
  - <path-to-guest-summary-2>
Session UUID: <full-uuid>

--- Host Summary ---
<contents of the host summary file>
```

Omit the guest summaries block if none were written. Always include the inline host summary so the user sees what was recorded without having to open the file.

The UUID line is required discipline — it's the only mechanism by which the public summaries can later be correlated to the Claude Code JSONL on the user's machine. The user can later run:

```bash
grep -rl "<full-uuid>" ~/.claude/projects/
```

to find the raw session JSONL if they want to replay or inspect it. The same UUID also finds every host and guest summary for the session in the workspace.

## Failure modes

| Failure | Response |
|---|---|
| Model cannot produce the host narrative | Report error, do not write any files, do not roll back reflect or merge |
| Model cannot produce a specific guest summary | Write the host summary and other guest summaries; skip the failing one with a note |
| Disk write fails for any file | Report the failure with the composed text so the user can copy it manually; other files still get written |
| `id -un` / `id -F` return empty | Omit the affected field, proceed |
| Directory creation fails | Report error for that path, do not write there; other paths proceed |
| Step 2b finds no value | The key is absent; never block the summary |
| Step 2b command fails | Write `session:` with only `engine`; continue |
| Step 2 can't resolve the native log or write stats | Print a one-line warning, omit `usage` frontmatter; write the summary as normal |
| Early session hazy due to compaction | Narrative says so plainly; do not fabricate detail |

Summarize failure never rolls back or poisons reflect or merge.

## Privacy

Session summaries are committed (by `/lr:finalize`) to potentially public repos — and with guest summaries, **possibly multiple repos with different visibility settings**. A guest attached from a different repo may land in a repo with broader or narrower visibility than the host's. Native engine logs remain in their engine-owned locations and are not copied into agent repos by summarize or finalize.

Defence relies on the **composition guidance** baked into the narrative and Learning steps:
public-audience aware, no secrets or sensitive specifics, ask the user mid-compose if unsure. The
Learning section names only publication-safe lessons and paths; it must not quote a sensitive
reflection merely because that reflection was later merged. Guest summaries inherit the same
constraint — the one-line contribution summary should be as safe to publish as the host narrative.
When writing guest summaries, consider each one **against its destination repo specifically** —
content acceptable in the host's repo may not be acceptable in a differently-visible guest repo.

The agent is the sole privacy filter at write time for summaries. Post-hoc review happens via git history — the user sees what was pushed after the fact and can amend or revert if something slipped through.

## Consult handling

`/lr:consult` invocations do not trigger their own finalization — the consultant subagent exits without any state changes. Instead, this session's summary records the consult in:

- `consulted` frontmatter field (agent + repo)
- Optional **Consultations** section in the body, if the exchange materially shaped the session

If no consults happened, omit the section and use `consulted: []`.

## Standalone invocation

`/lr:summarize` can be called on its own without running reflect or merge first. In that case, skip
any narrative references to "after merge" and use Step 8's direct-invocation Learning state when
no phase state exists. If reflection or merge did run, report its retained state instead. Do not
present missing evidence as a negative result. This is useful as a mid-session checkpoint or for
sessions where no lore changes were produced but the work itself is worth recording.

Step 2 (usage metadata) runs in standalone `/lr:summarize` too, not just under finalize — the mechanism lives in one place in this doc, so it behaves the same regardless of caller. A standalone summarize writes only the summary and its optional `usage` frontmatter.
