#!/usr/bin/env bash
set -euo pipefail

service_name="clawdbot-gateway.service"

log() {
  printf '%s %s\n' "[$(date -u +%Y-%m-%dT%H:%M:%SZ)]" "$*"
}

if systemctl --user is-active --quiet "$service_name"; then
  log "Gateway service is already running."
else
  log "Gateway service is not running; starting it now."
  systemctl --user daemon-reload >/dev/null 2>&1 || true
  systemctl --user start "$service_name"
fi

log "Gateway status (latest):"
clawdbot status
