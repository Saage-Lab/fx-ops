#!/bin/bash
# MCP handshake + tools/list — streamable HTTP with session capture
TOKEN=${MCPTOK}
URL=http://127.0.0.1:3000/mcp

echo "== 1. initialize =="
HDRS=$(curl -s -D - -o /tmp/init_body.txt -X POST "$URL" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"vabel","version":"1.0"}}}')
echo "$HDRS" | head -20
SESSION=$(echo "$HDRS" | grep -i '^mcp-session-id:' | tr -d '\r' | cut -d' ' -f2)
INITED_HEADER=$(echo "$HDRS" | grep -i 'mcp-session-id' | head -1)
echo "captured session id: [$SESSION]"
echo "-- init body:"
cat /tmp/init_body.txt; echo

echo "== 2. initialized notification =="
curl -s -X POST "$URL" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  ${SESSION:+-H "Mcp-Session-Id: $SESSION"} \
  -d '{"jsonrpc":"2.0","method":"notifications/initialized"}'
echo

echo "== 3. tools/list =="
curl -s -X POST "$URL" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  ${SESSION:+-H "Mcp-Session-Id: $SESSION"} \
  -d '{"jsonrpc":"2.0","id":2,"method":"tools/list"}'
echo
