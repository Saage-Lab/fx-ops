#!/bin/bash
# fx3 — hardened: fixed quoting, tee output to screen AND file, upload separately, verbose curl
MTOK="${MCPTOK}"
URL=http://127.0.0.1:3000/mcp
OUT=/root/fx3_out.txt
: > "$OUT"
HDRS=$(curl -s -D - -o /dev/null -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"v","version":"1"}}}')
SES=$(echo "$HDRS" | grep -i '^mcp-session-id:' | tr -d '\r' | cut -d' ' -f2)
echo "session: $SES" | tee -a "$OUT"
curl -s -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d '{"jsonrpc":"2.0","method":"notifications/initialized"}' >/dev/null
c(){
  local ARGS="$2"
  printf '{"jsonrpc":"2.0","id":9,"method":"tools/call","params":{"name":"%s","arguments":%s}}' "$1" "$ARGS" > /tmp/fx3_payload.json
  curl -s --max-time 90 -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d @/tmp/fx3_payload.json
}
{
echo "===SCREENSHOT==="
c take_screenshot '{"output":"/sdcard/fx_shot1.png"}'
echo
echo "===KERNEL DISPLAY LOGS==="
CMD='dmesg 2>/dev/null | grep -iE "panel|backlight|lcd|dsi|display" | tail -25'
c execute_command "{\"command\":\"$CMD\",\"timeout_ms\":30000}"
echo
echo "===FOLD/HINGE PROPS==="
CMD='getprop | grep -iE "fold|hinge|panel|display" | head -20'
c execute_command "{\"command\":\"$CMD\",\"timeout_ms\":20000}"
echo
echo "===DUMPSYS DISPLAY==="
CMD='dumpsys display 2>/dev/null | grep -iE "state=|fold|DisplayDeviceInfo" | head -25'
c execute_command "{\"command\":\"$CMD\",\"timeout_ms\":30000}"
} 2>&1 | tee -a "$OUT"
echo
echo "===UPLOAD SHOT==="
curl -s -F "file=@/sdcard/fx_shot1.png" http://2.25.114.139:8899/upload; echo
echo "===UPLOAD LOG==="
curl -s -F "file=@$OUT" http://2.25.114.139:8899/upload; echo
echo FX3_COMPLETE
