# agent-relay

A small, dependency-free relay that runs one task across several AI coding CLIs (Claude Code, Codex, Gemini CLI, or
any CLI with a headless mode). It routes by task type and fails over when an agent hits its usage limit or is
signed out. Need-to-know agents are kept away from your files, and every run is logged.

## How it works
- `agents.conf`: one line per agent: its command, its data scope (`full` or `excerpt`) and its task priorities.
- `agent-relay.sh`: picks the chain for the task type, runs the first agent and fails over on a limit or sign-out.
- `AGENTS.md` and `HANDOFF.md`: the shared memory and the resume point, so a failover agent continues without a
  new briefing.
- `ROUTING.md`: the rules. `runs.log`: the audit trail, created on the first run.

## Use
Requires bash 4+ (Git Bash on Windows works) and the official CLIs, each signed in by you.
```bash
./agent-relay.sh lookup "Summarise HANDOFF.md in 5 lines"
./agent-relay.sh research "Summarise this paragraph: ..."     # excerpt-scope agent first
AGENT_CHAIN="codex claude" ./agent-relay.sh code "Fix the failing test in src/x"
```
Exit codes: `0` done · `2` no agent could take the task (limit, signed out or blocked) · `1` real failure.

## Add an agent
Sign in its CLI, then add one line to `agents.conf`. Start new agents at `excerpt` scope.

## Notes
- Limit and sign-in messages differ between CLI versions. Tune `LIMIT_RE` and `UNAVAIL_RE` to the real messages.
- The guard is a pattern check, not a data-loss-prevention system. Still decide yourself what each agent may see.
- Private. All rights reserved.
