# forge threat model

forge is an **ops toolkit**, not a security layer. its jobs are dispatch, observability, and compression. but it touches sensitive things — git worktrees, your session jsonl files, your CLAUDE.md — so here's the honest scope.

## in scope

### batch dispatcher
- **worktree isolation** — each task runs in its own `git worktree`, so a runaway task can't corrupt your main tree's staging area or uncommitted changes
- **branch hygiene** — every task lives on a named branch; merge or discard per task
- **log separation** — each task writes to `.forge-worktrees/<id>/forge.log` so cross-task stdout doesn't interleave

### cache-metrics
- **read-only** — only reads `~/.claude/projects/*/*.jsonl`; never writes, never sends over the network
- **local-only aggregation** — all math happens in bash + jq locally

### distillation
- **deterministic** — given the same CLAUDE.md + agent catalog, always produces the same slices (no LLM call)
- **opt-in per agent** — a missing agent entry means no slice generated; no implicit coverage

## out of scope

- **not a sandbox.** `claude -p` inside a worktree still has the same permissions as your user. a malicious prompt injection in a batch task can do anything your user can do on the host. pair with [aegis](https://github.com/ftuga/aegis) if you care about this.
- **not a secrets scanner.** forge does not inspect prompts or task specs for leaked credentials. aegis L3 handles that at the tool-call level.
- **not a routing enforcer.** forge dispatches whatever spec you give it; it does not check if tasks are assigned to the right agents. cortex's routing-check handles that.
- **not tamper-proof.** if a local attacker can modify `~/.claude/helpers/batch.sh`, they own your batches. use aegis L4 integrity-manifest to detect that.
- **no auth on the CLI.** anyone with shell access to your box can run `forge batch`. treat it as a local tool.

## assumptions

1. your git config is correct — forge trusts `git` to produce consistent branches + worktrees
2. your `claude` binary is the real one — forge calls `claude -p` by name; if `PATH` is hijacked, so are your batches
3. `~/.claude/projects/` is readable by your user only (default file perms from claude code installer)
4. you run forge from inside a repo with a clean-enough working tree to spawn a worktree

## if you need hardening

| concern | who handles it |
|---|---|
| prompt injection inside a batch task | [aegis L1](https://github.com/ftuga/aegis) injection-detector |
| a batch task curl-pipes to shell | [aegis L2](https://github.com/ftuga/aegis) network-egress |
| a batch task writes secrets to disk | [aegis L3](https://github.com/ftuga/aegis) secrets-scanner |
| forge scripts themselves tampered | [aegis L4](https://github.com/ftuga/aegis) integrity-manifest |
| agent routed to wrong domain | [cortex](https://github.com/ftuga/Cortex) routing-check |

forge is the workshop. aegis is the lock on the door.
