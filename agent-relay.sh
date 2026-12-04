#!/usr/bin/env bash
# agent-relay — run one task on the best registered assistant; on a usage limit or a signed-out CLI, fail over.
# Agents, their data scope and their task priorities: agents.conf (one line per agent).
# Rules: ROUTING.md. Audit: runs.log. Runs on your machine with the
# official CLIs signed in by you. Never reads or stores credentials.
#
# Usage: ./agent-relay.sh <task-type> "<prompt>"
#   task-type: owner | code | lookup | research | crosscheck
# Override the chain (still filtered by the registry): AGENT_CHAIN="codex claude" ./agent-relay.sh code "..."
# Exit: 0 done · 2 no agent could take it (limit / signed out / blocked) · 1 real failure (no failover).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
REG="$ROOT/agents.conf"
LOG="$ROOT/runs.log"
TYPE="${1:?task-type required}"; PROMPT="${2:?prompt required}"
case "$TYPE" in owner|code|lookup|research|crosscheck) ;; *) echo "unknown task-type: $TYPE" >&2; exit 1 ;; esac

declare -A CMD SCOPE PRIO
while IFS='|' read -r name cmd scope tasks; do
  name="$(echo "$name" | xargs)"; [ -z "$name" ] || [ "${name:0:1}" = "#" ] && continue
  CMD[$name]="$(echo "$cmd" | xargs)"; SCOPE[$name]="$(echo "$scope" | xargs)"
  p="$(echo "$tasks" | tr -d ' ' | tr ',' '\n' | awk -F: -v t="$TYPE" '$1==t{print $2}')"
  [ -n "$p" ] && PRIO[$name]="$p"
done < "$REG"

# Chain = registered agents allowed for this task type, by priority (or the override, filtered the same way).
if [ -n "${AGENT_CHAIN:-}" ]; then
  CHAIN=""; for a in $AGENT_CHAIN; do [ -n "${PRIO[$a]:-}" ] && CHAIN="$CHAIN $a"; done
else
  CHAIN="$(for a in "${!PRIO[@]}"; do echo "${PRIO[$a]} $a"; done | sort -n | awk '{print $2}' | xargs)"
fi
[ -z "$(echo "$CHAIN" | xargs)" ] && { echo "no registered agent may run task-type '$TYPE'" >&2; exit 1; }

LIMIT_RE='usage limit|rate limit|limit reached|quota|RESOURCE_EXHAUSTED|429|too many requests'
UNAVAIL_RE='not logged in|unauthori[sz]ed|401|auth method|please (log|sign) in|login required|not authenticated'
# Guard for excerpt-scope agents: obvious secrets or private-data markers block the run (extend with GUARD_EXTRA).
GUARD_RE='-----BEGIN|AKIA[0-9A-Z]{16}|sk-[A-Za-z0-9_-]{20,}|ghp_[A-Za-z0-9]{20,}|password[[:space:]]*[:=]|api[_-]?key[[:space:]]*[:=]|secret[[:space:]]*[:=]|confidential|internal only'
[ -n "${GUARD_EXTRA:-}" ] && GUARD_RE="$GUARD_RE|$GUARD_EXTRA"
RESUME_NOTE="Read AGENTS.md first. If HANDOFF.md has an 'In flight' entry for this task, resume from it."

log() { printf '%s | %s | %s | %s | %s\n' "$(date -u +%Y-%m-%dT%H:%MZ)" "$1" "$TYPE" "$2" "${3:--}" >> "$LOG"; }

run_agent() { # $1 agent, $2 prompt — official binaries only; word-split the registry command on purpose
  local -a c; read -r -a c <<< "${CMD[$1]}"
  if [ "${SCOPE[$1]}" = excerpt ]; then (cd "$(mktemp -d)" && "${c[@]}" "$2"); else "${c[@]}" "$2"; fi
}

cd "$ROOT"
attempt=0
for agent in $CHAIN; do
  command -v "$agent" >/dev/null || { log "$agent" missing; continue; }
  if [ "${SCOPE[$agent]}" = excerpt ] && printf '%s' "$PROMPT" | grep -qiE -e "$GUARD_RE"; then
    log "$agent" blocked-private; continue
  fi
  p="$PROMPT"
  [ $attempt -gt 0 ] && [ "${SCOPE[$agent]}" = full ] && p="$RESUME_NOTE

$PROMPT"
  out="$(mktemp)"; trap 'rm -f "$out"' EXIT
  if run_agent "$agent" "$p" 2>&1 | tee "$out"; then
    log "$agent" done "$(git rev-parse --short HEAD 2>/dev/null || echo -)"; exit 0
  fi
  if grep -qiE "$LIMIT_RE" "$out"; then log "$agent" limit; attempt=$((attempt + 1)); continue; fi
  if grep -qiE "$UNAVAIL_RE" "$out"; then log "$agent" unavailable; attempt=$((attempt + 1)); continue; fi
  log "$agent" failed; exit 1
done
echo "no agent in [$CHAIN] could take the task (limit, signed out or blocked); task stays in HANDOFF.md" >&2
exit 2
