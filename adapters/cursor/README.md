# cursor adapter

**status:** batch + distill work standalone. cache-metrics is claude-code-specific.

- **`forge batch`** — fully portable. it dispatches `claude -p`, but you can swap the binary for `cursor-agent` or any other non-interactive CLI by editing the `CLAUDE_BIN` env in `batch.sh`.
- **`forge distill`** — pure text processing against any CLAUDE.md / `.cursorrules` file. point it at `.cursorrules` and it produces per-agent slices.
- **`forge cache-metrics`** — reads claude code session jsonl format. cursor does not expose the same logs, so this script won't produce useful output on cursor-only setups.

open an issue with `adapter: cursor` tag if you want a cursor-native cache telemetry port.
