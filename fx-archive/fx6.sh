#!/bin/bash
# fx6 — gentler probes: no 2>/dev/null swallowing, simpler grep chains, plus SurfaceFlinger
MTOK="${MCPTOK}"
URL=http://127.0.0.1:3000/mcp
OUT=/root/fx6_out.txt
: > "$OUT"

HDRS=$(curl -s -D - -o /dev/null -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"v","version":"1"}}}')
SES=$(echo "$HDRS" | grep -i '^mcp-session-id:' | tr -d '\r' | cut -d' ' -f2)
curl -s -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d '{"jsonrpc":"2.0","method":"notifications/initialized"}' >/dev/null

# heredoc-json payloads to files (bulletproof)
cat > /tmp/b1.json <<'J1'
{"command":"getenforce; id; dmesg | tail -200 | grep -iE 'panel|backlight|lcd|dsi'","timeout_ms":30000}
J1
cat > /tmp/b2.json <<'J2'
{"command":"dumpsys display","timeout_ms":60000}
J2
cat > /tmp/b3.json <<'J3'
{"command":"dumpsys SurfaceFlinger | head -60","timeout_ms":45000}
J3
cat > /tmp/b4.json <<'J4'
{"command":"logcat -d -t 300 | grep -iE 'DisplayManagerService|LocalDisplayAdapter|fold|panel' | tail -40","timeout_ms":45000}
J4

xc(){ printf '{"jsonrpc":"2.0","id":9,"method":"tools/call","params":{"name":"execute_command","arguments":' > /tmp/fx6_p.json; cat "$1" >> /tmp/fx6_p.json; echo '}}' >> /tmp/fx6_p.json; curl -s --max-time 90 -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d @/tmp/fx6_p.json; }

{
echo "===B1 ENV+dmesg-panel==="
xc /tmp/b1.json; echo
sleep 8
echo "===B1b dmesg log tail==="
c1=$(echo '{"id":"LAST","tail_bytes":6000}')
echo '{"id":"LASTB1"}'
echo "===B2 FULL DUMPSYS DISPLAY==="
xc /tmp/b2.json; echo
sleep 10
echo "===B3 SURFACEFLINGER==="
xc /tmp/b3.json; echo
sleep 8
echo "===B4 LOGCAT DISPLAY==="
xc /tmp/b4.json; echo
} 2>&1 | tee -a "$OUT"

echo "===UPLOAD==="
curl -s -F "file=@$OUT" http://2.25.114.139:8899/upload; echo
echo FX6_COMPLETE
