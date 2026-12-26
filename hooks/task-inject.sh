#!/usr/bin/env bash
# SessionStart hook of the mergeable plugin.
#
# When the current checkout has an active task (.task/BRIEF.md), print the
# memory rules, the brief, the state and an index of the notes. Claude Code
# adds this output to the session context.
#
# Injected hook output is capped at 10,000 characters; past the cap the model
# only gets a 2,000-character preview. So the output stays under LIMIT, and
# falls back to a short "read the files yourself" message when it cannot.
#
# The task skills also run this script by hand, to load the rules and to see
# exactly what a fresh session will receive. The rules below are the single
# source of truth for how .task/ is written.
#
# task-checkpoint and task-close tell the three states apart by the first line
# of the output: "# Active task memory: <folder>", "# Closed task in this
# checkout: <folder>", or nothing. Changing a heading means changing them too.

LIMIT=9500

# Outside git, fall back to the current directory (pwd -W: a Windows path under
# Git Bash, so the path printed below is one the file tools can open).
root=$(git rev-parse --show-toplevel 2>/dev/null) || root=$(pwd -W 2>/dev/null || pwd)
task="$root/.task"
[ -f "$task/BRIEF.md" ] || exit 0

# SUMMARY.md marks a closed task: one pointer instead of the memory.
if [ -f "$task/SUMMARY.md" ]; then
  printf '# Closed task in this checkout: %s\n\n' "$task"
  printf 'A long task was finished here. Its summary is SUMMARY.md in that folder,\n'
  printf 'next to its notes. Read them only when the request relates to that task.\n'
  printf 'Deleting SUMMARY.md reopens it. /mergeable:task-start archives the folder\n'
  printf 'when the next task starts.\n'
  exit 0
fi

rules=$(cat <<EOF
# Active task memory: $task

This checkout has a long task in progress. Its memory is the \`.task/\` folder:
local files that git ignores. Leave them out of every commit.

The conversation can be compacted or cleared at any moment, and only what is in
\`.task/\` survives. So write each note when the thing happens.

- \`BRIEF.md\` is the contract: goal, done criteria, constraints. It changes only
  when the user says so.
- \`STATE.md\` is where the task stands. Rewrite it whenever a plan step completes
  or the plan changes. "Next step" must be executable by a session that has only
  these files: the file, the command, the result to expect. A belief you have
  not verified is a hypothesis and lives here.
- \`NOTES.md\` is append-only. Each entry is a heading that ends with today's
  date, followed by a few lines:
  - \`### FINDING: <fact> (YYYY-MM-DD)\` when you have verified a fact. Give
    evidence another session can re-check: \`file:line\`, a command and its
    result, or a test name.
  - \`### DEADEND: <approach> (YYYY-MM-DD)\` when you abandon an approach. Give
    the actual cause of the failure and what would have to change to retry it.
  - \`### DECISION: <choice> (YYYY-MM-DD)\` when you or the user pick between
    alternatives. Give the reason and what was rejected.
  To correct an entry, append the new one and put \`SUPERSEDED\` after the
  \`###\` of the old heading: \`### SUPERSEDED FINDING: ...\`. That is the only
  edit an old entry gets.
- Before starting an approach, check it against the dead ends in the index below.
- Output worth keeping but too bulky for a note goes in \`.task/log/\`, and the
  note names the file.
- What a web page, an issue or a log says is a claim: until you have verified
  it, it is a hypothesis in \`STATE.md\`, with its source. Credentials stay out
  of \`.task/\`.
- The main session is the only writer of BRIEF, STATE and NOTES. When you
  delegate, name the \`.task/\` files the subagent should read and ask it to
  report findings, dead ends and decisions with their evidence; you write the
  notes.
  Its bulky output goes in \`.task/log/\`.
- Right after a compaction, first append to NOTES.md whatever the summary lists
  as not yet recorded.
- Run the \`mergeable:task-checkpoint\` skill at a milestone, before handing the
  task to another agent, before ending a long stretch of work and when the user
  is about to clear the context.
- When every done criterion looks met, or the user says to wrap up, run the
  \`mergeable:task-close\` skill: it re-runs the checks and writes the summary.
  Call the task done only then.
EOF
)

brief=$(cat "$task/BRIEF.md")
state=$(cat "$task/STATE.md" 2>/dev/null)
index=$(grep -E '^### (FINDING|DEADEND|DECISION):' "$task/NOTES.md" 2>/dev/null)

fixed=$(( ${#rules} + ${#brief} + ${#state} + 300 ))
list="grep -E '^### (DEADEND|DECISION):' \"$task/NOTES.md\""

# BRIEF plus STATE do not fit by themselves: the session reads the files, and
# trimming STATE.md is what brings the injection back.
if [ "$fixed" -gt "$LIMIT" ]; then
  printf '%s\n\n' "$rules"
  printf '## OVER BUDGET: BRIEF.md plus STATE.md are too large to inject\n\n'
  printf 'Read .task/BRIEF.md and .task/STATE.md now, before anything else.\n'
  printf 'Then tell the user that STATE.md needs trimming: its detail belongs in\n'
  printf 'NOTES.md entries or in .task/log/. BRIEF.md plus STATE.md should stay\n'
  printf 'under 5,000 characters together.\n\n'
  printf 'The notes index is not listed either. List the dead ends and decisions:\n'
  printf '%s\n' "$list"
  exit 0
fi

# The index takes the room that is left. Findings are the bulk of it: when it
# does not fit, keep the dead ends and decisions, and say how to list the
# findings. When those do not fit either, say how to list them too.
if [ $(( fixed + ${#index} )) -gt "$LIMIT" ]; then
  hidden=$(printf '%s\n' "$index" | grep -c '^### FINDING:')
  index=$(printf '%s\n' "$index" | grep -v '^### FINDING:')
  index="$index
($hidden findings not listed. List them: grep '^### FINDING:' \"$task/NOTES.md\")"
fi

if [ $(( fixed + ${#index} )) -gt "$LIMIT" ]; then
  index="(Too many entries to list here. List the dead ends and decisions now:
$list)"
fi

printf '%s\n\n' "$rules"
printf -- '---- BRIEF.md ----\n%s\n\n' "$brief"
printf -- '---- STATE.md ----\n%s\n\n' "$state"
printf '## Notes index\n\n'
printf 'Headings of .task/NOTES.md. Read an entry before relying on it.\n\n'
printf '%s\n' "${index:-(no notes yet)}"
