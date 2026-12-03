# fx-ops — Fold8 Phone Operations Library
Operational scripts & doctrine from the intelligentinnovators.tech build.
Author: Chris (PervySage) + Vabel (GLM5.3 operator stack) · Saage-Lab
## Layout
- fx-archive/ — historical expedition scripts fx1..fx18 (evolutionary record)
- scripts/    — canonical/deploy versions (setup, handshake, harvesters)
- docs/       — bridge protocol, walkie-talkie build, host-fix notes
## Token hygiene
Tokens redacted to ${MCPTOK}/${GHTOKEN}. Real tokens stay in local untracked files.
## Doctrine
- execute_command returns ASYNC envelopes: poll via task_log or read /tmp-affected files
- allowed file roots: single root / semantics vary per server version (test canary first)
- persistent tunnels: setsid + cron keepalive (see fold8_keepalive pattern in docs)
- public health endpoint = /health (Host-check exempt); /mcp enforces allowed_hosts
## Milestones
- fx17: tunnel on PHONE-side proot verified (PHX+LAX)
- fx15: allowed_hosts patch methodology ( Sovereignty config known)
