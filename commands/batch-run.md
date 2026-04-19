---
description: Execute a Forge batch — spawns isolated worktrees + claude -p per task. Add --parallel N for concurrency.
allowed-tools: Bash(bash:*)
---

Execute a Forge batch.

```
bash ~/.claude/helpers/batch.sh run $ARGUMENTS
```

Examples:
- `/batch-run tasks.md` — sequential
- `/batch-run tasks.md --parallel 4` — up to 4 in parallel
