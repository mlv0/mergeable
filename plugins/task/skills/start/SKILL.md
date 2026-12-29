---
name: start
description: Start a long task - create its memory folder (.task/) in this checkout, then begin the work. Use only when the user or another skill asks to start one.
argument-hint: <what the task is>
allowed-tools: Bash(bash "${CLAUDE_PLUGIN_ROOT}/hooks/task-inject.sh")
---

# Start a long task

The request, from the user or from the skill that runs this one: $ARGUMENTS

## 1. Locate

ROOT is the output of `git rev-parse --show-toplevel`, or the current
directory when this is not a git repository.

If `ROOT/.task/BRIEF.md` exists, there is already a task here. Show its goal
and stop:

- with `ROOT/.task/SUMMARY.md`, it is closed: the user moves or deletes
  `ROOT/.task/` before starting another;
- without it, it is active: the user continues it, or ends it with
  `/task:close`.

## 2. Brief

When the request already holds a brief and a plan, from the user or from
another skill, take them as given and ask nothing more. Add only what the
rest of this step requires and they lack: a check, a delivery command.

Otherwise write the brief from what the user said and what you can read in
the repository. Ask the user, in one batch, only what you cannot infer and
would change the work.

Every done criterion names its check: a command, a test or an artifact. When
the user's criteria are vague ("works well"), propose checkable ones yourself.

Keep the `## Deliverable` section only when the user or the skill that
started this one asks for a delivery outside this checkout: a merge request,
an issue. Its commands are written out in full, under the section's first
line, because `task:close` runs them from the brief alone. A deliverable is
not a done criterion: `task:close` delivers after the criteria are met.

## 3. Files

Create `ROOT/.task/` from the templates in `${CLAUDE_SKILL_DIR}/templates/`.
`BRIEF.md` holds the brief, `STATE.md` a plan of 3 to 7 steps and a first step
concrete enough to execute. `{{slug}}` is a short kebab-case name for the
task, `{{date}}` is the output of `date +%F`.

Write the notes and log files that come with the request now, with the
brief: they exist nowhere else.

## 4. Keep it out of git

Create `ROOT/.task/.gitignore` with the single line `*`: the folder ignores
itself, that file included. In a git repository, done when
`git status --porcelain -- .task`, run from ROOT, prints nothing.

## 5. Load the rules and go

Run `bash "${CLAUDE_PLUGIN_ROOT}/hooks/task-inject.sh"` from ROOT. Its
output is what every later session receives at start. Follow its rules from
now on.

Tell the user, in a few lines: the goal and done criteria as you wrote them
(they can correct `BRIEF.md` at any time), and to run
`/task:checkpoint` before `/clear`.

Then carry out the first step of the plan.
