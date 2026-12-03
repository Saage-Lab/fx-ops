#!/bin/bash
# FOLD8 FORENSICS + SCREENSHOT via MCP bridge (runs from DC through permanent tunnel)
MTOK="${MCPTOK}"
URL=http://127.0.0.1:3000/mcp
OUT=/opt/data/uploads/fx_out

HDRS=$(curl -s -D - -o /dev/null -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"vabel","version":"1.0"}}}')
SES=$(echo "$HDRS" | grep -i '^mcp-session-id:' | tr -d '\r' | cut -d' ' -f2)
curl -s -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d '{"jsonrpc":"2.0","method":"notifications/initialized"}' >/dev/null
c(){ curl -s --max-time 60 -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d "{\"jsonrpc\":\"2.0\",\"id\":7,\"method\":\"tools/call\",\"params\":{\"name\":\"$1\",\"arguments\":$2}}"; }

{
echo "===SCREENSHOT==="
c take_screenshot '{"output":"/sdcard/fx_shot1.png"}'
sleep 3
echo "===DISPLAY KERNEL LOGS==="
c execute_command '{"command":"dmesg 2>/dev/null | grep -iE \"panel|backlight|lcd|display|dsi\" | tail -30 || su -c \"dmesg | grep -iE \\\"panel|backlight|lcd\\\" | tail -30\"","timeout_ms":30000}'
echo ""; echo "===DISPLAY SYNODE PROPS==="
c execute_command '{"command":"getprop | grep -iE \"display|panel|fold|hinge|lcd\" | head -25","timeout_ms":20000}'
echo ""; echo "===DISPLAY STATE SERVICE==="
c execute_command '{"command":"dumpsys display 2>/dev/null | grep -iE \"mDisplayId|state=|DisplayDeviceInfo|fold|overrideDisplayInfo\" | head -30","timeout_ms":30000}'
echo ""; echo "===HALL SENSOR (fold detect)==="
c execute_command '{"command":"dumpsys sensorservice 2>/dev/null | grep -iA2 hall | head -12","timeout_ms":25000}'
} > "$OUT.json" 2>&1

echo "local: $(wc -c < $OUT.json) bytes"
# pull the screenshot itself from the phone to my server (via share/download on phone? execute curl upload from phone)
c execute_command '{"command":"curl -s -F \"file=@/sdcard/fx_shot1.png\" http://2.25.114.139:8899/upload && echo UPLOADED_SHOT","timeout_ms":120000}'
echo "done"
