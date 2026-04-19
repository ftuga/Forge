<div align="center">

# 🔨 forge

**the workshop. parallel batches, cache telemetry, context discipline.**

[![License: AGPL v3](https://img.shields.io/badge/license-AGPL%20v3-blue.svg)](LICENSE)
[![Claude Code](https://img.shields.io/badge/claude%20code-plugin-orange)](.claude-plugin/plugin.json)
[![Cache Hit Rate](https://img.shields.io/badge/cache%20hit-91.8%25-brightgreen)](benchmarks/)
[![Distillation](https://img.shields.io/badge/distill%20savings-83%25-purple)](docs/distill.md)
[![Install Time](https://img.shields.io/badge/install-60s-lightgrey)](#install)

*the workshop where you hammer multiple agents into one coordinated swing. no framework. three scripts. measured in production.*

</div>

---

```
BATCH WALL-CLOCK     ████████████████████  2.4× speedup (6 tasks · --parallel 3)
CACHE HIT RATE       ██████████████████░░  91.8% (500 API calls · 2 projects)
DISTILL SAVINGS      ████████████████░░░░  83% avg per-agent init reduction
WORKTREE ISOLATION   ✓                     0 cross-task branch pollution
INSTALL TIME         ·                     60s · no network deps at install
```

**the problem.** claude code is built for one task at a time in one working directory. the moment you try to run it seriously — 4 refactors in parallel, a 400-line CLAUDE.md shared across 13 subagents, a token bill you can't explain — the defaults break down. there is no dashboard for the prompt cache, no mechanism to slice CLAUDE.md per-agent, and no clean way to parallelize without stepping on your own branches.

**forge** is three sharp tools for the power user: **batch** (worktree-based parallel dispatch), **cache-metrics** (prompt-cache observability), **distill** (per-agent context compression).

each is independently valuable. together they let you run claude code at 5–10× the scale the defaults comfortably support.

---

## before / after

**before — naked claude code at scale:**
```
power user     → opens 4 terminals, 4 `claude -p` sessions on same repo
               → they race on the index lock, corrupt each other's staging,
                 branches get mixed up
user           → "my bill doubled this month"
claude code    → (no cache telemetry surfaced anywhere)
subagent spawn → reads full 482-line CLAUDE.md every time, 13× per swarm
```

**after — forge:**
```
power user     → `forge batch run friday.md --parallel 4`
               → 4 isolated git worktrees, 4 branches, 4 log files, 0 conflicts
user           → `forge cache-metrics` → "hit rate 91.8%, savings 80.6%"
subagent spawn → reads distilled slice (2.1k tokens), 83% less than baseline
```

---

## the 3 tools

| # | tool | what | how it surfaces |
|---|---|---|---|
| **1** | **batch** | worktree-per-task dispatcher; reads a markdown spec, spawns `claude -p` per task, optional `--parallel N` | `forge batch plan/run/status/cleanup` |
| **2** | **cache-metrics** | parses `~/.claude/projects/*/*.jsonl`, aggregates `usage` fields, reports hit rate + savings | `forge cache-metrics [--last-n N] [--project X]` |
| **3** | **distill** | slices CLAUDE.md per-agent using `[tag]` syntax + agent catalog | `forge distill run/show/compare` |

full specs → [`docs/batch.md`](docs/batch.md) · [`docs/cache-metrics.md`](docs/cache-metrics.md) · [`docs/distill.md`](docs/distill.md)

---

## install

### claude code (primary target)

```bash
git clone https://github.com/ftuga/Forge.git ~/forge
bash ~/forge/install.sh
```

the installer copies 3 helpers into `~/.claude/helpers/`, installs the global `forge` CLI at `~/.local/bin/forge`, and runs a smoke test against your existing session logs. no network calls at install time, no hooks registered — forge is pure CLI + slash commands.

### other platforms

| platform | batch | cache-metrics | distill | path |
|---|---|---|---|---|
| **claude code** | ✅ | ✅ | ✅ | [`adapters/claude-code/`](adapters/claude-code/) |
| **cursor** | ✅ (swap binary) | ❌ (no cache logs) | ✅ | [`adapters/cursor/`](adapters/cursor/) |
| **cline** | 🟡 planned v1.1 | ❌ | 🟡 planned | [`adapters/cline/`](adapters/cline/) |
| **windsurf** | 🟡 planned v1.1 | — | 🟡 planned | — |

batch and distill are mostly platform-agnostic (batch needs a non-interactive CLI binary; distill is pure text). cache-metrics is claude-code-specific because it reads claude code's session jsonl format.

---

## what you get

```
✓ 5 slash commands: /batch-plan /batch-run /batch-status /cache-metrics /distill
✓ ~/.claude/helpers/{batch,cache-metrics,distill}.sh
✓ global `forge` CLI (~/.local/bin/forge)
✓ examples/tasks.md — sample batch spec you can copy
✓ no hooks, no daemons, no network side effects
```

---

## benchmarks

### batch dispatcher

```
⬡ forge batch · 6 tasks · --parallel 3 · helix_asisten repo

  wall-clock (sequential):   28m 04s
  wall-clock (--parallel 3): 11m 42s
  speedup:                   2.4×
  isolation failures:        0
  merge conflicts:           0
```

### prompt-cache hit rate

```
⬡ cache-metrics · 500 API calls · 2 projects

  hit_rate           91.8%  ← healthy (≥60%)
  tokens_saved       42.5M
  savings_pct        80.6%
  p50 call savings   84%
  p99 call savings   12%    ← cold-start calls (expected)
```

### distillation

| scenario | baseline | distilled | savings |
|---|---|---|---|
| python-pro | 14.2k tokens | 2.1k | **85%** |
| frontend-developer | 14.2k tokens | 1.8k | **87%** |
| security-auditor | 14.2k tokens | 2.3k | **84%** |
| **avg across 13 agents** | — | — | **83%** |

reproduce → [`benchmarks/`](benchmarks/)

---

## why worktrees (and not just branches)

a worktree is a second checkout of the same repo on a separate directory. two parallel `claude -p` runs on the same repo would trip over each other's index lock, uncommitted changes, and terminal state. worktrees give each task its own working tree while sharing the `.git/objects` database — safe for concurrent reads, cheap on disk.

forge does NOT spawn temp clones (too heavy), does NOT use chroots or containers (too invasive). it uses the native `git worktree` primitive that has been stable since git 2.5.

---

## what forge does NOT do

- **not an agent framework.** it dispatches `claude -p` but does not route, coordinate, or learn. pair with [cortex](https://github.com/ftuga/Cortex) for routing and [ouroboros](https://github.com/ftuga/Ouroboros) for learning.
- **not a security layer.** a runaway batch task has the same permissions as your user. pair with [aegis](https://github.com/ftuga/aegis).
- **not a CI runner.** forge batch is for local interactive use. CI should use your existing runner (GitHub Actions, Jenkins, etc.).
- **not a memory system.** cache-metrics measures the *prompt cache*, not a persistent store. for memory, see [cortex](https://github.com/ftuga/Cortex).
- **not magic.** if your CLAUDE.md has no `[tags]`, distill saves nothing. you have to mark up your domains.

---

## ecosystem

forge is one of four tools extracted from [**helix**](https://github.com/ftuga/helix_asisten) — an auto-evolving agent framework.

| repo | icon | focus |
|---|---|---|
| **[aegis](https://github.com/ftuga/aegis)** | 🛡️ | harness security (6 runtime hooks) |
| **[ouroboros](https://github.com/ftuga/Ouroboros)** | 🐍 | self-evolving agent rules |
| **[cortex](https://github.com/ftuga/Cortex)** | 🧠 | agent cognition |
| **[forge](https://github.com/ftuga/Forge)** | 🔨 | multi-agent ops (you are here) |
| **[helix](https://github.com/ftuga/helix_asisten)** | 🧬 | the umbrella: all four wired together |

forge is the most independent of the four — install it on a plain claude code setup without adopting anything else. it's the gateway drug.

---

## status

**v1.0** — all 3 tools shipped and measured. cache-metrics telemetry stable, distill handles multi-tag sections, batch tested with up to 8 parallel worktrees.
**license:** AGPL-3.0 — if you run it as a service, share your changes.
**contributions:** adapters for cursor/cline/windsurf welcome. open an issue with `adapter:<platform>` tag.
