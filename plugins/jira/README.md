# jira

Takes a Jira ticket to a merge request (a pull request, on GitHub).

You give it a ticket. It reads the ticket and the code, asks you what would
change the result and the ticket does not say, shows you a plan when the
change deserves one, implements it, and asks you before anything is pushed.
Once the plan is settled, the work runs as a [task](../task/README.md), so it
survives `/clear`, compaction and a new session.

## Install

```
/plugin install jira --marketplace mlv0/skills
```

This installs `task` too. `jira` needs `task` 0.2.0 or later: with an older
one installed, it fails to load and says so.

## Use

```
/jira:ticket PROJ-123
/jira:ticket https://example.atlassian.net/browse/PROJ-123
/jira:ticket PROJ-123 show me the plan first
/jira:ticket PROJ-123 ask me nothing, decide yourself
/jira:ticket PROJ-123 target the release/2.4 branch
```

The ticket goes through five phases. The skill decides which optional ones
run, from the ticket, the code and what you wrote after the key.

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
whether to deliver.

When the analysis shows that the repository needs no change, the skill shows
you the evidence and stops there.

At the delivery question, yes pushes and opens the merge request. You can
also ask for changes, close the task without delivering, or leave it for
later: nothing is pushed in those cases. The question comes even when you
have just written "push it": you confirm what you are shown.

## What it needs

- A git repository with a remote named `origin`, which is the repository the
  merge request goes to. A fork that sends merge requests to another
  repository is not handled: the skill stops and says so.
- A way to read the ticket: a Jira MCP server or a Jira CLI in the session.
  Without one, the agent asks you to paste the ticket.
- A way to open the merge request: `glab`, `gh`, or an MCP server for your
  forge. Without one, or when it cannot read this repository (not signed in,
  for example), the skill stops at its first step.

## Things to know

- **One ticket per checkout.** A checkout holds one task. For a second ticket
  in parallel, create a worktree first and run `/jira:ticket` inside it. After
  a ticket is delivered, move or delete `.task/` before the next one. Running
  the command again for a ticket whose task is active carries on with it.
- **Review comments.** A delivered ticket is a closed task. To work on it
  again, delete `.task/SUMMARY.md` and run `/jira:ticket PROJ-123` with the
  comments: the task carries on with its notes. The next `/task:close` asks
  you again, pushes the new commits and updates the merge request. If that
  merge request is already merged or closed, a new one is opened.
- **Until the task starts, the work is only in the conversation.** Reading,
  questions and plan validation come first. If the conversation is cleared
  before the task exists, run the command again.
- **The agent writes nothing to Jira.** No comment, no transition. If your
  forge is linked to Jira, that link may still react to the ticket's key in a
  branch name or a commit message.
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
- **The merge request is opened by `/task:close`**, from commands written in
  the brief when the task starts. A session that has only `.task/` can
  deliver. If a delivery is interrupted, run `/task:close` again: it asks you
  again, then updates the merge request if it was already opened, and opens
  it if not.
- **The description** is the task's summary under the ticket's link: the done
  criteria with their evidence, the commits, the decisions and what was
  rejected. It fills the repository's merge request template when there is
  one.
- **One permission rule stops a prompt.** The skill pre-approves its call to
  `task:start`, but Claude Code drops that approval as soon as you answer a
  question. To allow that call for good, add to `~/.claude/settings.json`:

  ```json
  { "permissions": { "allow": ["Skill(task:start)"] } }
  ```

  The task has prompts of its own in the default permission mode: see the
  [task README](../task/README.md).
