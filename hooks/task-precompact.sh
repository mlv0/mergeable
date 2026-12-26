#!/usr/bin/env bash
# PreCompact hook of the mergeable plugin.
#
# Claude Code uses a PreCompact hook's stdout as instructions for the
# compaction summary. When a task is active, ask the summary to carry what has
# not reached .task/NOTES.md yet, so a compaction that arrives before the
# notes are written does not lose the reasons. The rules printed by
# task-inject.sh tell the next session to write those items down first.

root=$(git rev-parse --show-toplevel 2>/dev/null) || root=$(pwd -W 2>/dev/null || pwd)
task="$root/.task"
[ -f "$task/BRIEF.md" ] || exit 0
[ -f "$task/SUMMARY.md" ] && exit 0

cat <<EOF
This session works on a long task whose memory is the folder $task.
In the summary, include a section titled "Not yet recorded in .task/NOTES.md".
List there every FINDING, DEADEND and DECISION of this conversation that was
not written to NOTES.md, each with what the task memory rules ask of its entry:
the evidence, the cause of the failure, the reason and what was rejected.
Write "nothing" in that section when everything was recorded.
Also keep the plan step in progress and what remains to finish it.
EOF
