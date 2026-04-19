---
description: Report Anthropic prompt-cache hit rate and token savings from local Claude Code session logs.
allowed-tools: Bash(bash:*)
---

Measure prompt-cache effectiveness across your recent Claude Code sessions.

```
bash ~/.claude/helpers/cache-metrics.sh $ARGUMENTS
```

Examples:
- `/cache-metrics` — all projects, last 500 calls
- `/cache-metrics --last-n 100` — only the 100 most recent API calls
- `/cache-metrics --project my-repo` — filter to one project
