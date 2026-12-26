---
name: task-start
description: Start a long task - create its memory folder (.task/) in this checkout, then begin the work.
argument-hint: <what the task is>
disable-model-invocation: true
---

# Start a long task

The task, in the user's words: $ARGUMENTS

Set up the memory of this task, then start working on it in this same turn.

## 1. Locate

ROOT is the output of `git rev-parse --show-toplevel`, or the current
directory when this is not a git repository.

If `ROOT/.task/BRIEF.md` exists, there is already a task here:

- With `ROOT/.task/SUMMARY.md`, that task is closed. Move `ROOT/.task/` to
  `~/.claude/task-archive/<repo-name>-<slug>-<date>/` (slug from the title of
  its `BRIEF.md`, date from `date +%F`). Continue once the archive holds the
  files and `ROOT/.task/` no longer exists.
- Without it, that task is still active: show its goal and stop. The user
  continues it, or ends it with `/mergeable:task-close`.

## 2. Brief

Write the brief from what the user said and what you can read in the
repository. Ask the user only what you cannot infer and what would change the
work, in one batch; ask nothing when the request is clear.

Every done criterion names its check: a command, a test or an artifact. When
the user's criteria are vague ("works well"), propose checkable ones yourself.

## 3. Files

Create `ROOT/.task/` from the templates in `${CLAUDE_SKILL_DIR}/templates/`:

| File | Content |
| - | - |
| `BRIEF.md` | the brief |
| `STATE.md` | a plan of 3 to 7 steps, and a first step concrete enough to execute |
| `NOTES.md` | the template as is |

`{{slug}}` is a short kebab-case name for the task, `{{date}}` is the output
of `date +%F`.

## 4. Keep it out of git

In a git repository, run `git status --porcelain -- .task` from ROOT. If it
prints anything, append the line `.task/` to the file named by
`git rev-parse --git-path info/exclude`, and run the status command again. Done
when it prints nothing.

## 5. Load the rules and go

Run `bash "${CLAUDE_SKILL_DIR}/../../hooks/task-inject.sh"` from ROOT. Its
output is what every later session receives at start: the memory rules, the
brief, the state. Follow those rules from now on.

Tell the user, in a few lines: the goal and done criteria as you wrote them
(they can correct `BRIEF.md` at any time), and to run
`/mergeable:task-checkpoint` before `/clear`.

Then carry out the first step of the plan.
