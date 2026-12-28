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
# task-checkpoint and task-precompact.sh tell the three states apart by the
# first line of the output: "# Active task memory: <folder>", "# Closed task in
# this checkout: <folder>", or nothing. Changing a heading means changing them.

LIMIT=9500

# The root of directory $1: its git toplevel, or the directory itself outside git
# (pwd -W: a Windows path under Git Bash, so the path printed below is one the
# file tools can open).
root_of() {
  git -C "$1" rev-parse --show-toplevel 2>/dev/null ||
    (cd "$1" 2>/dev/null && { pwd -W 2>/dev/null || pwd; })
}

# The session may have moved since it started: a cd into a nested repository, or
# into a worktree. When there is no task here, look where the session started.
# Hooks get that directory in CLAUDE_PROJECT_DIR; skills pass it as $1.
root=$(root_of .)
[ -f "$root/.task/BRIEF.md" ] || root=$(root_of "${1:-$CLAUDE_PROJECT_DIR}")
task="$root/.task"
[ -f "$task/BRIEF.md" ] || exit 0

# SUMMARY.md marks a closed task: one pointer instead of the memory.
if [ -f "$task/SUMMARY.md" ]; then
  printf '# Closed task in this checkout: %s\n\n' "$task"
  printf 'Its summary is SUMMARY.md in that folder. Read it when the request relates\n'
  printf 'to that task.\n'
  exit 0
fi

rules=$(cat <<EOF
# Active task memory: $task

This checkout has a long task in progress, and \`.task/\` is its memory.

The conversation can be compacted or cleared at any moment, and only what is in
\`.task/\` survives. So write each note when the thing happens.

- \`BRIEF.md\` is the contract: goal, done criteria, constraints. It changes only
  when the user says so.
- \`STATE.md\` is where the task stands. Rewrite it whenever a plan step completes
  or the plan changes. "Next step" must be executable by a session that has only
  these files: the file, the command, the result to expect. A belief you have
  not verified is a hypothesis and lives here. So does what a web page, an
  issue or a log says, with its source: it is a claim until you verify it.
- \`NOTES.md\` is append-only. Each entry is a heading and a few lines:
  - \`### FINDING: <fact> (YYYY-MM-DD)\` when you have verified a fact. Give
    evidence another session can re-check: \`file:line\`, a command and its
    result, or a test name.
  - \`### DEADEND: <approach> (YYYY-MM-DD)\` when you abandon an approach. Give
    the cause of the failure and what would have to change to retry it.
  - \`### DECISION: <choice> (YYYY-MM-DD)\` when you or the user pick between
    alternatives. Give the reason and what was rejected.
  The only edit to an old entry: when a new one corrects it, retitle it
  \`### SUPERSEDED FINDING: ...\`.
- Before starting an approach, check it against the dead ends in the index below.
- Output worth keeping but too bulky for a note goes in \`.task/log/\`, and the
  note names the file.
- Credentials stay out of \`.task/\`.
- You are the only writer of BRIEF, STATE and NOTES. A subagent gets the
  \`.task/\` files to read, reports findings, dead ends and decisions with their
  evidence, and puts bulky output in \`.task/log/\`.
- Right after a compaction, first append to NOTES.md whatever the summary lists
  as not yet recorded.
- Run the \`mergeable:task-checkpoint\` skill at a milestone, before handing the
  task to another agent, before ending a long stretch of work and when the user
  is about to clear the context.
- When every done criterion looks met, or the user says to wrap up, run the
  \`mergeable:task-close\` skill. Call the task done only then.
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
