#!/usr/bin/env bash
# Forge installer — ops toolkit.
set -euo pipefail

FORGE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="$HOME/.claude"
HELPERS="$CLAUDE_DIR/helpers"
BIN_DIR="${HOME}/.local/bin"
mkdir -p "$HELPERS" "$BIN_DIR"

GREEN="\033[0;32m"; BLUE="\033[0;34m"; NC="\033[0m"

echo -e "${BLUE}⬡ Forge installer${NC}"

for f in batch.sh cache-metrics.sh distill.sh; do
    cp "$FORGE_DIR/hooks/$f" "$HELPERS/$f"
    chmod +x "$HELPERS/$f"
    echo -e "  ${GREEN}✓${NC} $f → $HELPERS/"
done

cat > "$BIN_DIR/forge" <<'EOF'
#!/usr/bin/env bash
cmd="${1:-help}"; shift || true
case "$cmd" in
    batch)         bash ~/.claude/helpers/batch.sh "$@" ;;
    cache-metrics) bash ~/.claude/helpers/cache-metrics.sh "$@" ;;
    distill)       bash ~/.claude/helpers/distill.sh "$@" ;;
    help|*)
        echo "forge <command>"
        echo "  batch plan|run|status|cleanup"
        echo "  cache-metrics [--last-n N] [--project NAME]"
        echo "  distill run|show|compare"
        ;;
esac
EOF
chmod +x "$BIN_DIR/forge"
echo -e "  ${GREEN}✓${NC} CLI installed: $BIN_DIR/forge"

# Smoke test
echo
echo -e "${BLUE}▶ Smoke test${NC}"
bash "$HELPERS/cache-metrics.sh" --last-n 50 2>&1 | head -5 || echo "  (no cache data yet — run some claude sessions first)"

echo
echo -e "${GREEN}✅ Forge installed.${NC}"
echo "   Try:   forge cache-metrics"
echo "          forge batch plan examples/tasks.md"
