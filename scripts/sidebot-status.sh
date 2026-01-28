#!/usr/bin/env bash
set -euo pipefail

ACER_SSH_TARGET=${ACER_SSH_TARGET:-"aandr@10.0.0.15"}
LOCAL_PORT=${SIDEBOT_LOCAL_PORT:-18790}

"$(dirname "$0")/sidebot-tunnel.sh" >/dev/null

LINE=$(ssh -o BatchMode=yes "$ACER_SSH_TARGET" \
  "cmd /c findstr /I CLAWDBOT_GATEWAY_TOKEN %USERPROFILE%\\.clawdbot\\gateway.cmd" \
  | tr -d "\r")
TOKEN=${LINE#*=}
TOKEN=$(echo -n "$TOKEN" | tr -d " \n")

clawdbot devices list --url "ws://127.0.0.1:${LOCAL_PORT}" --token "$TOKEN" --json | head -n 80
