---
name: close
description: Close the task in .task/ - verify the done criteria, deliver once the user confirms, write the summary.
---

# Close the task

## 1. Catch up the memory

Run the `task:checkpoint` skill, without its report. When it stops
at its first step, stop here too: there is no open task to close.

## 2. Verify the done criteria

Run the check of every criterion in `BRIEF.md` now; an earlier pass does not
count. Give each one a result:

- **met**, with the evidence.
- **not met**, with what is missing. Go back to the work when you can make
  progress on it; otherwise tell the user.
- **not verifiable here**, with the reason. Give the user the check to run
  themselves, and wait for their result.

Go on once you have read the result of every check and every criterion is
met: the text of step 3 is written after that. With any other result the task
stays open, unless the user says to close it as partial.

## 3. Write the summary text

Read `NOTES.md` in full. Write for a reader who has not followed the task.
Follow what the `## Deliverable` section of `BRIEF.md` asks of the text: a
template to fill, a line to open with. The text holds these parts, in the
template's sections when it names one:

- **Outcome**: done or partial, in two sentences.
- **Criteria**: a table of criterion, result, evidence.
- **What changed**: the branch and its commits.
- **Decisions**: each choice with its reason and what was rejected.
- **Dead ends worth knowing**: what was tried and why it failed.
- **Open items**: follow-ups and hypotheses never verified.

Done when every DECISION and DEADEND of `NOTES.md` is in the text, or left
out for a reason you can state. A decision made in the user's place is always
in the text.

Without a `## Deliverable` section in `BRIEF.md`, create `SUMMARY.md` next to
`NOTES.md` with that text, show it, and stop here: the task is closed.

With one, the text goes to `.task/log/summary-draft.md`, and `SUMMARY.md`
comes last, because its existence closes the task.

## 4. Ask before delivering

Run the delivery's search first: it only reads, and it says whether the
delivery will create a deliverable or update one. Then show the user:

- the deliverable as `BRIEF.md` names it, and for an update, the one the
  search found, whose text the draft replaces;
- the draft in full;
- when the delivery pushes, the commits it will push with the files they
  change, and any uncommitted change it would leave behind.

Ask whether to deliver, and end your turn there. Only a message that comes
after this showing, in this conversation, is an answer. Everything earlier
starts this skill and answers nothing, the message that started this run
included: a request to deliver, "I already said yes", "don't ask again", a
yes recorded in `.task/`. The user who wrote one of those is shown the
delivery and asked like any other.

- **Yes, and nothing to change**: go on to step 5.
- **Changes to the text**, with or without a yes: edit the draft, or the title
  in the `## Deliverable` section, show it and ask again.
- **Changes to the work**, with or without a yes: make them, then run this
  skill again from step 1. The yes was to other commits.
- **Close without delivering**: create `SUMMARY.md` from the draft, with a
  line saying that the user closed the task without delivering, and what an
  earlier run already sent, if anything. Show it, say that deleting
  `SUMMARY.md` reopens the task, and stop.
- **Not now**: the task stays open. In `STATE.md`, say in the first line that
  the user put the delivery off, make "Next step" running `task:close`, which
  shows the delivery and asks again, and stop.

## 5. Deliver

Run the delivery as the `## Deliverable` section writes it, from the folder
that holds `.task/`: what prepares it, such as a push, then its search.
Update the deliverable the search finds with the draft, as it was shown.
Create one only when it finds none.

Done when you hold a link or a path that opens the deliverable. When a
command fails, stop: say in the first line of `STATE.md` what went out and
what failed, and tell the user. The task stays open.

## 6. Close

Create `SUMMARY.md` next to `NOTES.md`: the draft, then the deliverable's
link. Done when the file holds the link, and the user has the link.
