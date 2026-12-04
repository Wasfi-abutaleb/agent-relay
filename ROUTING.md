# Routing rules

`agents.conf` is the source of truth: it says who may run each task type, in what order, and with what data scope.

- **owner** tasks (decisions, security, legal, anything external) never fail over to another agent. They wait for
  the primary agent's usage window and are checkpointed in `HANDOFF.md`.
- **Failover:** on a usage limit, or a signed-out or unauthorised CLI, the task moves to the next agent in the chain.
  A full-scope agent then gets a "resume from HANDOFF.md" note. A real error stops the chain, so a person looks at it.
- **Need-to-know:** excerpt-scope agents run in an empty folder and get only the prompt. A guard blocks prompts that
  match obvious secret or private-data patterns. Add your own patterns with `GUARD_EXTRA='regex'`.
- **Audit:** every run appends `time | agent | task-type | result | commit` to `runs.log`.
- Use only each vendor's official CLI, signed in with your own account. Never share or store login tokens.
