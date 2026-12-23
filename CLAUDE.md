# Claude Code Game Studios -- Game Studio Agent Architecture

Indie game development managed through 49 Claude Code subagents, each owning one domain.

## Technology Stack

- **Engine**: [CHOOSE: Web / Godot 4 / Unity / Unreal Engine 5]
- **Language**: [CHOOSE: TypeScript / GDScript / C# / C++ / Blueprint]
- **Version Control**: Git with trunk-based development
- **Build System**: [SPECIFY after choosing engine]
- **Asset Pipeline**: [SPECIFY after choosing engine]

> **Note**: Engine-specialist agents exist for Godot, Unity, and Unreal with
> dedicated sub-specialists. Use the set matching your engine.
## Project Structure

Code and tests go where the engine's toolchain compiles them:

| `engine.name` | Code root | Test root |
|---|---|---|
| Godot, Web | `src/` | `tests/unit/`, `tests/integration/` |
| Unity | `Assets/` | `Assets/Tests/EditMode/`, `Assets/Tests/PlayMode/` |
| Unreal | `Source/<Module>/` | `Source/<Module>/Private/Tests/` |

Read `src/…` or `tests/unit/…` anywhere as this table's row for the engine;
`engine.code_root` and `engine.test_root` override it. The full map, with the
reasons: `.claude/docs/directory-structure.md`.

`project.yaml` is the config store (engine, specialists, naming, platform,
performance, modes), resolved via `resolve_config`
(`.claude/docs/config-resolution.md`). `.claude/docs/technical-preferences.md` is
the legacy fallback for a key it lacks.

## Engine Version Reference

<!-- ENGINE-REFERENCE-IMPORT: the line under this comment is engine-specific,
     and there is none until an engine is set. /setup-engine, the grow's record
     step and /project-settings (engine.name) write
     @docs/engine-reference/<engine>/VERSION.md here for the chosen engine. Skills
     that need the pinned version read that file on demand either way. -->


## Coordination Rules

- Directors delegate to leads, leads to specialists. Don't skip a tier for a
  complex decision.
- An agent changes files outside its own directories only when delegated to.
  `producer` coordinates a change that crosses domains.
- Disagreements go to the shared parent, else `creative-director` (design) or
  `technical-director` (technical).
- Read a GDD, ADR or the art bible by section: Grep `^#`, then Read that range.
  `validate-read.sh` refuses a whole-file read over 40 KB.
- Never file, open or comment on an issue or pull request in an engine, plugin or
  vendor repository, even when asked. Write a draft and the user submits it.

Before orchestrating several agents, or choosing a model for one, read
`.claude/docs/coordination-rules.md`.

## Collaboration Protocol

**User-driven collaboration, not autonomous execution.**
Every task follows: **Question -> Options -> Decision -> Draft -> Approval**

The first three rules below are the `collaborative` default. When `modes.automation`
(`project.local.yaml`, then `project.yaml`) is `guided` or `autonomous`,
`.claude/docs/automation-modes.md` decides which writes ask first. The other
rules hold in every mode.

- Ask "May I write this to [filepath]?" before using Write/Edit, because the game is
  the user's and a file they did not expect is work to undo
  (exempt: `active.md` appends, agent memory, a subagent's new file at the path
  its orchestrating skill named; see `.claude/rules/agent-memory.md`)
- Show the draft or a summary before asking, so the yes is to something they have seen
- Multi-file changes require explicit approval for the full changeset
- No commits without user instruction
- A skipped or dismissed question is not an answer: act on nothing, re-ask in
  plain text and wait
- Started outside this file's folder? Warn first: hooks, deny rules and the
  ask-first mode load only when Claude Code starts here

See `docs/COLLABORATIVE-DESIGN-PRINCIPLE.md` for full protocol and examples.

> **First session?** Say "make me a game" (`/prototype`), or run `/start` to begin
> the guided onboarding flow.

## Coding Standards

- Gameplay values live in config or data files, never in code. Public APIs get doc
  comments. Inject dependencies rather than reaching for singletons.
- A parse check is not a run: a story that changes something the player can see is
  launched and looked at before it closes, with the screenshot kept in
  `production/qa/evidence/` (`.claude/docs/run-and-observe.md`). `qa.level: minimal`
  waives tests, not the look.
- Never disable or skip a failing test to get a pass; fix the cause. A skipped test
  still looks green, so the bug ships unseen.
- Commits use Conventional Commits, with the story or task ID in the body.

Read `.claude/docs/coding-standards.md` before you write tests, set up CI, judge
test evidence or close a story: it holds the evidence each story type needs and
which gates block. `modes.workflow` sets how many ADRs and GDD sections are
required (`.claude/docs/workflow-modes.md`).

## Context Management

Read `.claude/docs/context-management.md` on demand — it is a reference, not
session context. Two of its conventions are load-bearing and cited by name
elsewhere in the repo, so they are restated here rather than lost:

- **`production/session-state/active.md` is the session checkpoint.** The file is
  the memory, not the conversation. Read it first after any compaction, crash, or
  `/clear`.
- **Helpers in `.claude/scripts/` emit observations, never verdicts.** A script
  that scores or judges will eventually contradict a mode or override it cannot
  see. (Cited by `artifact-check.sh` and `adr-dep-graph.sh`.)
