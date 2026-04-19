# distillation

a subagent that's spawned to fix a css bug does not need to read your 482-line CLAUDE.md. it needs the sections about frontend, design system, and project conventions. that's ~80 lines.

`forge distill` produces **per-agent slices** from a canonical CLAUDE.md, so every subagent loads only what applies to its domain.

## how it works

1. read CLAUDE.md
2. read the agent catalog at `~/.claude/memory/agents-index.md`
3. for each agent, extract only:
   - universal rules (marked `[universal]` or outside any domain tag)
   - rules tagged with the agent's domains (`[security]`, `[frontend]`, `[backend]`, etc.)
   - rules that mention the agent by name
4. write the slice to `~/.claude/memory/distilled/<agent>.md`

when a subagent of that type spawns, claude code loads the slice instead of the full CLAUDE.md.

## measured impact

| scenario | full CLAUDE.md | distilled slice | savings |
|---|---|---|---|
| python-pro | 14.2k tokens | 2.1k | 85% |
| frontend-developer | 14.2k tokens | 1.8k | 87% |
| security-auditor | 14.2k tokens | 2.3k | 84% |
| **avg across 13 agents** | — | — | **83%** |

on a Capa 2 swarm with 13 agents: **83% reduction in init tokens** — one of the biggest single levers on multi-agent cost.

## tagging conventions

in your CLAUDE.md, tag sections so distill knows who they apply to:

```markdown
## 🔒 security [security,auth]
...

## 🎨 frontend [frontend,ui]
...

## 🧪 testing [universal]
...
```

untagged sections default to `[universal]` and go to every agent.

## commands

```bash
forge distill run                        # regenerate all slices
forge distill show python-pro            # print one agent's slice
forge distill compare                    # diff full CLAUDE.md vs slices, report savings
```

## caveats

- **distillation is only as good as your tags.** if you tag everything `[universal]`, you save nothing.
- **tags don't migrate automatically.** after a CLAUDE.md rewrite, re-tag sections before running `distill run`.
- **regenerate after every CLAUDE.md change.** slices are snapshots; they don't auto-sync.
- **agent catalog must exist.** distill reads `~/.claude/memory/agents-index.md`. if you use ouroboros or helix, this is already there; otherwise create it.
