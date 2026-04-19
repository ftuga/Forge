# Forge — Ops Toolkit for Claude Code Power Users

> *Forge: where raw material becomes tool. Observability, parallel batches, and context discipline — the workshop behind heavy agent use.*

**Forge** is a small, opinionated toolkit for people running [Claude Code](https://claude.com/claude-code) seriously — multiple concurrent tasks, long-lived projects, measurable token budgets.

It solves three things most users hit but rarely instrument:

- **Parallel batch execution** via isolated `git worktree` per task
- **Prompt-cache observability** — measure the hit rate you're actually getting
- **Context distillation** — compress CLAUDE.md per-agent so init tokens don't dominate

No framework lock-in. Three shell scripts + a Python helper. Install in 60 seconds.

---

## Why this exists

The default Claude Code workflow is single-threaded against a single working directory. That's fine for ad-hoc work. It breaks when:

1. **You want to run 4 tasks in parallel** without them stepping on each other's branches or uncommitted changes.
2. **You're burning tokens but don't know why** — the prompt cache might be hitting at 15% or at 95%, and you have no dashboard.
3. **Your CLAUDE.md grew to 400 lines** and every subagent now pays to read rules that have nothing to do with its domain.

Forge addresses each with a focused script.

---

## The three tools

### 1. `forge batch` — worktree-based parallel dispatch

**What it does:** reads a spec file listing independent tasks, creates a git worktree per task (under `.forge-worktrees/`), and invokes `claude -p <prompt>` in each — optionally in parallel. Each task gets an isolated working tree, its own branch, and a log file. Merge or discard per task at the end.

**Spec file format** (`tasks.md`):

```markdown
# Sprint 14 batch

- [ ] ID:TASK-01 | branch:feat/users-api | prompt: "implement GET /users with pagination"
- [ ] ID:TASK-02 | branch:fix/auth-jwt   | prompt: "fix JWT expiry edge case in middleware"
- [ ] ID:TASK-03 | branch:docs/openapi   | prompt: "regenerate openapi.json from current routes"
```

**Commands:**

```bash
forge batch plan tasks.md                # preview tasks, parsed from spec
forge batch run tasks.md                 # sequential: one task, then next
forge batch run tasks.md --parallel      # all at once, logs per task
forge batch status                       # list active worktrees
forge batch cleanup                      # remove finished worktrees (asks before deleting)
```

**Why worktrees and not just branches:** a worktree is a second checkout of the same repo on a separate directory. Two parallel `claude -p` runs on the same repo would trip over each other's file edits, index locks, and terminal state. With worktrees each task is effectively its own workspace — the only shared state is the `.git/` object database, which is safe for concurrent reads.

**What this doesn't do:** it doesn't orchestrate dependencies between tasks. If TASK-02 needs TASK-01's output, don't batch them — run them sequentially in the same session. Forge batch is for **independent** work.

### 2. `forge cache-metrics` — prompt cache observability

**What it does:** parses Claude Code's local logs (`~/.claude/projects/*/*.jsonl`), reads the `message.usage` field on every API call, and reports:

- **Hit rate** = `cache_read_input_tokens / (input + cache_read + cache_creation)`
- **Write rate** = `cache_creation_input_tokens / total`
- **Estimated savings** = `reads × 0.90 - creates × 0.25` (Anthropic cache pricing)
- **Per-project breakdown**

**Example output:**

```
⬡ Cache Metrics — last 500 API calls
────────────────────────────────────────────
  Total input tokens (incl. cache): 52,431,208
  • Fresh input                   :  3,118,204  ( 5.9% miss)
  • Cache read                    : 48,126,992  (91.8% hit)
  • Cache creation                :  1,186,012  ( 2.3% write)
  Output tokens                   :  4,812,003

  Hit rate: 91.8%  → ✅ Cache working well
  Estimated savings: ~80.6%  (42,529,881 tokens)

  Top projects by activity:
    my-app                          287 calls  hit= 94.2%
    helix_asisten                   145 calls  hit= 88.1%
```

**Verdict thresholds:**

| Hit rate | Verdict |
|---|---|
| ≥ 60% | ✅ Healthy — maintain stable system prompt |
| 30–60% | ⚠️ Medium — CLAUDE.md or tool defs may be churning |
| < 30% | 🚨 Critical — review system prompt stability |

**Why it matters:** the Anthropic prompt cache has a **5-minute TTL** and costs 90% less on reads than fresh input. A poorly structured session (changing system prompt, inconsistent message ordering) can cost you 5–10x in tokens. Most users never check this because Claude Code doesn't surface it.

**Commands:**

```bash
forge cache-metrics                           # default: last 200 calls, all projects
forge cache-metrics --last-n 1000             # wider window
forge cache-metrics --project my-app          # filter to one project
```

### 3. `forge distill` — per-agent context compression

**What it does:** takes a large `CLAUDE.md` and produces **per-agent slices** containing only the rules relevant to that agent's domain. Each subagent spawn then loads its slice instead of the full file, cutting init tokens dramatically.

**The problem it solves:** CLAUDE.md grows. A 400-line file with rules for 15 domains gets loaded in full every time any subagent spawns. If you run 10 subagents in a session, you pay the full CLAUDE.md tax 10 times — most of it irrelevant to each specific agent.

**How it works:**

1. Reads `CLAUDE.md` and your agent roster (`~/.claude/memory/agents-index.md`).
2. For each agent, extracts only the sections whose categories overlap the agent's declared expertise (via keyword matching + explicit `@only:agent-name` markers).
3. Writes `~/.claude/distilled/<agent>.md` — typically **80–96% smaller** than the original.
4. The subagent loader prefers the distilled slice when present.

**Commands:**

```bash
forge distill run                      # regenerate all agent slices
forge distill show python-pro          # preview what python-pro would load
forge distill compare                  # full CLAUDE.md vs all slices, total token delta
```

**Measured effect:** on a 400-line CLAUDE.md and a 13-agent swarm, total init tokens dropped from ~85K → ~14K (**83% reduction**) without observed quality regression.

**What this doesn't do:** it doesn't compress the main agent's context — only subagent spawns. The main agent still reads the full CLAUDE.md because it needs global awareness.

---

## Install

```bash
git clone https://github.com/ftuga/Forge ~/forge
cd ~/forge
bash install.sh
```

`install.sh`:

1. Copies `src/*.sh` → `~/.claude/helpers/`
2. Installs the `forge` wrapper in `~/.local/bin/` (commands: `batch | cache-metrics | distill`)
3. Runs a smoke test: parses an example spec, reads local cache logs, shows one distillation slice.

**Dependencies:** `bash`, `git` (≥2.5 for worktree), `python3`, `jq` (optional, for prettier output). No binary deps, no network calls at install time.

---

## Usage patterns

### Pattern 1 — Friday batch

End of the week, you have 6 independent refactors lined up. Instead of doing them sequentially:

```bash
cat > friday.md <<'EOF'
- [ ] ID:R-01 | branch:refactor/auth-cleanup | prompt: "remove deprecated /debug/* endpoints"
- [ ] ID:R-02 | branch:refactor/migrations   | prompt: "consolidate 3 empty migrations into one"
- [ ] ID:R-03 | branch:refactor/typing       | prompt: "add type hints to services/billing.py"
- [ ] ID:R-04 | branch:refactor/logs         | prompt: "switch print() to structlog across workers/"
- [ ] ID:R-05 | branch:refactor/pytest       | prompt: "convert unittest-style tests to pytest"
- [ ] ID:R-06 | branch:refactor/deps         | prompt: "upgrade fastapi to latest compatible"
EOF

forge batch run friday.md --parallel
```

6 parallel `claude -p` processes, 6 isolated worktrees, 6 log files. Monday morning: review each branch, merge or discard.

### Pattern 2 — Weekly cache review

Once a week, check cache health:

```bash
forge cache-metrics --last-n 2000
```

If hit rate drops below 60%, diff your recent CLAUDE.md against the last stable version — you probably added something that invalidates cache prefixes.

### Pattern 3 — Before a big swarm

About to spawn 10+ subagents in one session:

```bash
forge distill run
forge distill compare
```

If `distill compare` reports >60% reduction, your session will be materially cheaper. If <30%, your CLAUDE.md is already mostly agent-specific (or there's too much shared state and slicing isn't helping).

---

## What Forge does NOT do

- **Not an agent framework.** It doesn't create, route, or coordinate agents. Pair it with [Cortex](https://github.com/ftuga/Cortex) for that.
- **Not a security layer.** See [Aegis](https://github.com/ftuga/aegis).
- **Not a memory system.** Cache metrics measure the *prompt cache*, not a persistent memory store.
- **Not CI integration.** `forge batch` is for local/interactive use. For CI, use your existing runner.

---

## Relation to the Helix stack

Forge is one of four sibling projects:

- **[Aegis](https://github.com/ftuga/aegis)** — harness security
- **[Ouroboros](https://github.com/ftuga/Ouroboros)** — self-evolving harness
- **[Cortex](https://github.com/ftuga/Cortex)** — cognitive loop
- **[Forge](https://github.com/ftuga/Forge)** (this repo) — ops toolkit

Forge is the most independent — you can install it on a plain Claude Code setup without adopting any other piece. It's the gateway drug to the rest of the stack.

---

## Measured baseline

From the [Helix](https://github.com/lfrontuso/helix_asisten) reference deployment:

| Tool | Observed result |
|---|---|
| `forge batch` | 6 parallel refactors completed in ~18 minutes wall-clock vs ~95 minutes sequential |
| `forge cache-metrics` | 91.8% hit rate, ~80.6% savings over 500 API calls across 2 projects |
| `forge distill` | 83% token reduction on init for 13-agent swarm |

---

## License

AGPL-3.0. See [LICENSE](LICENSE).

## Status

**v1.0** — all three tools shipped. Measured in production since 2026-04-18.
