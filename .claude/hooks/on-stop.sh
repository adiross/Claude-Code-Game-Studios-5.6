#!/bin/bash
# Claude Code Stop hook: in a cloud session, runs scripts/check.sh before Claude
# may stop, and sends Claude back to fix what failed.
#
# Cloud only, because hooks run outside the sandbox and nobody is watching a
# cloud session. On your own machine, run scripts/check.sh when you want it.
#
# Exit behavior:
#   exit 0 = Claude may stop: not a cloud session, checks passed, or gave up
#   exit 2 = checks failed; Claude reads stderr and tries again
# Any other code reads as a broken hook, and Claude would stop anyway.
#
# Gives up after MAX_TRIES failures in one turn, so a check that cannot pass does
# not hold the session forever. It says so, and CI still runs the same checks.
#
# Input schema (Stop): { "session_id": "...", "stop_hook_active": true|false }
# stop_hook_active is false on a turn's first stop, which starts a new count.

MAX_TRIES=3

[ "${CLAUDE_CODE_REMOTE:-}" = "true" ] || exit 0
INPUT=$(cat)
cd "${CLAUDE_PROJECT_DIR:-$(dirname "${BASH_SOURCE[0]}")/../..}" 2>/dev/null || exit 0
[ -f scripts/check.sh ] || exit 0

SESSION=$(printf '%s' "$INPUT" | grep -oE '"session_id"[[:space:]]*:[[:space:]]*"[A-Za-z0-9_-]+"' | head -1 | sed 's/.*"\([^"]*\)"$/\1/')
COUNT_FILE="${TMPDIR:-/tmp}/ccgs-on-stop-${SESSION:-unknown}"

OUT=$(bash scripts/check.sh 2>&1) && { rm -f "$COUNT_FILE"; exit 0; }

TRIES=0
if printf '%s' "$INPUT" | grep -qE '"stop_hook_active"[[:space:]]*:[[:space:]]*true'; then
  TRIES=$(cat "$COUNT_FILE" 2>/dev/null)
  case "$TRIES" in ''|*[!0-9]*) TRIES=0 ;; esac
fi
TRIES=$((TRIES + 1))

if [ "$TRIES" -ge "$MAX_TRIES" ]; then
  rm -f "$COUNT_FILE"
  echo '{"systemMessage":"scripts/check.sh still fails after 3 tries, so Claude was allowed to stop. Run it to see what is left; CI will fail on the same checks."}'
  exit 0
fi

# If the count cannot be saved, the cap could never be reached: let Claude stop.
echo "$TRIES" > "$COUNT_FILE" 2>/dev/null || exit 0
{
  echo "scripts/check.sh failed (try $TRIES of $MAX_TRIES). Fix the cause, not the check:"
  printf '%s\n' "$OUT" | grep -v '^ok '
} >&2
echo "Checks failed"
exit 2
