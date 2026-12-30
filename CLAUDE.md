# skills

A marketplace of Claude Code plugins, one folder each in `plugins/`. `task` is
the core: it gives each long task its own memory, a local `.task/` folder,
written as the work happens and re-injected at every session start. Its
`ticket` skill builds on that: it takes a ticket to a merge request, as a
task. Its `investigate` skill does the same for a bug that has no ticket
yet: it takes it to an issue. Each plugin's `README.md` is its user-facing
description; read it before changing behaviour.

Working style: be direct, challenge weak choices, lead with a verdict.

## Doctrine

Every change is judged against these. They are written for `task`, and paths
below are relative to `plugins/task/`.

- **Simplest mechanism that works.** A new hook, skill, file or field needs a
  failure that was observed, not one that was imagined. Deferred on that basis:
  a Stop hook that enforces note-taking, a consolidation pass over the notes.
- **State is file existence.** `.task/BRIEF.md` means a task is active,
  `.task/SUMMARY.md` means it is closed. Nothing else records state, so
  nothing can drift out of sync.
- **The files are the interface.** Whatever is built on top reads `.task/`
  directly: those two tests, the first line of `STATE.md` for the status,
  `SUMMARY.md` for the result. The skills are thin verbs over the files.
- **Memory is local.** `.task/` ignores itself through `.task/.gitignore` and
  stays out of every commit. The plugin writes inside `.task/` only; `.git/`
  and the rest of the user's machine are left untouched. Two exceptions: the
  delivery a brief names, which `close` runs after the user's yes, and the
  work branch that `ticket` creates.
- **Write-through.** Notes are written when the thing happens, because the
  conversation can be compacted at any moment. The checkpoint is a gate that
  catches up and tests; it is not where memory gets written.
- **Closed means delivered.** `close` delivers what the brief's Deliverable
  section names, then writes `SUMMARY.md` with the link. Delivery is the one
  thing a task sends out of the checkout, so `close` shows it to the user and
  waits for their yes: a request made before the showing does not count. The
  deliverable is never a done criterion: `close` verifies the criteria before
  it delivers. A brief without that section closes with the summary alone,
  and only the user can close a task without delivering.
- **One source for the rules.** They live in the heredoc of
  `hooks/task-inject.sh`. Skills run that script to load them.
- **Triggers live in the injected rules.** They are in context exactly when a
  task is active. A description is loaded in every session, so it says what
  the skill is and nothing else. `start` and the skills that build on it are
  the exception: they run before the rules are there, so their descriptions
  say when to use them.
- **One command to remember.** `start` runs when the user asks for it, directly
  or through a skill that builds on it. `disable-model-invocation` would block
  those skills, so it stays off. Everything the agent can run on its own is
  idempotent. Moving or deleting `.task/` is the user's to do: nothing in the
  plugin does it.
- **Git is optional, and it is the boundary.** The git toplevel is the root
  when there is one. Keep it over a walk up the parent directories:
  `claude --worktree` nests worktrees inside the main checkout. A session that
  has moved falls back to the checkout it started in (`CLAUDE_PROJECT_DIR`).

## Constraints

- Injected hook output is capped at 10,000 characters. `task-inject.sh` stops
  at 9,500, the rules take about 2,300, and `BRIEF.md` plus `STATE.md` are
  budgeted 5,000. Lengthening the rules means measuring again and updating
  that budget where it is stated.
- Hooks run under Git Bash on Windows. Scripts use bash and git only.
- Skill text follows `/mattpocock-skills:writing-for-agents`: each step ends
  on a checkable completion criterion and states the target behaviour.

## Verify

- `claude plugin validate .` and `claude plugin validate plugins/<name>`
- Run both hook scripts from a scratch repository in each state: no `.task/`,
  active, closed, over budget, and active with the current directory moved to
  another repository.
