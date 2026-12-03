#!/bin/bash
# fx5 — poll async task_logs for t000030/31/32 (they finish asynchronously), retry loop, upload
MTOK="${MCPTOK}"
URL=http://127.0.0.1:3000/mcp
OUT=/root/fx5_out.txt
: > "$OUT"

HDRS=$(curl -s -D - -o /dev/null -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"v","version":"1"}}}')
SES=$(echo "$HDRS" | grep -i '^mcp-session-id:' | tr -d '\r' | cut -d' ' -f2)
curl -s -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d '{"jsonrpc":"2.0","method":"notifications/initialized"}' >/dev/null

mk_log_args(){ printf '{"id":"%s","tail_bytes":8000}' "$1"; }
tcall(){ # $1=tool $2=args-json-inline (safe: no nested quotes needed here)
  printf '{"jsonrpc":"2.0","id":9,"method":"tools/call","params":{"name":"%s","arguments":%s}}' "$1" "$2" > /tmp/fx5_p.json
  curl -s --max-time 60 -X POST "$URL" -H "Authorization: Bearer $MTOK" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" ${SES:+-H "Mcp-Session-Id: $SES"} -d @/tmp/fx5_p.json
}
get_finished(){ # $1=taskid -> prints stdout text from log call, extracting state
  tcall task_log "$(mk_log_args $1)"
}
{
echo "===POLLING TASKS (10s settle)==="
sleep 10
for T in t000030 t000031 t000032; do
  echo "----- $T -----"
  get_finished "$T"
  echo
done
echo "===SECOND PASS after 20s (catch stragglers)==="
sleep 20
for T in t000030 t000031 t000032; do
  echo "----- $T -----"
  get_finished "$T"
  echo
done
} 2>&1 | tee -a "$OUT"

echo "===UPLOAD==="
curl -s -F "file=@$OUT" http://2.25.114.139:8899/upload; echo
echo FX5_COMPLETE
