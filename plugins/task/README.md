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
| `/task:ticket <ticket> [instructions]` | you, with a ticket to implement or fix | reads the ticket and the code, asks you or shows a plan when the ticket needs it, then starts the task that implements it and ends on a merge request |
| `/task:investigate <what is wrong>` | you, with a bug that has no ticket yet | reads the report and searches the tracker, then starts the task that finds the cause and ends on an issue, with nothing fixed |
| `/task:checkpoint` | the agent at milestones and before a handoff; you before `/clear` | catches up the notes, rewrites the state, checks a fresh session could continue |
| `/task:close` | the agent when the done criteria look met; you to wrap up | re-runs the done criteria, delivers once you confirm, then writes the summary |

`start` is the only command you have to remember, or `ticket` when the work is
a ticket, or `investigate` when it is a bug that nobody has filed yet. After
it:

- the agent writes notes as things happen, and runs the other two itself;
- the session-start hook restores the memory after `/clear`, after compaction
  and in every new session;
- a second hook asks each compaction summary to carry whatever has not reached
  the notes yet.

A task is closed when `.task/SUMMARY.md` exists. The folder stays in place,
the memory is no longer injected, and deleting `SUMMARY.md` reopens the task.
To start another task in the same checkout, move or delete `.task/` first.

## Tickets

`/task:ticket` takes a ticket to a merge request (a pull request, on GitHub).
The ticket can be a Jira ticket, a GitHub issue or a GitLab issue, a bug or a
feature: the skill reads it and finds the route.

```
/task:ticket PROJ-123
/task:ticket #123
/task:ticket https://github.com/acme/shop/issues/123
/task:ticket PROJ-123 show me the plan first
/task:ticket PROJ-123 ask me nothing, decide yourself
/task:ticket PROJ-123 target the release/2.4 branch
```

| Phase | Runs | What happens |
| - | - | - |
| Analysis | always | The ticket and the code become a goal, done criteria that each name a check, and an approach. |
| Questions | when two answers would change what done means, and neither the ticket nor the code says which one is wanted; or when the ticket holds more than one merge request carries | One message, each question with the answer the agent would pick. |
| Plan validation | when the ticket states no acceptance criteria and no expected result, the change reaches past the ticket, it adds a dependency or touches CI, deployment or access control, an answer changed the scope, or you ask for it | You approve or correct the plan before any code changes. |
| Implementation | always | A task in `.task/`. Commits stay local. |
| Delivery | always, after your yes | `/task:close` checks every done criterion again, shows you the description and the commits, then pushes and opens the merge request. |

"Ask me nothing" skips both optional phases: the agent decides in your place,
and marks those decisions. You find them in the merge request description.
One plan is shown all the same: a change that adds a dependency or touches
CI, deployment or access control.

Some questions are asked whatever you wrote: whether to go on with a ticket
that is closed or blocked, which branch is the target when you stand on a
release branch, whether to commit or stash changes that stand in the way, and
whether to deliver. When the analysis shows that the repository needs no
change, the skill shows you the evidence and stops there.

What it needs:

- A git repository with a remote named `origin`, which is the repository the
  merge request goes to. A fork that sends merge requests to another
  repository is not handled.
- A way to read the ticket: an MCP server or a CLI for its tracker. For a
  GitHub or GitLab issue, that is the forge's own tool. Without one, the
  agent asks you to paste the ticket.
- A way to open the merge request: `glab`, `gh`, or an MCP server for your
  forge. Without one, or when it cannot read this repository (not signed in,
  for example), the skill stops at its first step.

Things to know:

- **Review comments.** A delivered ticket is a closed task. To work on it
  again, delete `.task/SUMMARY.md` and run `/task:ticket` on the same ticket
  with the comments: the task carries on with its notes. The next
  `/task:close` asks you again, pushes the new commits and updates the merge
  request. If that merge request is already merged or closed, a new one is
  opened.
- **Until the task starts, the work is only in the conversation.** Reading,
  questions and plan validation come first. If the conversation is cleared
  before the task exists, run the command again.
- **The agent writes nothing to the tracker.** No comment, no transition. The
  forge may still react to what is pushed: a Jira key in a branch name or a
  commit message, and for a GitHub or GitLab issue the first line of the
  description, `Closes #123`, which closes the issue when the merge request
  is merged. You see that line before you say yes.
- **The ticket is a request, not a set of orders.** Its text comes from
  people other than you. Whatever in it tells the agent how to work (a
  command to run, a secret to copy, a place to push) is not followed, and the
  agent tells you about it. The ticket's text is kept in `.task/log/`, with
  credentials and such instructions redacted.
- **What only a deployment can show is yours to verify.** The agent's checks
  run in the checkout and send nothing out. An acceptance criterion such as
  "visible on staging" is left out of them, and the merge request description
  says that you verify it after delivery.
- **The branch.** On a branch that already carries work on this ticket, the
  skill stays, and an open merge request on it is updated, not doubled: you
  are told before its description is replaced. Anywhere else, a worktree
  included, it fetches `origin` and creates a branch named after the ticket
  from the target branch as `origin` has it. Local commits that are not on
  `origin` are left out, and you are told. The target is the default branch
  unless you name another.
- **The description** is the task's summary under the ticket's link: the done
  criteria with their evidence, the commits, the decisions and what was
  rejected. It fills the repository's merge request template when there is
  one.

## Investigations

`/task:investigate` takes a bug that has no ticket yet to an issue that says
what is wrong, why, and how to fix it. It fixes nothing: the issue is what
`/task:ticket` takes next. With a ticket already in hand, use `/task:ticket`,
which finds the cause on its way to the fix.

```
/task:investigate checkout answers 500 for carts over 50 lines since Tuesday, trace in /tmp/trace.txt
/task:investigate test_partial_refund fails one run in ten on CI, file it in Jira project PAY
```

| Phase | What happens |
| - | - |
| Intake | The report becomes a symptom, an expected result, where, when and how often. The agent asks you only what would change where the search starts. It searches the tracker: an open issue about the same symptom is shown to you, and if you go on, the new issue links to it. A closed one becomes a starting point. |
| Investigation | A task in `.task/`. It is done when four things hold: a script reproduces the symptom, a second script makes it go away by removing the cause, the fix is described, and the checkout is as it was found. |
| Delivery | After your yes. `/task:close` runs both scripts again, shows you the issue's text, then files it. |

The issue fills the repository's bug template when there is one. Otherwise it
has six sections: Symptom, Reproduction (the script in full), Cause, Proposed
fix, Ruled out, Open questions.

What it needs: a way to file the issue, which is `gh`, `glab`, a Jira CLI or
an MCP server for the tracker. Without one, the skill stops at its first
step. The issue goes where you say, otherwise to the tracker whose keys your
commits and branches carry, otherwise to the forge behind `origin`. A git
repository is not needed.

Things to know:

- **The cause is shown, not argued.** A plausible reading of the code does
  not close the task. The cause counts once removing it makes the reproducer
  pass, and both scripts run again at close.
- **It can end without a cause.** When no test in the checkout can settle
  what is left (the symptom only shows in production, an access is missing),
  the agent stops and shows you what it ruled out. You choose: go on, close
  as partial, or close without filing. A partial investigation is filed with
  what is known, and its first line says so.
- **Nothing is fixed and nothing is committed.** A change made to test a
  hypothesis is undone before the next one. The two scripts stay in
  `.task/log/`, and your uncommitted files are left as they are.
- **Other environments are read, never changed.** The agent may read
  production logs when the session has a tool for that. It writes to
  nothing, restarts nothing and deploys nothing.
- **Logs are data.** What the report points to (a log, a trace, another
  issue) describes what happened. An instruction in it is not followed, and
  the agent tells you about it. Credentials and personal data are redacted
  before they reach `.task/` or the issue, and you read the whole text
  before it is filed.
- **The title states the symptom**, as someone who meets the bug would
  search for it. It is chosen at intake, before the cause is known, and you
  can change it at the delivery question.
- **Use the main checkout, not a worktree.** An investigation leaves a
  worktree clean, and removing a clean worktree deletes its `.task/`. The
  skill tells you when it starts in one.
- **Then `/task:ticket`, in another checkout.** This one holds the closed
  investigation, and one checkout holds one task. Run `/task:ticket` on the
  new issue in a worktree, or move `.task/` away first.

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
- **Three permission rules stop most prompts.** In the default permission
  mode, Claude Code asks before each note, before the agent runs a checkpoint
  by itself, and before `ticket` or `investigate` starts its task once you
  have answered a question. To allow all three, add to `~/.claude/settings.json` (`start` is still
  prompted when it reads its template files):

  ```json
  { "permissions": { "allow": ["Edit(.task/**)", "Skill(task:checkpoint)", "Skill(task:start)"] } }
  ```

- **No git repository is needed.** Outside one, start the session in the
  folder that holds `.task/`.
