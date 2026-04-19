# forge benchmarks

measured on helix_asisten over 500+ API calls and 31 sessions.

## prompt-cache hit rate

```
⬡ cache-metrics · 500 API calls · 2 projects

  hit_rate           91.8%
  tokens_saved       42.5M
  savings_pct        80.6%
  p50 call savings   84%
  p99 call savings   12%

verdict: healthy (target ≥60%)
```

what it means: when Claude Code reuses cached prefixes (CLAUDE.md, tool defs, conversation), you pay ~10% of the normal input-token price for those tokens. forge's cache-metrics reads `~/.claude/projects/*/*.jsonl` and aggregates `message.usage` fields — no external services, no telemetry.

## context distillation

| scenario | baseline CLAUDE.md | distilled slice | savings |
|---|---|---|---|
| python-pro agent | 482 lines / 14.2k tokens | 86 lines / 2.1k tokens | **85%** |
| frontend-developer | 482 lines / 14.2k tokens | 73 lines / 1.8k tokens | **87%** |
| security-auditor | 482 lines / 14.2k tokens | 91 lines / 2.3k tokens | **84%** |
| avg across 13 agents | — | — | **83%** |

projected impact on a Capa 2 swarm (13 agents spawning): **83% reduction in init tokens**.

## batch dispatcher

spec file → worktrees → parallel `claude -p`:

```
6 tasks, --parallel 3 → 3 concurrent worktrees
  total wall-clock:     11m 42s  (vs 28m sequential)
  wall-clock speedup:   2.4×
  isolation failures:   0  (no cross-task branch pollution)
  merge conflicts:      0  (each task = independent branch)
```

## reproducing

```bash
# cache metrics — needs some prior claude sessions to have something to read
forge cache-metrics --last-n 500

# distillation — run against your actual CLAUDE.md
forge distill run
forge distill compare

# batch — dispatch a sample spec (uses git worktrees, so run in a real repo)
forge batch plan examples/tasks.md
forge batch run examples/tasks.md --parallel 2
```
