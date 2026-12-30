# Design

This repository is a marketplace of Claude Code plugins. `task` is the core: it gives one long task its own memory. This document says how the plugins are divided, and why.

## Problem

A long task outlives one conversation. Compaction keeps what was done and loses why. A new session starts from nothing. Project-wide memory goes stale when the code changes.

## Principles

- **Simplest mechanism that works.** A new hook, skill, file or field needs an observed failure, not an imagined one.
- **State is file existence.** `.task/BRIEF.md` means a task is active. `.task/SUMMARY.md` means it is closed. Nothing else records state.
- **The files are the interface.** Anything built on a task reads and writes `.task/` directly. Skills are thin verbs over the files.
- **Memory is local.** `.task/` ignores itself and is never committed.
- **Write-through.** A note is written when the thing happens, because the conversation can be compacted at any moment.
- **One source for the rules.** The session-start hook prints them. Skills run the same script and follow its output.

## Layers

| Layer | Plugin | Role | Status |
| - | - | - | - |
| Core | `task` | The memory of one task: brief, state, notes, summary. | Exists. |
| Wrapper | `task:ticket`, a skill of `task` | Turn a ticket into a task, and the task's result into a merge request. | Exists. |
| Wrapper | `task:investigate`, a skill of `task` | Turn a bug that has no ticket into a task, and the task's result into an issue. | Exists. |
| Launcher | `spawn` | Open a new agent session and give it a first message. | Planned. |

A wrapper is a skill of the `task` plugin: one install, and no dependency between plugins. The launcher depends on nothing. Names of planned plugins may change.

## Core: one task, one folder

```
.task/
  BRIEF.md    The contract: goal, done criteria, constraints, deliverable.
  STATE.md    Where the task stands: next step, plan, open hypotheses.
  NOTES.md    Append-only FINDING, DEADEND and DECISION entries.
  log/        Bulky output that notes point to.
  SUMMARY.md  The result. Its existence closes the task.
```

| Skill | What it does |
| - | - |
| `start` | Writes the brief and a plan, then begins the work. |
| `checkpoint` | Makes the folder sufficient for a fresh session to continue. |
| `close` | Verifies the done criteria, delivers once the user confirms, and writes the summary. |

A hook injects the rules, the brief, the state and the note headings at every session start. One checkout holds one task. Parallel tasks each take a worktree.

The three note kinds belong to the core and apply to every task. They hold what compaction loses: what was verified, what failed, what was chosen and what was rejected.

## Wrappers

```
source -> intake -> task -> close -> deliverable
```

A wrapper does not supervise the work. Its instructions live in the conversation and are lost at the first compaction. Only `.task/` is injected again. So a wrapper writes everything it needs into `.task/` at start:

- **Intake.** It turns a source (a ticket, a bug report) into a brief. Each done criterion names its check. Intake is also where the wrapper talks to the user: the questions the source leaves open, a plan to approve. Both end before the task starts, so their results are in `.task/` from the start: the brief, the plan, and the notes that hold each decision.
- **Plan.** The steps that lead to the done criteria become the plan in `STATE.md`. The last one runs `task:close`.
- **Delivery.** It states the deliverable in the brief: what it is, where it goes, how to find an existing one, how to create it, how to update it. Everything that leaves the checkout belongs there, a push included.

After that, the work is an ordinary task. A session that has only the files knows what is owed.

**Closed means delivered.** `close` delivers first, then writes `SUMMARY.md` with the link. If the session dies in between, the task is still active and `close` runs again. `close` looks for an existing deliverable before it creates one, and updates the one it finds.

**The user decides delivery.** It is the one thing a task sends out of the checkout. `close` shows what it is about to send, waits for a yes, and sends what it showed. A request made before the showing does not count as that yes, and a yes that carries a change is a change: the new version is shown and asked about again. The user can also ask for changes, leave the task open, or close without delivering: that is the one way a task with a deliverable closes without a link.

**One wrapper for every ticket.** `task:ticket` takes a Jira ticket, a GitHub issue or a GitLab issue, a bug or a feature, and finds its route from the ticket itself. A wrapper per tracker or per kind of ticket would make the user choose a command before the ticket has been read.

**A second wrapper for what has no ticket.** `task:investigate` takes a bug that nobody has filed and ends on the issue. The user does not choose between the two wrappers by the kind of work, which only reading would tell. They choose by whether a ticket exists, which they know before they type. The two chain: the issue that one files is a source for the other.

**An investigation's criteria are artifacts.** The brief is written before anything is known, so its criteria cannot name the cause. They name two scripts the task has to write: one shows the symptom, the other makes it go away by removing the cause. `close` runs both. A cause that only a reading of the code supports stays a hypothesis, and when no test can settle it the user decides how the task ends.

## Extending a task

1. **The brief, today.** The brief is free text and is injected in full. A wrapper writes the source and the deliverable there. This needs no new mechanism.
2. **`.task/RULES.md`, deferred.** A wrapper writes this file at start, and the hook prints it after the core rules. Skills follow what the hook prints, so these rules behave as if they were part of `task`. Build it when a brief fills with instructions that are not the user's contract.

The note vocabulary is not an extension point. A reproducer is a FINDING whose evidence is a command. A question for the ticket author is an open hypothesis. A question for the user is asked at intake, and its answer is a DECISION.

## Launcher

`spawn` knows nothing about tasks, and wrappers never call it. The user composes them: spawn a session whose first message is a wrapper command.

The new session is a cold reader. It sees its folder and its first message, and nothing of the conversation that spawned it. The first message must stand alone, or point to a brief written for that reader.

This rule is the same for every backend. Only the last step differs: a desktop app command, a terminal command, or a tool the agent calls.

## Not built, on purpose

- **A framework of sources and deliverables.** Two wrappers exist, and each writes its own intake. What they share is wording: the check of the checkout, the rule for text that other people wrote, the commands of the delivery. It is kept in step by hand until that is seen to fail.
- **A status board.** The files already give it: the list of worktrees, and the first line of each `STATE.md`.
- **A plugin registry.** Extensions are files in `.task/`.
- **Several tasks in one checkout.** A worktree per task does this.
- **Launcher backends that nobody uses.**
