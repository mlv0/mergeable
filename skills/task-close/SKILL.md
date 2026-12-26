---
name: task-close
description: Close the long task in .task/ - verify every done criterion, then write the summary.
---

# Close the task

## 1. Load

Run `bash "${CLAUDE_SKILL_DIR}/../../hooks/task-inject.sh"`. Its first line
says where the task stands:

- `# Active task memory: <folder>`: that folder is the task's `.task/`. The
  output carries the brief and the state; read `NOTES.md` in full.
- `# Closed task in this checkout`: stop. The task is already closed, and
  deleting `SUMMARY.md` reopens it.
- no output: stop. There is no task here.

## 2. Verify the done criteria

Run the check of every criterion in `BRIEF.md` now; an earlier pass does not
count. Give each one a result:

- **met**, with the evidence
- **not met**, with what is missing
- **not verifiable here**, with the reason

Only a task whose every criterion is met closes on your own call. Any other
result means the task is still open: write no summary.

- **not met**: go back to the work when you can make progress on it; otherwise
  tell the user what is missing.
- **not verifiable here**: give the user the check to run themselves, and wait
  for their result.

Close a task with such a criterion only when the user says so: its outcome is
then partial, and the summary reports each criterion as it stands.

## 3. Catch up the memory

Run the `mergeable:task-checkpoint` skill, without its report.

## 4. Write the summary

Create `SUMMARY.md` in the task folder, written for a reviewer who has not
followed the task, so that it can serve as the merge request description:

- **Outcome**: done or partial, in two sentences.
- **Criteria**: a table of criterion, result, evidence.
- **What changed**: the branch and its commits.
- **Decisions**: each choice with its reason and what was rejected.
- **Dead ends worth knowing**: what was tried and why it failed.
- **Open items**: follow-ups and hypotheses never verified.

## 5. Report

Show the summary. Committing, pushing, merging and removing the worktree stay
with the user: list the ones that remain.
