---
name: task-close
description: Close the task in .task/ - verify the done criteria, write the summary.
---

# Close the task

## 1. Catch up the memory

Run the `mergeable:task-checkpoint` skill, without its report. When it stops
at its first step, stop here too: there is no open task to close.

## 2. Verify the done criteria

Run the check of every criterion in `BRIEF.md` now; an earlier pass does not
count. Give each one a result:

- **met**, with the evidence.
- **not met**, with what is missing. Go back to the work when you can make
  progress on it; otherwise tell the user.
- **not verifiable here**, with the reason. Give the user the check to run
  themselves, and wait for their result.

Write the summary once every criterion is met. With any other result the task
stays open, unless the user says to close it as partial.

## 3. Write the summary

Read `NOTES.md` in full. Create `SUMMARY.md` next to it, written for a
reviewer who has not followed the task, so that it can serve as the merge
request description:

- **Outcome**: done or partial, in two sentences.
- **Criteria**: a table of criterion, result, evidence.
- **What changed**: the branch and its commits.
- **Decisions**: each choice with its reason and what was rejected.
- **Dead ends worth knowing**: what was tried and why it failed.
- **Open items**: follow-ups and hypotheses never verified.

Then show the summary.
