# claude_context: agent-relay

Living context. Update every session.

- 2026-12-04: created as a generic, private copy of a personal multi-agent harness. The relay script and
  `agents.conf` registry (adding an agent = one line; scope `full` or `excerpt`; task priorities), `AGENTS.md`
  shared entry, `HANDOFF.md` resume point, `ROUTING.md` rules.
- Tested with stub CLIs: limit → failover; sign-out → skip; real error → stop; owner tasks never fail over;
  excerpt agents run in an empty folder; the guard blocks secret patterns. A real Claude run was verified on Windows
  (Git Bash).
- Open: tune the limit and sign-in regexes against real Codex and Gemini messages.
