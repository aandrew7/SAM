#!/usr/bin/env bash
set -euo pipefail

# Dump SideBot conversation history for review (includes BOTH sides: SAM and SideBot).
# Defaults: last 48 hours, last ~2000 jsonl lines.

ACER_SSH_TARGET=${ACER_SSH_TARGET:-"aandr@10.0.0.15"}
SIDEBOT_SESSION_FILE_WIN=${SIDEBOT_SESSION_FILE_WIN:-"C:\\Users\\aandr\\.clawdbot\\agents\\main\\sessions\\803e5e1f-4864-4faf-8371-b4868a38a11e.jsonl"}

TAIL_LINES=${SIDEBOT_HISTORY_TAIL_LINES:-2000}
HOURS=${SIDEBOT_HISTORY_HOURS:-48}

WIN_PATH_ESC=${SIDEBOT_SESSION_FILE_WIN//\\/\\\\}
RAW=$(
  ssh -o BatchMode=yes "$ACER_SSH_TARGET" \
    "cmd /c powershell -NoProfile -Command \"Get-Content -LiteralPath \\\"$WIN_PATH_ESC\\\" -Tail $TAIL_LINES\"" \
  | tr -d '\r' \
  || true
)

python3 - "$HOURS" <<'PY'
import json,sys
from datetime import datetime, timedelta, timezone

hours=int(sys.argv[1]) if len(sys.argv)>1 else 48
cutoff=datetime.now(timezone.utc)-timedelta(hours=hours)

def parse_ts(ts):
    # ts is like 2026-01-29T04:40:12.035Z
    if not ts:
        return None
    try:
        if ts.endswith('Z'):
            ts=ts[:-1]+'+00:00'
        return datetime.fromisoformat(ts)
    except Exception:
        return None

raw=sys.stdin.read().splitlines()
for line in raw:
    line=line.strip()
    if not line.startswith('{'):
        continue
    try:
        obj=json.loads(line)
    except Exception:
        continue
    if obj.get('type')!='message':
        continue
    msg=obj.get('message') or {}
    role=msg.get('role')
    if role not in ('user','assistant'):
        continue
    ts=parse_ts(obj.get('timestamp'))
    if ts and ts < cutoff:
        continue
    # collect text
    parts=[]
    for c in (msg.get('content') or []):
        if isinstance(c,dict) and c.get('type')=='text' and c.get('text'):
            parts.append(c['text'])
    if not parts:
        continue
    text='\n'.join(parts).strip()
    if not text:
        continue
    out_ts=obj.get('timestamp') or ''
    print(f"[{out_ts}] {role}: {text}\n")
PY
<<< "$RAW"