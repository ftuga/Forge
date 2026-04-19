# claude code adapter

default target. `install.sh` at repo root does everything:

1. copies `hooks/*.sh` → `~/.claude/helpers/`
2. installs `~/.local/bin/forge` CLI dispatcher
3. runs a smoke test against `cache-metrics`

no hooks registered in `settings.json` — forge is pure CLI + slash commands, it does not intercept tool calls.

## manual install

```bash
mkdir -p ~/.claude/helpers
cp hooks/*.sh ~/.claude/helpers/
chmod +x ~/.claude/helpers/*.sh

# optional: install the CLI wrapper
install -m 755 install.sh /tmp/forge-install.sh
bash /tmp/forge-install.sh
```

## verify

```bash
forge cache-metrics --last-n 50
forge distill compare
forge batch plan examples/tasks.md
```
