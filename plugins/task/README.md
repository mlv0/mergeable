# task

Task-scoped memory for long Claude Code tasks.

A long task (an investigation, a large feature, a ticket taken all the way to
a merge request) outlives one conversation. The context fills up, compaction
keeps what was done but loses why, and a new session starts from nothing.
Project-wide memory does not fix this: it goes stale as soon as the code
changes.

This plugin gives each long task its own memory: a `.task/` folder of plain
files in the checkout, written as the work happens and injected again at every
session start. You can `/clear` at any time and the next session picks up
where the last one stopped.

## Install

```
/plugin install task --marketplace mlv0/skills
```

On Windows the hook needs Git Bash.

## Use

| Command | Who runs it | What it does |
| - | - | - |
| `/task:start <what the task is>` | you, when a task is too big for one conversation, or a skill that builds on it | writes the brief and a plan, then starts the work |
| `/task:checkpoint` | the agent at milestones and before a handoff; you before `/clear` | catches up the notes, rewrites the state, checks a fresh session could continue |
| `/task:close` | the agent when the done criteria look met; you to wrap up | re-runs the done criteria, delivers once you confirm, then writes the summary |

`start` is the only command you have to remember. After it:

- the agent writes notes as things happen, and runs the other two itself;
- the session-start hook restores the memory after `/clear`, after compaction
  and in every new session;
- a second hook asks each compaction summary to carry whatever has not reached
  the notes yet.

A task is closed when `.task/SUMMARY.md` exists. The folder stays in place,
the memory is no longer injected, and deleting `SUMMARY.md` reopens the task.
To start another task in the same checkout, move or delete `.task/` first.

## The folder

```
.task/
  BRIEF.md    goal, done criteria, constraints, deliverable. Only you change it.
  STATE.md    next step, plan, open hypotheses. Rewritten as the task moves.
  NOTES.md    append-only FINDING / DEADEND / DECISION entries.
  log/        bulky output that notes point to. Created when needed.
              `close` drafts the deliverable's text in summary-draft.md.
  SUMMARY.md  written at close. Its presence marks the task as closed.
```

One task per checkout: `BRIEF.md` is what switches the memory on.

The hook injects the rules, the brief, the state and the headings of the notes.
The rules themselves live in one place, `hooks/task-inject.sh`.

Only the session working on the task writes the brief, the state and the
notes. Subagents are pointed at the files they need and report back; that
session records what they found.

## Things to know

- **`.task/` is never committed.** It holds a `.gitignore` that ignores the
  whole folder. Nothing in the repository changes.
- **With a worktree, create it first**, then run `/task:start` inside it. A
  session that moves into a worktree in the middle of a task can still read the
  memory, but Claude Code refuses its writes to the main checkout.
- **Removing a worktree deletes its `.task/`.** Git does not count ignored
  files as changes, so `git worktree remove` gives no warning, and
  `claude --worktree` removes a clean worktree on exit by itself. An
  investigation that changes no code is the case to watch: do not use a
  worktree for it. Closing a task does not move the folder, so copy
  `SUMMARY.md` out before you remove a worktree.
- **Closed means delivered.** A brief can name a deliverable: something the
  task sends out of the checkout, such as a merge request or an issue, with
  the commands that deliver it. It does when you ask for one in `/task:start`
  ("... then open a merge request"), or when the skill that starts the task
  does. `/task:close` then shows you what it is about
  to send and waits for your yes, even when you have just asked for the
  delivery. It delivers first and writes `SUMMARY.md` last, with the link. If
  the session dies in between, the task is still active: `close` runs again,
  asks you again, and updates the deliverable it finds instead of creating a
  second one. You can also close without delivering: the summary then says
  so. A task without a deliverable closes with its summary alone, which can
  serve as a merge request description.
- **The injection has a budget.** Claude Code caps hook output at 10,000
  characters. Keep `BRIEF.md` plus `STATE.md` under 5,000 together; past the
  cap the hook tells the session to read the files itself and to trim the
  state.
- **Two permission rules stop the prompts.** In the default permission mode,
  Claude Code asks before each note, and before the agent runs a checkpoint by
  itself. To allow both, add to `~/.claude/settings.json`:

  ```json
  { "permissions": { "allow": ["Edit(.task/**)", "Skill(task:checkpoint)"] } }
  ```

- **No git repository is needed.** Outside one, start the session in the
  folder that holds `.task/`.
