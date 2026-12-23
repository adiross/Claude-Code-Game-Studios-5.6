#!/usr/bin/env bash
# check.sh — the checks that must pass before a change to the studio framework
# is done. The cloud stop hook (.claude/hooks/on-stop.sh) and CI
# (.github/workflows/framework-checks.yml) both run this one file.
#
# It gives a verdict, so it lives here and not in .claude/scripts/, whose
# helpers only print observations. It checks the framework, not the game: the
# game's own tests are commands.test in project.yaml, and /test-setup gives them
# their own workflow.
#
# Usage: bash scripts/check.sh
# Exit:  0 every check passed; 1 at least one failed.
# Reads only; takes a few seconds. bash 3.2 safe.

set -u
cd "$(dirname "$0")/.." || exit 1
FAILED=""

# report <name> <problem lines, empty when there are none>
report() {
  if [ -n "$2" ]; then
    printf 'FAIL  %s\n' "$1"
    printf '%s\n' "$2" | sed 's/^/      /'
    FAILED="$FAILED
  - $1"
  else
    printf 'ok    %s\n' "$1"
  fi
}

# --- shell scripts parse ---
report "shell syntax" "$(find .claude scripts -name '*.sh' -type f -not -path '.claude/worktrees/*' |
  while IFS= read -r f; do bash -n "$f" 2>&1; done)"

# --- settings.json is valid JSON ---
if command -v jq >/dev/null 2>&1; then
  report "settings.json parses" "$(jq empty .claude/settings.json 2>&1)"
else
  echo "SKIP  settings.json parses: jq is not installed"
fi

# --- every hook settings.json names exists ---
report "registered hooks exist" "$(grep -oE '\.claude/hooks/[A-Za-z0-9_-]+\.sh' .claude/settings.json | sort -u |
  while IFS= read -r f; do [ -f "$f" ] || echo "$f is registered but missing"; done)"

# --- skills: frontmatter closed, required fields there, name matches folder ---
SKILLS="$(bash .claude/scripts/skill-lint.sh all 2>&1)"; RC=$?
BAD="$(printf '%s\n' "$SKILLS" | awk -F'\t' '
  $1 == "NOT_READ" { print; next }
  $1 == "check1" && !($3 == "frontmatter=ok" && $4 == "missing=-" && $5 == "name=match")')"
[ "$RC" -eq 0 ] || BAD="skill-lint.sh exited $RC: $SKILLS"
report "skill frontmatter" "$BAD"

# --- agents: frontmatter parses and nothing in it is ignored ---
AGENTS="$(bash .claude/scripts/agent-check.sh 2>&1)"; RC=$?
BAD="$(printf '%s\n' "$AGENTS" | awk '
  /^AGENT:/ { name = $2; if ($0 !~ /frontmatter=ok/) print name ": " $3 }
  /NOTE: (frontmatter|agent-type-list|preload-off|disallowed-specifier)/ { sub(/^ */, ""); print name ": " $0 }')"
[ "$RC" -eq 0 ] || BAD="agent-check.sh exited $RC: $AGENTS"
report "agent frontmatter" "$BAD"

# --- every .claude/ file the instructions name exists ---
# OPTIONAL: named by a skill as "use it if the project has one".
OPTIONAL=".claude/docs/templates/patch-notes-template.md"
report "referenced files exist" "$(grep -rhoE \
  '\.claude/(agents|docs|engines|genres|hooks|rules|scripts|skills)/[A-Za-z0-9_./-]+\.(awk|gd|json|js|md|sh|tsv|yaml)' \
  CLAUDE.md .claude/agents .claude/rules .claude/skills .claude/docs | sort -u |
  while IFS= read -r f; do
    [ -e "$f" ] || [ "$f" = "$OPTIONAL" ] || echo "$f is named but missing"
  done)"

echo
if [ -n "$FAILED" ]; then
  printf 'Failed:%s\n' "$FAILED"
  exit 1
fi
echo "All checks passed."
