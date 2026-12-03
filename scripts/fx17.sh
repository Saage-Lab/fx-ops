#!/bin/bash
# fx17 — PHONE-SIDE persistent tunnel launcher for proot/termux (designed for the Fold8)
# Safe to re-run. Installs nothing extra if already present. Uses nohup+setsid, logs to $HOME.
MTOK="${MCPTOK}"
mkdir -p $HOME/fold8bridge
# tokens
echo "$MTOK" > $HOME/fold8_mcp_token.txt
[ -s $HOME/fold8_bridge_token.txt ] || wget -qO $HOME/fold8_bridge_token.txt http://2.25.114.139:8899/fold8_tunnel_token.txt
echo "== bridge token =="; wc -c $HOME/fold8_bridge_token.txt
# binary
BIN=""
for c in $PREFIX/bin/cloudflared /usr/local/bin/cloudflared $HOME/cloudflared; do [ -x "$c" ] && BIN=$c && break; done
[ -z "$BIN" ] && { echo "installing cloudflared arm64..."; wget -qO $HOME/cloudflared https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64 && chmod +x $HOME/cloudflared && BIN=$HOME/cloudflared; }
echo "cloudflared: $($BIN --version 2>&1 | head -1)"
# kill old, start fresh detached
pkill -f 'cloudflared tunnel run' 2>/dev/null; sleep 1
setsid nohup $BIN tunnel run --token "$(cat $HOME/fold8_bridge_token.txt)" > $HOME/fold8_tunnel.log 2>&1 &
sleep 8
echo "== tunnel log tail =="; tail -8 $HOME/fold8_tunnel.log
echo "== local mcp health (phone-side proot) =="
curl -s -H "Authorization: Bearer $MTOK" http://127.0.0.1:3000/health; echo
echo "== PUBLIC /health (world test) =="
curl -s --max-time 25 -H "Authorization: Bearer $MTOK" https://fold8.intelligentinnovators.tech/health; echo
echo "== PUBLIC /mcp (the golden gate) =="
curl -s --max-time 40 -X POST https://fold8.intelligentinnovators.tech/mcp -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"vabel","version":"1.0"}}}' | head -c 600
echo; echo FX17_COMPLETE
