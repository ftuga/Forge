---
description: Compress CLAUDE.md into per-agent slices so subagents only load rules relevant to their domain.
allowed-tools: Bash(bash:*)
---

Run context distillation.

```
bash ~/.claude/helpers/distill.sh $ARGUMENTS
```

Subcommands:
- `run` — produce per-agent slices from CLAUDE.md
- `show <agent>` — print the distilled slice for one agent
- `compare` — diff full CLAUDE.md vs distilled slices, report token savings
