# cache-metrics

claude code writes one jsonl file per session under `~/.claude/projects/<project-name>/<uuid>.jsonl`. each message has a `usage` block:

```json
{
  "usage": {
    "input_tokens": 312,
    "cache_creation_input_tokens": 14208,
    "cache_read_input_tokens": 125400,
    "output_tokens": 487
  }
}
```

`forge cache-metrics` aggregates these across sessions and reports:

- **hit_rate** = `cache_read / (cache_read + cache_creation + input)` — fraction of input tokens served from cache
- **tokens_saved** = `cache_read × 0.9` — anthropic charges ~10% for cached reads, so each cached token saves ~90% vs re-sending
- **savings_pct** = tokens_saved / total_input_cost_without_cache
- **p50 / p99 call savings** — per-call distribution so you can see if a few heavy calls dominate

## why this matters

if your hit rate is 15%, you're paying 6× more than someone at 90%. causes of low hit rate:

- **CLAUDE.md changing mid-session** (even whitespace) invalidates the prefix cache
- **tool definitions changing** (adding/removing MCPs)
- **session too short** to amortize the cache-creation cost (first call pays 1.25× to write cache)

## reading the output

```
⬡ forge cache-metrics · 500 API calls · 2 projects

  hit_rate           91.8%   ← healthy (≥60%)
  tokens_saved       42.5M   ← absolute savings
  savings_pct        80.6%   ← fraction of input cost avoided
  p50 call savings   84%     ← typical call saves 84%
  p99 call savings   12%     ← worst 1% save only 12% (likely cache-creation calls)
```

p99 << p50 is expected — cold-start calls always pay to create the cache. p99 ≈ p50 means the cache is barely being used (suspicious).

## flags

- `--last-n N` — only analyze the N most recent API calls (default 500)
- `--project NAME` — filter to one project directory
- `--json` — emit machine-readable output instead of the formatted report

## caveats

- **anthropic pricing assumption.** tokens_saved uses a 0.9× factor consistent with current cache pricing. if anthropic changes the multiplier, re-read [the cache docs](https://docs.anthropic.com/en/docs/build-with-claude/prompt-caching) and adjust.
- **local-only.** this does not query the anthropic API. it parses your on-disk session logs.
- **session logs rotate.** claude code may trim old logs; very old history won't be visible.
