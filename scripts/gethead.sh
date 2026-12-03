#!/bin/bash
TOKEN=${MCPTOK}
URL=http://127.0.0.1:3000/mcp
SES=$(curl -s -D - -o /dev/null -X POST "$URL" \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"v","version":"1"}}}' \
  | grep -i '^mcp-session-id:' | tr -d '\r' | cut -d' ' -f2)
curl -s -X POST "$URL" -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" -H "Mcp-Session-Id: $SES" \
  -d '{"jsonrpc":"2.0","method":"notifications/initialized"}' >/dev/null
curl -s -X POST "$URL" -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" -H "Mcp-Session-Id: $SES" \
  -d '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' \
  | python -c 'import sys,json;d=sys.stdin.read();i=d.find("{");
data=json.loads(d[i:]) if i>=0 else {};
tools=[t["name"] for t in data.get("result",{}).get("tools",[])];
print("TOOLCOUNT:",len(tools));
print("NAMES:");[print(" -",n) for n in tools]' 2>/dev/null || echo PARSE_FAIL
