#!/bin/bash
# fx19 — DEVICE REVIVAL RITUAL: any fresh device becomes phone-ops capable
# Usage: wget -qO- https://raw.githubusercontent.com/Saage-Lab/fx-ops/main/scripts/fx19_bootstrap.sh | bash
set -e
echo "== fx19: fx-ops bootstrap =="
ARCH=$(uname -m); case "$ARCH" in aarch64|arm64) CFARCH=linux-arm64;; *) CFARCH=linux-amd64;; esac
echo "arch: $ARCH -> $CFARCH"
# cloudflared
[ -x /usr/local/bin/cloudflared ] || { echo "installing cloudflared..."; sudo wget -qO /usr/local/bin/cloudflared "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-$CFARCH" 2>/dev/null || wget -qO $HOME/cloudflared "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-$CFARCH"; chmod +x $HOME/cloudflared 2>/dev/null; }
# tokens (prompt, not baked)
[ -s $HOME/fold8_mcp_token.txt ] || { read -rp "Paste MCP bearer token: " T; echo "$T" > $HOME/fold8_mcp_token.txt; }
[ -s $HOME/fold8_bridge_token.txt ] || { read -rp "Paste tunnel run token: " T; echo "$T" > $HOME/fold8_bridge_token.txt; }
# health preflight
curl -s -H "Authorization: Bearer $(cat $HOME/fold8_mcp_token.txt)" http://127.0.0.1:3000/health || echo "(termux-mcp not running — start it, then rerun)"
echo "== bootstrap complete. Next: scripts/fold8_daemon.sh for tunnel =="
