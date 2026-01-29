#!/usr/bin/env bash
set -euo pipefail

# sidebot-inbox.sh (handoff detector)
#
# This script is used by the SideBotHandoff cron job.
# It should emit context ONLY when SideBot produced something new that needs SAM.
#
# Implementation note:
# - We delegate detection to the proven scripts/sidebot-watch.sh logic (stateful).
# - When sidebot-watch.sh emits something, we treat that as the handoff context.
# - We also append each handoff context to a local rolling 48h archive.

STATE_DIR=${SIDEBOT_WATCH_STATE_DIR:-"/home/greatcreations/clawd/.sidebot-watch"}
ARCHIVE_FILE=${SIDEBOT_INBOX_ARCHIVE_FILE:-"$STATE_DIR/last48h.log"}

mkdir -p "$STATE_DIR"

ctx=$(bash "$(dirname "$0")/sidebot-watch.sh" || true)

# If nothing new, emit nothing.
if [[ -z "${ctx:-}" ]]; then
  exit 0
fi

# Normalize: sidebot-watch.sh already emits a header + relevant lines.
# Wrap it into our expected marker so the cron prompt can key off it.
out=$'SIDEBOT_UNANSWERED_ASSISTANT\n'
out+="$ctx"

# Append to rolling archive with strict 48h pruning.
ts=$(date -Is)
{
  echo "===== $ts ====="
  echo "$out"
  echo
} >> "$ARCHIVE_FILE"

python3 - "$ARCHIVE_FILE" <<'PY'
import sys
from datetime import datetime, timedelta, timezone

path=sys.argv[1]
cutoff=datetime.now(timezone.utc)-timedelta(hours=48)

out=[]
cur=[]
cur_ts=None

def flush():
    global cur,cur_ts
    if not cur:
        return
    if cur_ts is None or cur_ts >= cutoff:
        out.extend(cur)
    cur=[]
    cur_ts=None

with open(path,'r',encoding='utf-8',errors='ignore') as f:
    for line in f:
        if line.startswith('===== ') and line.rstrip().endswith(' ====='):
            flush()
            s=line.strip()[6:-6].strip()
            try:
                dt=datetime.fromisoformat(s)
                if dt.tzinfo is None:
                    dt=dt.replace(tzinfo=timezone.utc)
                cur_ts=dt.astimezone(timezone.utc)
            except Exception:
                cur_ts=None
            cur=[line]
        else:
            cur.append(line)
flush()

with open(path+'.tmp','w',encoding='utf-8') as f:
    f.writelines(out)
PY
mv -f "$ARCHIVE_FILE.tmp" "$ARCHIVE_FILE" 2>/dev/null || true

printf '%s\n' "$out"
