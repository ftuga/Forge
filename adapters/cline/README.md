# cline adapter

**status:** planned for v1.1.

- **batch** — cline has workflows; a cline-native adapter would dispatch workflow invocations instead of `claude -p`
- **distill** — cline uses rule files; distilled slices map 1:1 to per-role rules
- **cache-metrics** — cline does not expose the anthropic cache usage fields in its logs, so there is no port path for this script today

planned for v1.1. contributions welcome with `adapter: cline` tag.
