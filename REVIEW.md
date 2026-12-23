# Review instructions

This repo is a template people clone as their game. Failure here means a change
that loses or overwrites someone's work, writes without the approval the project
promises, or breaks a hook or skill on a platform it supports. Those are always
Important.

- A claim about behavior needs a file and a line as evidence.
- If a bug is part of a pattern, say so. The same text often repeats across the
  agents and `team-*` skills, so every copy needs the fix.
- When a rule changes, check the other files that state it: `CLAUDE.md`,
  `.claude/rules/`, `.claude/docs/`, the skill's `CONTRACT.md`, and its spec in
  `studio-tests/`.
- When `.claude/settings.json`, a hook, `scripts/check.sh` or a workflow changes,
  say what it now allows or stops blocking.
- Shell must work in bash 3.2 and in Git Bash on Windows, and hooks must cope
  without `jq` or Python.
- Skip what `scripts/check.sh` already covers: syntax, frontmatter, missing files.
- Style and naming are a Nit. Report five of those at most.
