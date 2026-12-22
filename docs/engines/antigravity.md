# Engine Profile — Google Antigravity (`agy`)

Selected by `lr-core`'s `detect_engine` (reported as `data.engine` by preflight, consumed at
`agent-boot.md` Step 2) when an `agy` process appears in this session's ancestry, when
`ANTIGRAVITY_AGENT` or `ANTIGRAVITY_CONVERSATION_ID` is set in the environment (checked after
process ancestry so child engines keep their own profile), or when `<framework-root>` lives under
`~/.gemini/config/` or `~/.gemini/antigravity-cli/`. Fills the same five bindings as `claude.md`
(the reference profile). **Where a value here conflicts with a shared procedure doc, this profile
wins for that step.**

Empirical basis: verified on `agy` CLI `1.5.25` (2026-12-07).

## Binding values

| Binding | Value on Antigravity |
|---|---|
| **framework-root** | `${CLAUDE_PLUGIN_ROOT}` is empty here — never rely on it. Use the absolute path self-located in `agent-boot.md` § Framework root. When you spawn a subagent, inline that resolved absolute path into its brief. |
| **invocation-syntax** | Plugin skills load from `skills/<skill>/SKILL.md` via `.antigravity-plugin/plugin.json` (or from `.cursor-skills/lr-<skill>/SKILL.md` when bridged via `.agents/skills.json`), invoked as `/lr-<skill>` or `lr:<skill>`. Registered per-agent shortcuts are workspace-local skills under `<workspace>/.agents/skills/lr-<agent>-agent/SKILL.md` invoked as `/lr-<agent>-agent`. When a skill is not loaded as a command, read its `SKILL.md` directly to resolve `<framework-root>` and follow the named doc under `docs/`. |
| **subagent-spawn** | Use Antigravity's native **`invoke_subagent`** tool. Fan-out = **N parallel `invoke_subagent` calls in a single turn**; do not poll in a loop — the runtime notifies you when subagents complete. Use `TypeName: "self"` for write tasks (such as `process-merge.md`) and `TypeName: "research"` for read-only tasks (`lore-search.md`, `recall.md`, independent review). Supply a distinct 2–5 word `Role` and inline the resolved absolute `<framework-root>` and exact procedure steps in `Prompt`. |
| **memory-file** | `AGENTS.md` (not `CLAUDE.md`). |
| **runtime-bounding** | On `run_command`, set `WaitMsBeforeAsync` (up to `10000` ms) and `NotificationTimeoutSeconds` (`300` for preflight, `180` for attach preflight, `60` for `git pull`) instead of a Claude Bash `timeout` parameter. |

## Capability gates

- **engine-detection** — `agy` appears in process ancestry and `ANTIGRAVITY_AGENT` /
  `ANTIGRAVITY_CONVERSATION_ID` are set in the session environment. Because process ancestry runs
  before the Antigravity environment check, launching `claude` or `codex` inside an Antigravity
  terminal still selects that child engine.
- **teammate-detection** — **inapplicable; always treat an Antigravity session as a normal host
  session.** Claude Agent-Teams (`--agent-id`, `/lr:spawn-teammate`) does not exist here.
- **MCP servers** — Antigravity loads `mcp_config.json` (using `${PLUGIN_ROOT}`) at the plugin
  root and ignores Claude's `.mcp.json`.

## Where per-agent shortcuts live

Antigravity discovers workspace-local skills under `<workspace>/.agents/skills/lr-<agent>-agent/SKILL.md`
(Agent Skills standard: YAML `name: lr-<agent>-agent` matching the directory name plus `description`).
These files are committed in the workspace repo and published by `/lr:workspace-push`.

Note: Codex CLI also scans `<repo-root>/.agents/skills/`, so workspaces carrying both `.codex/skills/`
and `.agents/skills/` expose shortcuts on both trees.

## Registered shortcut bootstrap

When `/lr:register-agent` or `/lr:register-repo` emits an Antigravity per-agent shortcut, use this
exact body after substituting the agent values — **as a single unwrapped line** (see
`register-repo.md` § Resolve the shortcut bootstrap for why):

```markdown
Read the `SKILL.md` for the installed `lr:boot` skill available in this session. Follow its self-location instruction to resolve `<framework-root>`, then read its `docs/agent-boot.md` and boot as agent `<agent-name>` from `<agent-dir-rel>` (relative to the workspace root).
```

Do not substitute `${CLAUDE_PLUGIN_ROOT}`, an absolute plugin path, a workspace checkout, or an
absolute `<agent-dir>` — the shortcut is committed, so every path in it is workspace-relative
(`conventions.md` § Committed Artifacts Carry Relative Paths).

## Fan-out override (merge / recall / consult)

Express parallel fan-outs with `invoke_subagent` rather than Claude's `Agent` tool:

1. **Mechanism.** Issue N parallel `invoke_subagent` calls in one turn (`TypeName: "self"` for
   writes, `TypeName: "research"` for read-only work). Give each call a distinct `Role`.
2. **Inline `<framework-root>` and concrete steps.** Because subagents start fresh without the host
   context, include the resolved absolute `<framework-root>`, target `<agent-dir>`, and explicit task
   instructions in `Prompt`.
3. **Wait reactively.** After launching subagents, stop calling tools if waiting for results;
   Antigravity resumes the host turn when subagent messages arrive.

**Session identity (v49).** Engine session id: env `ANTIGRAVITY_CONVERSATION_ID`. `session-takeover` has no Antigravity log parser, so there is no `usage` block. Other keys of the `session:` map: see `summarize.md` Step 2b.
