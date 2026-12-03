=== TERMX-MCP HOST-HEADER FIX (one command on the phone) ===
The /mcp endpoint rejects the CF tunnel Host. The /health endpoint works,
proving tunnel+token are PERFECT — only the server's allowed-hosts config
needs widening. On the phone run:

  nano /data/data/com.termux/files/usr/var/lib/termux-mcp/config.yaml
  # find the server section; add/change:
  #   server:
  #     bind: 0.0.0.0          (optional)
  #     allowed_hosts: ["127.0.0.1:3000", "stockings-singer-clean-chevy.trycloudflare.com", ".trycloudflare.com"]
  # save, then:
  sv restart termux-mcp

Alternative if config key differs:
  grep -rn "host" /data/data/com.termux/files/usr/var/lib/termux-mcp/config.yaml
  # or set env: export TERMUX_MCP_ALLOWED_HOSTS=".trycloudflare.com"
  sv restart termux-mcp

After restart I re-test /mcp immediately and begin remote tool calls.
