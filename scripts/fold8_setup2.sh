#!/bin/bash
LOG=/root/fold8_setup_log.txt
exec > >(tee -a "$LOG") 2>&1
date; uname -a; id
# tokens
MTOK="${MCPTOK}"
echo "$MTOK" > /root/fold8_mcp_token.txt
wget -qO /root/fold8_tunnel_token.txt http://2.25.114.139:8899/fold8_tunnel_token.txt || { echo WGET_FAILED; curl -s -o /root/fold8_tunnel_token.txt http://2.25.114.139:8899/fold8_tunnel_token.txt; }
ls -la /root/fold8_tunnel_token.txt; wc -c /root/fold8_tunnel_token.txt
# binary
if [ ! -x /usr/local/bin/cloudflared ]; then
  ARCH=$(uname -m)
  [ "$ARCH" = "aarch64" ] && CFURL=https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64 || CFURL=https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64
  echo "fetching cloudflared $ARCH ..."
  wget -qO /usr/local/bin/cloudflared "$CFURL" && chmod +x /usr/local/bin/cloudflared
fi
/usr/local/bin/cloudflared --version
# local health with token
echo "== local mcp health =="
curl -s -H "Authorization: Bearer $MTOK" http://127.0.0.1:3000/health; echo
# tunnel foreground for 20s to capture registration lines:
echo "== launching tunnel 20s probe =="
timeout 20 /usr/local/bin/cloudflared tunnel run --token "$(cat /root/fold8_tunnel_token.txt)" 2>&1 | tail -25
echo "== POST-PROBE public test =="
curl -s --max-time 20 -H "Authorization: Bearer $MTOK" https://fold8.intelligentinnovators.tech/health; echo
echo "== uploading THIS LOG HOME =="
curl -s -F "file=@$LOG" http://2.25.114.139:8899/upload; echo
echo DONE
