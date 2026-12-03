#!/bin/bash
# fx16 — RESTART + PERSISTENCE in one blow: revive tunnel, install as boot-surviving
# systemd/rsunit-style service where possible, AND make root's cronalive restart loop.
LOG=/root/fx16.log
exec > >(tee -a "$LOG") 2>&1
date
# 1. is daemon alive?
PG=$(pgrep -f 'cloudflared tunnel run' | head -1)
echo "existing daemon pid: ${PG:-none}"
[ -n "$PG" ] && kill $PG && sleep 2
# 2. ensure binary+token
[ -x /usr/local/bin/cloudflared ] || { wget -qO /usr/local/bin/cloudflared https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64; chmod +x /usr/local/bin/cloudflared; }
[ -s /root/fold8_tunnel_token.txt ] || wget -qO /root/fold8_tunnel_token.txt http://2.25.114.139:8899/fold8_tunnel_token.txt
# 3. detached start with setsid so parent-shell exit cant reap it
setsid /usr/local/bin/cloudflared tunnel run --token "$(cat /root/fold8_tunnel_token.txt)" </dev/null >>/root/fold8_daemon.log 2>&1 &
sleep 8
pgrep -f 'cloudflared tunnel run' | head -1 && echo "daemon alive"
# 4. persistence: cron @reboot + watcher every 5 min
cat > /root/fold8_keepalive.sh <<'KE'
#!/bin/bash
pgrep -f 'cloudflared tunnel run' >/dev/null || { date >> /root/fold8_daemon.log; setsid /usr/local/bin/cloudflared tunnel run --token "$(cat /root/fold8_tunnel_token.txt)" </dev/null >>/root/fold8_daemon.log 2>&1 & }
KE
chmod +x /root/fold8_keepalive.sh
( crontab -l 2>/dev/null | grep -v fold8_keepalive; echo "*/5 * * * * /root/fold8_keepalive.sh"; echo "@reboot /root/fold8_keepalive.sh" ) | crontab -
echo "cron installed:"; crontab -l | grep fold8
# 5. verify end-to-end
MTOK="${MCPTOK}"
sleep 5
echo "== local /health =="
curl -s -H "Authorization: Bearer $MTOK" http://127.0.0.1:3000/health; echo
echo "== PUBLIC /health =="
curl -s --max-time 30 -H "Authorization: Bearer $MTOK" https://fold8.intelligentinnovators.tech/health; echo
echo "== PUBLIC /mcp initialize =="
curl -s --max-time 40 -X POST https://fold8.intelligentinnovators.tech/mcp -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"vabel","version":"1.0"}}}' | head -c 500
echo; echo "== upload log =="
curl -s -F "file=@$LOG" http://2.25.114.139:8899/upload; echo
echo FX16_COMPLETE
