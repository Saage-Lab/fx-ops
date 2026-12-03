#!/bin/bash
# fx4 — final polish: allowed-root paths (roots=[/] so use plain absolute /fx_shot1.png),
# json payloads as heredoc FILES (bulletproof quoting), screenshot→/ then upload via box curl.
MTOK="${MCPTOK}"
URL=http://127.0.0.1:3000/mcp
OUT=/root/fx4_out.txt
: > "$OUT"

HDRS=$(curl -s -D - -o /dev/null -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"v","version":"1"}}}')
SES=$(echo "$HDRS" | grep -i '^mcp-session-id:' | tr -d '\r' | cut -d' ' -f2)
echo "session: $SES" | tee -a "$OUT"
curl -s -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d '{"jsonrpc":"2.0","method":"notifications/initialized"}' >/dev/null

# generic caller: builds payload file from tool + a JSON file for args
call_tool(){ # $1=tool $2=args-file
  printf '{"jsonrpc":"2.0","id":9,"method":"tools/call","params":{"name":"%s","arguments":' "$1" > /tmp/p.json
  cat "$2" >> /tmp/p.json
  echo '}}' >> /tmp/p.json
  curl -s --max-time 90 -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d @/tmp/p.json
}

echo '{"output":"/fx_shot1.png"}' > /tmp/a1.json
echo '{"command":"dmesg 2>/dev/null | grep -iE \"panel|backlight|lcd|dsi|display\" | tail -25","timeout_ms":30000}' > /tmp/a2.json
echo '{"command":"getprop | grep -iE \"fold|hinge|panel|display\" | head -20","timeout_ms":20000}' > /tmp/a3.json
echo '{"command":"dumpsys display 2>/dev/null | grep -iE \"state=|fold|DisplayDeviceInfo\" | head -25","timeout_ms":30000}' > /tmp/a4.json

{
echo "===SCREENSHOT==="
call_tool take_screenshot /tmp/a1.json; echo
echo "===KERNEL DISPLAY LOGS==="
call_tool execute_command /tmp/a2.json; echo
echo "===FOLD PROPS==="
call_tool execute_command /tmp/a3.json; echo
echo "===DUMPSYS DISPLAY==="
call_tool execute_command /tmp/a4.json; echo
} 2>&1 | tee -a "$OUT"

echo "===DOWNLOAD SHOT HOME==="
# scp-like: phone-side file → box via base64 through task_log is messy; box reads phone files? termux-mcp roots=[/] => read_file tool can serve the png to box directly:
echo '{"path":"/fx_shot1.png"}' > /tmp/a5.json
call_tool read_file /tmp/a5.json > /tmp/shot_b64.json 2>&1
python3 - <<'PYEOF' 2>/dev/null || echo "(no python3 on box — raw b64 kept)"
import json,base64,re
d=open('/tmp/shot_b64.json').read()
m=re.search(r'"text"\s*:\s*"([^"]+)"',d)
if m:
    # data or base64
    s=m.group(1)
    if s.startswith('data:'):
        s=s.split(',',1)[1]
    open('/root/fx_shot1_b64.txt','w').write(s)
    print('shot b64 extracted', len(s))
else:
    print('no text field')
PYEOF

echo "===UPLOAD EVERYTHING==="
curl -s -F "file=@$OUT" http://2.25.114.139:8899/upload; echo
[ -f /root/fx_shot1_b64.txt ] && curl -s -F "file=@/root/fx_shot1_b64.txt" http://2.25.114.139:8899/upload && echo
[ -f /tmp/shot_b64.json ] && curl -s -F "file=@/tmp/shot_b64.json" http://2.25.114.139:8899/upload && echo
echo FX4_COMPLETE
