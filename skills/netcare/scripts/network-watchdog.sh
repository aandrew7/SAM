#!/usr/bin/env bash
set -euo pipefail

# Eden Network Watchdog
# Monitors critical paths (SideBot SSH, Gateway Health) and logs anomalies to .learnings/ERRORS.md

ACER_IP="10.0.0.15"
LOG_DIR="/home/greatcreations/clawd/.learnings"
ERROR_FILE="$LOG_DIR/ERRORS.md"

log_error() {
    local area="$1"
    local msg="$2"
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    local err_id="ERR-WATCHDOG-$(date +%Y%m%d-%H%M%S)"
    
    cat <<EOF >> "$ERROR_FILE"

## [$err_id] Watchdog Alert: $area
**Logged**: $timestamp
**Priority**: high
**Status**: pending
**Area**: network

### Summary
$msg

---
EOF
}

echo "Starting Eden Watchdog check..."

# 1. Ping Check
if ! ping -c 2 -W 2 "$ACER_IP" >/dev/null 2>&1; then
    echo "Alert: Acer ($ACER_IP) unreachable."
    log_error "connectivity" "Acer Gateway ($ACER_IP) is not responding to pings. It may be offline or switched to WiFi."
fi

# 2. SSH check
if ! ssh -o BatchMode=yes -o ConnectTimeout=3 aandr@"$ACER_IP" "exit" >/dev/null 2>&1; then
    echo "Alert: SSH to Acer failed."
    log_error "ssh" "SSH connection to aandr@$ACER_IP failed. Check if host is on or if SSH service is running."
fi

# 3. Gateway Token Sync Check
# (Checks local config only)
CONFIG="/home/greatcreations/.clawdbot/clawdbot.json"
AUTH_TOKEN=$(jq -r '.gateway.auth.token' "$CONFIG")
REMOTE_TOKEN=$(jq -r '.gateway.remote.token' "$CONFIG")

if [[ "$AUTH_TOKEN" != "$REMOTE_TOKEN" ]]; then
    echo "Alert: Token mismatch detected."
    log_error "infra" "Gateway token mismatch in clawdbot.json: auth($AUTH_TOKEN) vs remote($REMOTE_TOKEN). Use clawdbot configure to fix."
fi

echo "Watchdog check complete."
