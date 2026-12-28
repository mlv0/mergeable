# Implementation plan

This file says how to build what [DESIGN.md](DESIGN.md) describes. Read DESIGN.md first: it holds the reasons. This file holds the steps, the exact edits, the drafts and the checks.

It is written for an engineer or an agent who has this repository and nothing else. Nothing here depends on a past conversation.

## How to read this file

Each item carries one label:

- **Decided.** Build it as written.
- **Verify first.** The design depends on a fact that nobody has checked. Run the given check before building on it.
- **Open.** The choice belongs to the maintainer. A recommendation is given. Use it unless told otherwise.

Paths are relative to the repository root.

## Ground rules

These come from `CLAUDE.md` and apply to every step.

- A new hook, skill, file or field needs an observed failure. This plan adds one brief section, one step in `close`, three plugins and one test script. Add nothing else without a failure to point at.
- Plugins write inside `.task/` only. Nothing in a plugin moves or deletes `.task/`.
- Hook scripts use bash and git only, and run under Git Bash on Windows.
- Injected hook output is capped at 10,000 characters. `task-inject.sh` stops at 9,500. The rules take 2,241 characters. `BRIEF.md` plus `STATE.md` are budgeted 5,000. A change to the rules means measuring again and updating the budget in `CLAUDE.md` and `plugins/task/README.md`.
- Skill text follows `/mattpocock-skills:writing-for-agents`: each step states the target behaviour and ends on a checkable completion criterion.
- A skill description says what the skill is. It says when to use it only for skills that run before the task rules are injected: `start` and the wrappers.
- Skill files in this repository are hard-wrapped at about 78 columns. The drafts below are wrapped the same way. `DESIGN.md` and this file are not wrapped.
- Commit messages are one imperative sentence, as in `git log`.
- One branch and one merge request per step.

## Current state

Only `plugins/task` exists.

| File | What it holds |
| - | - |
| `plugins/task/hooks/task-inject.sh` | SessionStart hook. Prints the rules, the brief, the state and the note index. The rules live in its heredoc. |
| `plugins/task/hooks/task-precompact.sh` | PreCompact hook. Asks the compaction summary to carry what has not reached the notes. |
| `plugins/task/hooks/hooks.json` | Registers both hooks. |
| `plugins/task/skills/start/SKILL.md` | Creates `.task/` from the templates, then begins the work. |
| `plugins/task/skills/start/templates/` | `BRIEF.md`, `STATE.md`, `NOTES.md`. |
| `plugins/task/skills/checkpoint/SKILL.md` | Catches up the notes, rewrites the state, runs the fresh-session test. |
| `plugins/task/skills/close/SKILL.md` | Verifies the done criteria, writes `SUMMARY.md`. |

Three things in the current code matter for this plan:

- The first line of `task-inject.sh`'s output is the state: `# Active task memory: <folder>`, `# Closed task in this checkout: <folder>`, or nothing. `checkpoint` and `task-precompact.sh` parse it.
- `task-inject.sh` finds the task at the git toplevel of the current directory. When there is none there, it looks at `$1`, then at `CLAUDE_PROJECT_DIR`.
- `close` writes `SUMMARY.md` as soon as the criteria are met. It knows nothing about a deliverable.

## Target layout

```
.claude-plugin/marketplace.json     one entry per plugin
plugins/
  task/                             exists
  jira/
    .claude-plugin/plugin.json
    skills/ticket/SKILL.md
    README.md
  bug/
    .claude-plugin/plugin.json
    skills/investigate/SKILL.md
    README.md
  spawn/
    .claude-plugin/plugin.json
    skills/new/SKILL.md
    skills/new/open.py
    README.md
tests/
  task-hooks.sh
```

Plugin and skill names are provisional (decision D1).

A wrapper's `plugin.json`:

```json
{
  "name": "jira",
  "description": "Take a Jira ticket to a merge request, as a task with its own memory.",
  "version": "0.1.0",
  "author": { "name": "mlv0" },
  "dependencies": ["task"]
}
```

`spawn` has the same shape without `dependencies`. Each new plugin also gets an entry in `.claude-plugin/marketplace.json` (`name`, `source: "./plugins/<name>"`, `description`) and a row in the root `README.md`.

## Facts

Checked on 2026-12-29 against Claude Code 2.1.358, its documentation, and the tools on the maintainer's Windows machine.

| Fact | Source |
| - | - |
| `dependencies` in `plugin.json` is an array of `"name"`, `"name@marketplace"` or `{name, marketplace, version}`. `claude plugin install` installs missing dependencies. A dependency in the same marketplace needs nothing else. | plugins-reference, plugins/dependencies |
| `claude --plugin-dir <path>` loads a plugin for one session. The flag is repeatable. A folder of plugins loads each child. | `claude --help` |
| In `-p` mode, a prompt that starts with `/skill-name` runs the skill. | headless docs |
| `disable-model-invocation: true` stops the model from calling a skill. `user-invocable: false` hides a skill from the `/` menu. | skills docs |
| `${CLAUDE_SKILL_DIR}`, `${CLAUDE_PROJECT_DIR}`, `${CLAUDE_PLUGIN_ROOT}` and `${CLAUDE_PLUGIN_DATA}` are substituted in the text of plugin skills and in `allowed-tools`. They are not in the environment of Bash calls, so they are written inline in the skill. | skills docs, plugins-reference |
| `${CLAUDE_PLUGIN_DATA}` is `~/.claude/plugins/data/<id>/` and survives updates. No per-session scratch directory is documented. | plugins-reference |
| `claude --worktree <name>` creates `.claude/worktrees/<name>/` inside the main checkout, on branch `worktree-<name>`. An interactive session removes a clean worktree on exit. A `-p` run does not. | worktrees docs |
| `claude --bg` starts a session in the background and prints its id. | `claude --help` |
| `herdr-app do tab.new` takes `name`, `space`, `folder`, `argv`, `task`, `focus`. `space` defaults to the selected space, not the caller's. | `herdr-app commands` |
| `herdr-app ls` prints JSON: `spaces[].id` and `spaces[].tabs[].terminals[].terminal`. It fails with a non-zero exit code when no Herdr window is open. | the local `tab` skill, a run without a window |
| `hc run` takes `--name` (1 to 32 of `a-z 0-9 - _`), `--cwd`, `--bg`, then the program and its arguments. | `hc run --help` |
| A terminal started by herdr has `HC_TERMINAL_ID` set. A T3 Code session has `T3CODE_THREAD_ID` set. | the local `tab` skill, session environment |
| T3 Code opens a thread through the MCP tool `t3_thread_launch`: `title` (required), `message`, `modelSelection {instanceId, model}`, `workspaceStrategy {type, baseRef, branch, startFromOrigin}` with `type` one of `root`, `worktree`, `existing_worktree`. Project and model are inherited when left out. | tool schema |
| `glab`, `gh` and Python 3.13 are installed. `jq` is not. No Jira CLI is installed. A GitLab MCP server is configured, with tools to list and save merge requests and work items. | `command -v`, session tools |

## Verify first

These are not documented. Run each check in a scratch repository, with the plugins loaded through `claude --plugin-dir <repository>/plugins`.

| ID | Question | Check | If it fails |
| - | - | - | - |
| V1 | Can the model, while following one plugin's skill, call another plugin's skill through the Skill tool? `CLAUDE.md` already assumes it can. | Write a throwaway plugin with one skill whose body is "Run the `task:start` skill with: write hello.txt." Invoke it. Pass: `.task/BRIEF.md` exists. | Every wrapper is blocked. Stop and redesign the handover before writing one. |
| V2 | Is a slash command, given as the first message of an interactive session, run as a skill? | Once per backend: `claude "/task:start x"`, the `task` of `herdr-app do tab.new`, the arguments of `hc run`, the `message` of `t3_thread_launch`. Pass: `.task/BRIEF.md` exists. | For that backend, `spawn` rewrites a leading `/plugin:skill args` into "Run the skill plugin:skill with the arguments: args." |
| V3 | Does `claude --name <n> --worktree <n>` keep a clean worktree on exit? The docs say only that an unnamed session removes it. | Start one, exit without changes, run `git worktree list`. | Write the answer in `plugins/spawn/README.md` either way. |
| V4 | Does `allowed-tools: Skill(task:start)` in a wrapper's frontmatter remove the permission prompt for that call? | Run a wrapper in the default permission mode with and without the line. | Leave the line out and document the permission rule in the wrapper's README, as `plugins/task/README.md` does for `checkpoint`. |
| V5 | Do `hc run --bg ... -- claude ... "<task>"` and `claude --bg ... "<task>"` start a session that receives the task? | Run each with a task that writes a marker file. | Adjust the argument order in `open.py`. |

## Order of work

1. **Hook tests.** The core must be testable before anything is built on it.
2. **Deliverable in the core**, then **`jira:ticket`**, built and tried in one session without a launcher. It is the wrapper that stresses the core most. Run V1 before this step.
3. **`spawn:new`.** Run V2, V3 and V5 before this step.
4. **`bug:investigate`.**
5. **Extraction.** Move what the two wrappers share into one place, if they share anything. Not before both exist.

Every step ends with these commands passing:

```sh
claude plugin validate .
claude plugin validate plugins/<each plugin touched>
bash tests/task-hooks.sh
```

## Step 1. Hook tests

**Decided.** Create `tests/task-hooks.sh`. It uses bash and git only. It prints one `ok` or `FAIL` line per case and exits non-zero when any case fails.

### Traps

- **`CLAUDE_PROJECT_DIR` leaks in.** The script may run inside a Claude session, where the variable points at this repository. Run every case with `env -u CLAUDE_PROJECT_DIR`, or set it on purpose.
- **Paths differ under Git Bash.** `mktemp -d` returns `/tmp/...`. The hook prints a Windows path (`C:/...`), from `git rev-parse --show-toplevel` or `pwd -W`. Compute the expected folder the same way the hook does. Never compare against `$PWD`.
- **The scratch folders must be outside any repository.** Otherwise the "outside git" case finds a parent toplevel. `mktemp -d` under `/tmp` is fine.
- **`git init -q` is enough.** `--show-toplevel` needs no commit.
- **The rules quote the note headings.** The text `### FINDING:` is always in the output, inside the rules. To test the index, match a whole entry title or a line that starts with `### FINDING:`, never the bare kind.

### Skeleton

```sh
#!/usr/bin/env bash
# Runs both hooks of the task plugin in every state. bash tests/task-hooks.sh
here=$(cd "$(dirname "$0")/.." && pwd)
inject="$here/plugins/task/hooks/task-inject.sh"
precompact="$here/plugins/task/hooks/task-precompact.sh"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
fails=0

check() {  # check <name> <condition...>
  if "${@:2}"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi
}
has() { printf '%s' "$out" | grep -qF -- "$1"; }
hasnt() { ! has "$1"; }
first_is() { [ "$(printf '%s\n' "$out" | head -n 1)" = "$1" ]; }
small() { [ "${#out}" -lt 10000 ]; }
run() {  # run <dir> [args...]: output of the inject hook, run from <dir>
  out=$(cd "$1" && shift && env -u CLAUDE_PROJECT_DIR bash "$inject" "$@")
}
repo() { mkdir -p "$1" && git -C "$1" init -q && git -C "$1" rev-parse --show-toplevel; }
lines() {  # lines <kind> <count>: note headings of 60 characters
  for i in $(seq "$2"); do printf '### %s: %040d (2026-01-01)\n\ntext\n\n' "$1" "$i"; done
}
```

### Cases for `task-inject.sh`

`BRIEF.md` and `STATE.md` are a few lines each unless a case says otherwise. The helpers were tried against the current hooks on 2026-12-29, and the expectations hold for these cases: No task, Active (first line only), Active no notes, Closed, both index cases, Over budget, both Moved cases, Outside git, and the precompact Active case. The other cases are untried.

| Case | Setup | Expect |
| - | - | - |
| No task | empty repository | no output, exit code 0 |
| Active | `BRIEF.md`, `STATE.md`, `NOTES.md` with one entry of each kind | first line is `# Active task memory: <root>/.task`. Output has `---- BRIEF.md ----`, `---- STATE.md ----`, the brief's text, and the three entry titles |
| Active, no notes | `BRIEF.md` and `STATE.md` only | output has `(no notes yet)` |
| Closed | active, plus `SUMMARY.md` | first line is `# Closed task in this checkout: <root>/.task`. The brief's text is absent |
| Index over budget | active, `NOTES.md` with 150 FINDING, 2 DEADEND and 2 DECISION entries | no line starts with `### FINDING:`. The DEADEND and DECISION entry titles are present. Output has `150 findings not listed` |
| Index far over budget | active, `NOTES.md` with 150 DEADEND entries | output has `Too many entries to list here` |
| Over budget | `BRIEF.md` of 8,000 characters | output has `## OVER BUDGET` and no `---- BRIEF.md ----` |
| Moved, by hook | active task in repository A, current directory in repository B, `CLAUDE_PROJECT_DIR` set to A | first line names A's `.task` |
| Moved, by skill | same, `CLAUDE_PROJECT_DIR` unset, A passed as `$1` | first line names A's `.task` |
| Moved, own task wins | active tasks in A and in B, current directory in B, A passed as `$1` | first line names B's `.task` |
| Outside git | `.task/` in a plain folder, current directory there | first line names that folder's `.task` |
| All of the above | | output is under 10,000 characters |

### Cases for `task-precompact.sh`

| Case | Expect |
| - | - |
| No task | no output |
| Closed | no output |
| Active | output has the task folder and `Not yet recorded in .task/NOTES.md` |

This script reads `CLAUDE_PROJECT_DIR` only, so run it from the task's repository.

### Done when

- `bash tests/task-hooks.sh` prints only `ok` lines on the current `main`, under Git Bash on Windows.
- The Verify section of `CLAUDE.md` names the script in place of the manual list of states.

## Step 2. Deliverable in the core

**Decided.** This is the only change the wrappers need in `task`. It adds one optional section to the brief and delivery to `close`. The injected rules do not change, so the budget does not change.

Two rules hold everywhere:

- **Closed means delivered.** `close` delivers first, then writes `SUMMARY.md` with the link.
- **The deliverable is never a done criterion.** `close` verifies the criteria before it delivers. A criterion such as "the merge request is open" could never be met at that point.

### 2a. Brief template

In `plugins/task/skills/start/templates/BRIEF.md`, add this section between "Constraints and non-goals" and "Starting points":

```markdown
## Deliverable

<What the task delivers outside this checkout, and where: a merge request, an
issue. Its title, the shape of its body, the command that finds an existing
one, the command that creates it.>
```

The source of a task needs no new section. "Starting points" already lists tickets and documents.

A Deliverable section should stay under 600 characters. It counts against the 5,000 that `BRIEF.md` and `STATE.md` share.

### 2b. `start`

In `plugins/task/skills/start/SKILL.md`:

- At the end of step 2 ("Brief"), add:

  ```markdown
  Keep the `## Deliverable` section only when the task delivers something
  outside this checkout: a merge request, an issue. Its commands are written
  out in full, with nothing left to fill in. A deliverable is not a done
  criterion: `task:close` delivers once the criteria are met.
  ```

- In step 3 ("Files"), after the sentence about the plan of 3 to 7 steps, add:

  ```markdown
  When the skill that started this one gives a plan, use its steps.
  ```

Nothing else changes. `start` still asks the user only what it cannot infer. A wrapper has asked during its own intake, so `start` should have nothing left to ask.

### 2c. `close`

Replace `plugins/task/skills/close/SKILL.md` with this text. Steps 1 and 2 are unchanged except for the last paragraph of step 2.

```markdown
---
name: close
description: Close the task in .task/ - verify the done criteria, deliver, write the summary.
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

Go on once every criterion is met. With any other result the task stays open,
unless the user says to close it as partial. In that case, when `BRIEF.md` has
a `## Deliverable` section, ask the user whether to deliver.

## 3. Write the summary text

Read `NOTES.md` in full. Write for a reader who has not followed the task.
When the `## Deliverable` section of `BRIEF.md` gives the body a shape, use
that shape. Otherwise use:

- **Outcome**: done or partial, in two sentences.
- **Criteria**: a table of criterion, result, evidence.
- **What changed**: the branch and its commits.
- **Decisions**: each choice with its reason and what was rejected.
- **Dead ends worth knowing**: what was tried and why it failed.
- **Open items**: follow-ups and hypotheses never verified.

Where the text goes:

- `BRIEF.md` has no `## Deliverable` section, or the user said not to
  deliver: create `SUMMARY.md` next to `NOTES.md`, show it, and stop here.
- Otherwise: write `.task/log/summary-draft.md`. `SUMMARY.md` comes last,
  because its existence closes the task.

## 4. Deliver

Run the command of the `## Deliverable` section that finds an existing
deliverable. Update the one it finds with the draft. Create the deliverable,
as the section says, when it finds none.

Done when you hold a link or a path that opens the deliverable. When delivery
fails, tell the user and stop: the task stays open.

## 5. Close

Create `SUMMARY.md` next to `NOTES.md`: the draft, then the deliverable's
link. Then show the summary.
```

Every interruption is then safe:

| Interrupted | On disk | Next session |
| - | - | - |
| Before delivery | active | The rules are injected. `close` runs again. |
| After delivery, before `SUMMARY.md` | active | `close` runs again, finds the deliverable, updates it, writes the summary. |
| After `SUMMARY.md` | closed | The closed-task pointer is injected. |

### 2d. Checks

- `tests/task-hooks.sh` needs no new case: the hooks do not read the section.
- By hand, in a scratch repository: start a task whose Deliverable is "the file `out/RESULT.md`, found with `test -f out/RESULT.md`, created by copying the draft". Run `close`. Pass: `out/RESULT.md` exists, and `SUMMARY.md` exists and names it.
- Delete `SUMMARY.md` and run `close` again. Pass: `out/RESULT.md` is updated, not duplicated.
- Start a task with no Deliverable and close it. Pass: `SUMMARY.md` is written, and `.task/log/summary-draft.md` is not.

### 2e. Documents

- `plugins/task/README.md`: the `close` row of the table ("re-runs the done criteria, delivers, then writes the summary"), the `BRIEF.md` line of the folder listing (add "deliverable"), and one bullet under "Things to know": closed means delivered.
- `CLAUDE.md`, Doctrine: add **Closed means delivered.** `close` delivers what the brief's Deliverable section names, then writes `SUMMARY.md`. The deliverable is never a done criterion.
- `DESIGN.md`, layers table: remove "without the deliverable described below".

## Step 3. `jira:ticket`

**Decided**, apart from D3 and D4. Run V1 and V4 first.

`/jira:ticket <KEY>` does the intake and starts a task. After that the task rules carry the work, and `close` opens the merge request.

### Draft of `plugins/jira/skills/ticket/SKILL.md`

```markdown
---
name: ticket
description: Take a Jira ticket to a merge request - read the ticket, then start a task (.task/) that ends with the merge request. Use only when the user asks.
argument-hint: <ticket key>
---

# Take a ticket to a merge request

Ticket: $ARGUMENTS

## 1. Check the checkout

ROOT is the output of `git rev-parse --show-toplevel`. Without a git
repository, stop and say that this skill needs one.

If `ROOT/.task/BRIEF.md` exists, a task already lives here. Show its goal and
stop: one checkout holds one task, so this ticket needs its own worktree.

## 2. Read the ticket

Read it with the Jira tools this session has: summary, description,
acceptance criteria, comments, linked issues, names of attachments. With no
such tool, ask the user to paste the ticket.

Done when the ticket's text is in this conversation.

## 3. Analyse

Read the code the ticket touches, far enough to turn each acceptance
criterion into a done criterion that names its check: a command, a test or an
artifact.

List what the ticket leaves open. Ask the user, in one batch, only what would
change the work. What stays uncertain without blocking becomes an open
hypothesis of the task.

Done when every criterion has a check and the user has answered.

## 4. Branch

DEFAULT is the output of `git symbolic-ref --short refs/remotes/origin/HEAD`
without its `origin/` prefix. If `git branch --show-current` prints DEFAULT,
create and switch to `<key>-<slug>`, in lower case. On any other branch, stay
on it.

Done when the current branch is not DEFAULT.

## 5. Find the merge request commands

With the tool this session has for the repository's forge (a CLI such as
`glab` or `gh`, or an MCP server), write two commands in full, branch names
filled in:

- FIND: lists an open merge request from the current branch.
- CREATE: opens one from the current branch to DEFAULT, titled
  `<KEY>: <ticket summary>`, with a file as its description.

With no such tool, stop and tell the user.

Done when both commands have nothing left to fill in.

## 6. Start the task

Run the `task:start` skill with:

- **Goal**: what the ticket asks for, in one to three sentences.
- **Done criteria**: those of step 3.
- **Constraints**: commit messages carry the ticket key. Nothing is written
  to Jira.
- **Starting points**: the ticket's link, and `.task/log/ticket-<KEY>.md`.
- **Deliverable**: a merge request from the current branch to DEFAULT, titled
  `<KEY>: <ticket summary>`. Its description is the summary. FIND and CREATE
  as written in step 5.
- **Plan**:
  1. Save the ticket's text to `.task/log/ticket-<KEY>.md`.
  2. Locate the code to change.
  3. Implement.
  4. Run the checks of the done criteria.
  5. Push the branch.

Done when `ROOT/.task/BRIEF.md` exists and has a `## Deliverable` section.
```

### Notes on the draft

- **The ticket snapshot is plan step 1.** `.task/` does not exist until `start` has run, so the wrapper cannot write the file itself. A fresh session can execute the step by reading the ticket again.
- **The forge commands are fixed at intake.** `close` runs them as written, in a session that may have none of this conversation.
- **Nothing is written to Jira** in the first version: no comment, no transition.
- **Default branch.** `git symbolic-ref --short refs/remotes/origin/HEAD` fails when the remote HEAD was never fetched. The skill then asks the user for the branch.
- Examples of the two commands with `glab`: `glab mr list --source-branch <branch>` and `glab mr create --source-branch <branch> --target-branch <default> --title "<KEY>: <summary>" --description "$(cat .task/log/summary-draft.md)"`. With an existing merge request: `glab mr update <id> --description "$(cat .task/log/summary-draft.md)"`.

### `plugins/jira/README.md`

Sections: what it does (one paragraph), install, use (`/jira:ticket PROJ-123`), what it needs (a Jira tool or a pasted ticket; a forge tool), things to know (one task per checkout, so one worktree per ticket; nothing is written to Jira; the merge request is opened by `/task:close`).

### Checks

- V1 passes.
- With a real ticket, in a scratch clone that has a remote: the skill ends with `.task/BRIEF.md` holding a Deliverable section, and `STATE.md` holding the five plan steps.
- `/clear` in the middle of the work. Pass: the new session states the ticket key, the branch and the merge request it owes, from the injection alone.
- `/task:close` at the end. Pass: one merge request exists, its description is the summary, and `SUMMARY.md` holds its link.
- `/jira:ticket OTHER-1` in the same checkout. Pass: it stops at step 1.

## Step 4. `spawn:new`

**Decided** in shape, with D2 and D5 open. Run V2, V3 and V5 first.

`spawn:new` is a port of the maintainer's local `tab` skill, which opens a herdr tab. The port keeps its behaviour and adds the choice of backend. The draft below contains everything the local skill does, so the local files are not needed.

### Backends

The skill uses the first one that applies.

| Order | Backend | Applies when | Opened by |
| - | - | - | - |
| 1 | T3 Code | the tool `t3_thread_launch` is available | the agent, which calls the tool |
| 2 | herdr app | `HC_TERMINAL_ID` is set and `herdr-app ls` lists that terminal | `open.py`, with `herdr-app do tab.new` |
| 3 | herdr core | `HC_TERMINAL_ID` is set and the app does not list it | `open.py`, with `hc run --bg` |
| 4 | none | otherwise | `open.py`, with `claude --bg` |

Worktrees belong to the backend: T3 Code's own strategy for 1, `claude --worktree` for 2 to 4. `spawn` creates no worktree itself and removes none.

### Draft of `plugins/spawn/skills/new/SKILL.md`

```markdown
---
name: new
description: Open a new agent session that does the given work, fire and forget - a T3 Code thread, a herdr tab, or a background session.
argument-hint: <model> [--worktree] <work>
disable-model-invocation: true
---

Request: `$ARGUMENTS`

1. **Model.** The first word is the model: an alias (`fable`, `opus`,
   `sonnet`, `haiku`) or a full name (`claude-…`). When it is anything else,
   or missing, open nothing: ask which model, and continue once it is given.
   Done when a model is known.

2. **Worktree.** When the request carries `--worktree`, remove it from the
   work and open in a new worktree; this needs the folder to be a git
   repository, so stop and say so when it is not. Without the flag, the new
   session works in this session's folder.

3. **Task.** The new session is a **cold reader**: it sees the folder and its
   first message, nothing of this conversation.
   - When the work stands on its own words, the task is the work as typed, on
     one line. A slash command is such a task.
   - When it leans on this conversation ("the bug above", "as we decided", a
     file or finding named only here), write a brief to
     `${CLAUDE_PLUGIN_DATA}/briefs/<name>.md`: the work, then every fact,
     decision, file path and constraint from here that a cold reader needs to
     do it. The task is one line:
     `Read <absolute brief path> and do the work it describes.`

   When the work spans several tasks (a list, a file of tasks, "for each …"),
   each task gets its own session: write one task per item, and one brief per
   item when it needs one.

   Done when a cold reader could start each session from its task alone.

4. **Open.** For each task, pick a short name that differs from the others:
   lower case letters, digits and hyphens, 32 characters at most.

   - When the tool `t3_thread_launch` is available, call it: `title` is the
     name, `message` is the task, and with a worktree `workspaceStrategy` is
     `{"type": "worktree"}` plus the base the tool's description asks for.
   - Otherwise run this skill's script:

     ```sh
     python "${CLAUDE_SKILL_DIR}/open.py" --model <model> --name <name> --folder <this session's folder> --task "<task>" [--worktree]
     ```

   Neither moves the user to the new session. Done when every task has a
   handle: a thread link, or the script's line `<backend> <handle>`. On an
   error, report it as printed.

5. Reply with one line per session: its name, where it was opened, and its
   brief's path when there is one. With several sessions and no `--worktree`,
   add one line saying they all edit the same folder.
```

### Draft of `plugins/spawn/skills/new/open.py`

```python
"""Open an agent session running claude, in the first backend that applies.

python open.py --model M --name N --folder F --task T [--worktree]

Prints one line, "<backend> <handle>", or the backend's error.
"""
import argparse
import json
import os
import subprocess

p = argparse.ArgumentParser()
p.add_argument("--model", required=True)
p.add_argument("--name", required=True)
p.add_argument("--folder", required=True)
p.add_argument("--task", required=True)
p.add_argument("--worktree", action="store_true")
a = p.parse_args()

task = " ".join(a.task.split())
claude = ["claude", "--model", a.model, "--name", a.name]
if a.worktree:
    claude += ["--worktree", a.name]


def space_of(terminal):
    """The herdr-app space that holds this terminal, or None: no window, or not in it."""
    r = subprocess.run(["herdr-app", "ls"], capture_output=True, text=True)
    if r.returncode != 0:
        return None
    for space in json.loads(r.stdout)["spaces"]:
        if any(t["terminal"] == terminal for tab in space["tabs"] for t in tab["terminals"]):
            return space["id"]
    return None


me = os.environ.get("HC_TERMINAL_ID")
space = space_of(me) if me else None

if space:
    # The tab goes in the space holding this terminal, not the one the user looks at.
    backend = "herdr-app"
    cmd = {"name": a.name, "folder": a.folder, "argv": claude, "task": task,
           "focus": False, "space": space}
    r = subprocess.run(["herdr-app", "do", "tab.new", json.dumps(cmd)],
                       capture_output=True, text=True)
elif me:
    backend = "hc"
    r = subprocess.run(["hc", "run", "--bg", "--name", a.name, "--cwd", a.folder,
                        "--", *claude, task], capture_output=True, text=True)
else:
    backend = "claude"
    r = subprocess.run([*claude, "--bg", task], cwd=a.folder,
                       capture_output=True, text=True)

out = (r.stdout or r.stderr).strip()
print(f"{backend} {out}" if r.returncode == 0 else out)
raise SystemExit(r.returncode)
```

### Notes on the drafts

- **Collapsing the task to one line** (`" ".join(a.task.split())`) comes from the local skill: herdr types the task into the terminal, and a newline would submit it early.
- **`focus: False`** adds the tab last in its space and keeps what the user is looking at.
- **`--` before `claude`** in the `hc run` call stops `hc` from reading claude's options as its own. V5 confirms it.
- **The brief's folder** replaces the session scratchpad of the local skill, which is not a documented path. A session reading a file outside its folder may be asked for permission. If that proves annoying, it is an observed failure: then decide where briefs go.
- **`disable-model-invocation: true`** stays. Opening sessions is the user's call, and no skill builds on `spawn`.
- **T3 Code and the model.** `t3_thread_launch` inherits the caller's model. See D5.

### `plugins/spawn/README.md`

Sections: what it does, install, use (three examples: a plain task, a task with `--worktree`, a wrapper command as the task), backends (the table above), things to know. The last section states:

- The new session sees nothing of the conversation that spawned it.
- Sessions opened without `--worktree` all edit the same folder.
- With a task plugin: start the task inside the worktree, which is what spawning a wrapper command with `--worktree` does.
- Removing a worktree deletes its `.task/`. State the result of V3 here.
- The herdr backends need Python 3 (see D2).

### Checks

- One run per backend, with a task that writes a marker file. Pass: the file appears, and the calling session keeps its focus.
- `/spawn:new sonnet --worktree /task:start <something small>`. Pass: `.task/BRIEF.md` is in the worktree, not in the main checkout.
- A request that leans on the conversation. Pass: a brief is written, and the new session does the work from it without asking what was meant.
- A list of three items. Pass: three sessions with three different names.
- No model in the request. Pass: nothing opens, and the skill asks.

## Step 5. `bug:investigate`

**Decided**, apart from D4.

`/bug:investigate <what is wrong>` follows the pattern of `jira:ticket`: intake, then `task:start`. The task ends with an issue, not with a fix.

### Draft of `plugins/bug/skills/investigate/SKILL.md`

```markdown
---
name: investigate
description: Investigate a bug down to its root cause - start a task (.task/) that ends with an issue describing the fix. Use only when the user asks.
argument-hint: <what is wrong>
---

# Investigate a bug

The report, in the user's words: $ARGUMENTS

## 1. Check the checkout

ROOT is the output of `git rev-parse --show-toplevel`, or the current
directory when this is not a git repository.

If `ROOT/.task/BRIEF.md` exists, a task already lives here. Show its goal and
stop: one checkout holds one task.

## 2. Intake

From the report, write down: the symptom, what was expected, where and when
it was seen, how often. Ask the user, in one batch, for what is missing and
would change the search, and for where the result goes: an issue on the
repository's forge, or a ticket in a tracker.

Done when the symptom, the expectation and the destination are known.

## 3. Find the issue commands

With the tool this session has for that destination, write two commands in
full:

- FIND: lists an open issue with the title chosen below.
- CREATE: opens one with that title and a file as its body.

With no such tool, stop and tell the user.

Done when both commands have nothing left to fill in.

## 4. Start the task

Run the `task:start` skill with:

- **Goal**: find the root cause of the symptom and describe a fix.
- **Done criteria**:
  - the bug is reproduced (check: a command or a test that fails);
  - the root cause is a FINDING in `NOTES.md`, with its evidence;
  - the fix is described: the files to change, and the check that proves it.
- **Constraints**: no fix is committed. A failing test may be written; it
  goes in the issue as a patch.
- **Starting points**: the report, and what step 2 gathered.
- **Deliverable**: an issue titled `<short statement of the bug>`, with the
  sections Symptoms, Reproduction, Root cause, Proposed fix, Alternatives
  rejected (from the DEADEND and DECISION notes), Open questions. FIND and
  CREATE as written in step 3.
- **Plan**:
  1. Reproduce the bug.
  2. Narrow down where it comes from.
  3. Confirm the root cause.
  4. Describe the fix.

Done when `ROOT/.task/BRIEF.md` exists and has a `## Deliverable` section.
```

### Notes on the draft

- **Filing the issue is not a done criterion.** It is the deliverable, and `close` files it after the criteria are met.
- **The method is not rewritten here.** When a diagnosis skill is installed (`mattpocock-skills:diagnosing-bugs`, for example), the session may use it for the plan's steps. It is not a dependency, and the skill text does not name it.
- **Worktrees.** An investigation changes no code, so a clean worktree and its `.task/` can vanish when the session exits. Delivery at close covers the result: the issue exists before the folder can be lost. The README still says to prefer the main checkout for an investigation.
- **The chain.** The issue this skill files is a valid source for `jira:ticket` when the destination is Jira.

### `plugins/bug/README.md`

Sections: what it does, install, use, what it needs (a forge or tracker tool), things to know (no fix is committed; prefer the main checkout over a worktree; the issue is filed by `/task:close`; the issue can be handed to `/jira:ticket`).

### Checks

- A planted bug in a scratch repository, taken to a filed issue. Pass: the issue has the six sections, and its root cause matches the planted one.
- The session's notes hold at least one FINDING with evidence that another session can re-check.
- `git status --porcelain` shows no committed fix and no staged change.
- Give the filed issue to the ticket wrapper. Pass: its intake produces done criteria from the issue's "Proposed fix" without asking what the bug is.

## Deferred: `.task/RULES.md`

**Do not build yet.** Build it when one of these is observed in a real task:

- A wrapper's brief fills with how-to-work text that is not the user's contract.
- That text pushes `BRIEF.md` plus `STATE.md` against their 5,000 characters.

The design, for when the time comes:

- A wrapper writes `.task/RULES.md` at start. One task has one wrapper, so there is one file and nothing to merge.
- `task-inject.sh` prints the file after the core rules, under its own heading, and counts it in `fixed`.
- The file has its own cap, about 1,200 characters. Past it, the hook prints one line telling the session to read the file.
- `checkpoint` and `close` already follow what the script prints. One edit is needed: step 2 of `checkpoint` stops naming the three kinds and says "every entry the rules define".
- The file is a copy made at start. A plugin update does not change a running task.
- The budget is measured again and restated in `CLAUDE.md` and `plugins/task/README.md`.
- `tests/task-hooks.sh` gets two cases: with the file, and with the file over its cap.
- Still to design: the moment a wrapper writes the file, given that `start` creates the folder and then begins the work.

A generic note index, matching any `### KIND:` heading, is deferred on the same terms. No fourth kind has been needed.

## Not building

- A framework of sources and deliverables.
- A status skill or a board. `git worktree list` and the first line of each `STATE.md` already answer it.
- A registry through which plugins declare files to `task`.
- Several tasks in one checkout.
- Launcher backends other than the four above.
- Optional notes. FINDING, DEADEND and DECISION stay in the core.
- Writing back to Jira from `jira:ticket`.

## Open decisions

| ID | Decision | Recommendation |
| - | - | - |
| D1 | Plugin and skill names: `jira:ticket`, `bug:investigate`, `spawn:new`. | Keep them. |
| D2 | The script of `spawn` is Python. `CLAUDE.md` says scripts use bash and git only. Finding the caller's herdr space means parsing the JSON of `herdr-app ls`, and `jq` is not installed. | Scope the constraint in `CLAUDE.md` to hook scripts. Keep Python for `open.py`. Say in `plugins/spawn/README.md` that the herdr backends need Python 3. |
| D3 | Whether `jira:ticket` opens the merge request as a draft. | Not a draft. `close` has just verified every criterion. |
| D4 | Whether the wrappers name one forge tool and one tracker tool, or use what the session has. | Use what the session has, and write the exact commands into the brief at intake. Name a tool only after a run fails for lack of one. |
| D5 | Whether `spawn:new` requires a model on T3 Code, which inherits the caller's model and needs an `instanceId` to pick another. | Require it for backends 2 to 4. On T3 Code, inherit, and say in the reply that the model was not applied. |

## Documents to update

| When | File | Change |
| - | - | - |
| Step 1 | `CLAUDE.md` | The Verify section names `tests/task-hooks.sh`. |
| Step 2 | `plugins/task/README.md`, `CLAUDE.md`, `DESIGN.md` | As listed in 2e. |
| Each new plugin | `.claude-plugin/marketplace.json`, `README.md` | One entry, one table row. |
| Each new plugin | `plugins/<name>/README.md` | The user-facing description. It is read before any change of behaviour. |
| Each new plugin | `DESIGN.md` | The status column of the layers table. |
| D2, if accepted | `CLAUDE.md` | The constraint reads "Hook scripts use bash and git only." |
| When every step is done | this file | Delete it. `DESIGN.md` and the READMEs are what remains. |
