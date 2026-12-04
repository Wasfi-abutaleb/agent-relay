# AGENTS.md: shared entry point for every assistant

Codex and most CLIs read `AGENTS.md`. Claude Code reads `CLAUDE.md`, and falls back to `AGENTS.md`. Put your own
shared context here, or point to it, so that every full-scope agent starts from the same memory.

## Read first
1. `HANDOFF.md`: the live resume point (in flight · next actions · waiting on you).
2. Your project's own docs, only when the task needs them.

## Rules for every agent
- Do only the task you are given. Your scope and task types are set by your line in `agents.conf`.
- No secrets in files, commits, prompts or logs.
- If you hit a usage limit, write what is done and what is next under "In flight" in `HANDOFF.md`, then stop.
- Results go to files, not chat. The relay logs each run to `runs.log`.
- The primary agent verifies every other agent's result before it counts as done.
