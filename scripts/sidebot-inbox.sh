#!/usr/bin/env bash
set -euo pipefail

# sidebot-inbox.sh (robust handoff detector)
#
# Emits a handoff context block when SideBot (assistant) spoke last in the SideBot session log.
# This implementation intentionally avoids JSON parsing because the session JSONL may contain
# literal newlines inside text fields, which breaks strict JSON parsing.

ACER_SSH_TARGET=${ACER_SSH_TARGET:-"aandr@10.0.0.158"}
SIDEBOT_SESSION_FILE_WIN=${SIDEBOT_SESSION_FILE_WIN:-"C:\\Users\\aandr\\.clawdbot\\agents\\main\\sessions\\81ab4506-14ce-4569-be35-4b094be72f1c.jsonl"}

STATE_DIR=${SIDEBOT_WATCH_STATE_DIR:-"/home/greatcreations/clawd/.sidebot-watch"}
STATE_FILE="$STATE_DIR/unanswered_state"
ARCHIVE_FILE=${SIDEBOT_INBOX_ARCHIVE_FILE:-"$STATE_DIR/last48h.log"}

TAIL_LINES=${SIDEBOT_INBOX_TAIL_LINES:-400}
CONTEXT_LINES=${SIDEBOT_INBOX_CONTEXT_LINES:-80}

mkdir -p "$STATE_DIR"

# Fetch last N lines from Acer.
# Check if host is reachable first to avoid long SSH timeouts and noisy failures.
if ! ping -c 1 -W 2 10.0.0.15 > /dev/null 2>&1; then
  # Optional: Log to archive that host was down, but don't trigger handoff.
  exit 0
fi

RAW=$(
  ssh \
    -o BatchMode=yes \
    -o ConnectTimeout=5 \
    -o ServerAliveInterval=5 \
    -o ServerAliveCountMax=1 \
    "$ACER_SSH_TARGET" \
    "cmd /c powershell -NoProfile -Command \"Get-Content -LiteralPath \\\"$SIDEBOT_SESSION_FILE_WIN\\\" -Tail $TAIL_LINES\"" \
  | tr -d '\r' \
  || true
)

[[ -z "${RAW:-}" ]] && exit 0

# Determine last speaker by scanning backwards for a role marker on any line.
last_role=$(printf '%s\n' "$RAW" | tac | grep -m1 -oE '"role":"(assistant|user)"' | head -n 1 | sed -E 's/.*"role":"(assistant|user)".*/\1/' || true)

# Only hand off when assistant spoke last.
[[ "$last_role" != "assistant" ]] && exit 0

# Find the most recent assistant message id (best-effort: same line as role, otherwise nearest id above).
last_assistant_line=$(printf '%s\n' "$RAW" | tac | grep -m1 -n '"role":"assistant"' || true)
# last_assistant_line format: <lineNo>:<content>
line_no_from_bottom=${last_assistant_line%%:*}
line_content=${last_assistant_line#*:}

last_id=$(printf '%s\n' "$line_content" | sed -n 's/.*"id":"\([^"]\+\)".*/\1/p' | head -n 1)
if [[ -z "${last_id:-}" ]]; then
  # fallback: search within a small window near that line
  last_id=$(printf '%s\n' "$RAW" | tac | head -n $((line_no_from_bottom+5)) | grep -m1 -oE '"id":"[^"]+"' | head -n 1 | sed -E 's/"id":"([^"]+)"/\1/' || true)
fi

# Dedup using state file.
last_seen_id=""
if [[ -f "$STATE_FILE" ]]; then
  last_seen_id=$(cat "$STATE_FILE" 2>/dev/null || true)
fi

if [[ -n "${last_id:-}" ]] && [[ "$last_id" == "$last_seen_id" ]]; then
  exit 0
fi

if [[ -n "${last_id:-}" ]]; then
  echo -n "$last_id" > "$STATE_FILE"
else
  # If we couldn't extract an id, still write a marker hash to prevent loops.
  printf '%s' "$line_content" | sha256sum | awk '{print $1}' > "$STATE_FILE" 2>/dev/null || true
fi

ctx=$(printf '%s\n' "$RAW" | tail -n "$CONTEXT_LINES")

out=$'SIDEBOT_UNANSWERED_ASSISTANT\n'
out+="$ctx"

# Append to 48h archive and prune by timestamp markers.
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
