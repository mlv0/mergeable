---
name: task-checkpoint
description: Checkpoint the task in .task/ so a fresh session can continue.
allowed-tools: Bash(bash "${CLAUDE_PLUGIN_ROOT}/hooks/task-inject.sh" "${CLAUDE_PROJECT_DIR}")
---

# Checkpoint the task

Make `.task/` sufficient for a fresh session to continue without this
conversation. A checkpoint only writes memory.

## 1. Load

Run `bash "${CLAUDE_PLUGIN_ROOT}/hooks/task-inject.sh" "${CLAUDE_PROJECT_DIR}"`.
Its first line says where the task stands:

- `# Active task memory: <folder>`: the rules and the recorded notes follow.
- `# Closed task in this checkout`: stop, the task is closed.
- no output: stop, there is no task here.

## 2. Catch up the notes

Go through the whole conversation. Every FINDING, DEADEND and DECISION in it
must have its entry in `NOTES.md`: append the missing ones, as the rules
describe.

## 3. Rewrite the state

Rewrite `STATE.md`, every part of it:

- **First line**: today's date, where the task stands, any blocker.
- **Next step**: the one action that comes next, as the rules define it.
- **Plan**: finished steps ticked, remaining steps adjusted.
- **Open hypotheses**: settled ones moved out to notes, open ones with how to
  test them.
- **Working set**: the branch, the files in play and the commands, as they
  are now.

If the goal or the scope has shifted from `BRIEF.md`, ask the user whether to
update it.

## 4. Fresh-session test

Run the script from step 1 again. Its output is exactly what a fresh session
will receive. Check "Next step" against that output:

- the file it names exists at that path;
- its command runs as written, with nothing left to fill in;
- it states the result to expect;
- everything else it refers to is in the output: a line of the brief or the
  state, or a note the index lists.

Fix `STATE.md` and run the script again until all four hold.

If the output says OVER BUDGET, move detail from `STATE.md` into notes or
`.task/log/` until it no longer does.

## 5. Report

At most five lines: the notes added, the next step, the hypotheses still open.

When the user asked for the checkpoint, add that it is now safe to `/clear`.
When you ran it yourself, carry on with the next step.
