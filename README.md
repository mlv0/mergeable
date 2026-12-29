# skills

My Claude Code plugins, one folder each in `plugins/`.

| Plugin | What it does | Install |
| - | - | - |
| [task](plugins/task/README.md) | gives each long task its own memory, a local `.task/` folder that survives `/clear` and compaction | `/plugin install task --marketplace mlv0/skills` |
| [jira](plugins/jira/README.md) | takes a Jira ticket to a merge request: analysis, questions and a plan when the ticket needs them, implementation as a task, then a push you confirm | `/plugin install jira --marketplace mlv0/skills` |
