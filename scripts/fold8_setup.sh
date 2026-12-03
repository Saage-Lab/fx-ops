#!/bin/bash
# fold8_setup.sh — one-shot kit for either machine (root box OR Fold8/termux)
# Installs cloudflared if missing, saves tokens, runs tunnel in background, self-tests.
set -e
echo "== fold8 bridge setup =="
mkdir -p /etc/cloudflared 2>/dev/null || mkdir -p $HOME/.cloudflared

# 1. tokens
echo "${MCPTOK}" > /root/fold8_mcp_token.txt 2>/dev/null || echo "${MCPTOK}" > $HOME/fold8_mcp_token.txt
TTOK_FILE=$( [ -w /root ] && echo /root/fold8_tunnel_token.txt || echo $HOME/fold8_tunnel_token.txt )

# fetch sealed tunnel token from Vabel's server
wget -qO "$TTOK_FILE" http://2.25.114.139:8899/fold8_tunnel_token.txt
echo "tokens saved: $TTOK_FILE (+ mcp token)"

# 2. cloudflared binary
BIN=""
for c in /usr/local/bin/cloudflared /usr/bin/cloudflared $PREFIX/bin/cloudflared; do
  [ -x "$c" ] && BIN=$c && break
done
if [ -z "$BIN" ]; then
  ARCH=$(uname -m)
  case "$ARCH" in
    aarch64|arm64) CFURL=https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64 ;;
    *)             CFURL=https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 ;;
  esac
  DEST=$([ -w /usr/local/bin ] && echo /usr/local/bin/cloudflared || echo $HOME/cloudflared)
  wget -qO "$DEST" $CFURL && chmod +x "$DEST"
  BIN=$DEST
fi
echo "cloudflared: $($BIN --version 2>&1 | head -1)"

# 3. verify local MCP server is reachable & authenticated
MTOK=$(cat /root/fold8_mcp_token.txt 2>/dev/null || cat $HOME/fold8_mcp_token.txt)
echo "== local MCP health =="
curl -s -H "Authorization: Bearer $MTOK" http://127.0.0.1:3000/health || echo "(server not running on THIS box? start it: termux-mcp &)"

# 4. launch tunnel detached
nohup "$BIN" tunnel run --token "$(cat $TTOK_FILE)" > $HOME/fold8_tunnel.log 2>&1 &
sleep 5
echo "== tunnel log tail =="
tail -5 $HOME/fold8_tunnel.log
echo
echo "== PUBLIC TEST (from this machine) =="
curl -s --max-time 20 "https://fold8.intelligentinnovators.tech/health" -H "Authorization: Bearer $MTOK" || echo "(public route may need ~30s for edge propagation; retest shortly)"
echo
echo "SETUP COMPLETE — tunnel persists while machine runs. Re-run this script after reboot."
