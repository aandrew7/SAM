#!/usr/bin/env bash
set -euo pipefail

LOGFILE="/home/greatcreations/clawd/housekeeping.log"
TIMESTAMP="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
ENTRY="---- $TIMESTAMP UTC ----"

{ 
  echo "$ENTRY"
  echo "Host: $(hostname)"
  echo "Gateway status (brief):"
  clawdbot gateway status | head -n 20
  echo "Node status (brief):"
  clawdbot node status | head -n 20
  echo "Disk usage (/):"
  df -h /
  echo "Git status overview:"
  git -C /home/greatcreations/clawd status -sb
  echo
} >> "$LOGFILE"
