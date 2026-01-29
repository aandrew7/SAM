#!/usr/bin/env bash
set -euo pipefail

# sidebot-inbox.sh
#
# Purpose:
# - Detect if SideBot (assistant) spoke last in the SideBot session log.
# - If so, emit a small context window (last N messages) so an agent turn can
#   generate a response and send it.
# - Uses a local state file so we don't re-process the same assistant message.
#
# Output:
# - Empty (exit 0) if there is nothing new/unanswered.
# - Otherwise prints a block:
#     SIDEBOT_UNANSWERED_ASSISTANT
#     <recent conversation window>

ACER_SSH_TARGET=${ACER_SSH_TARGET:-"aandr@10.0.0.15"}
SIDEBOT_SESSION_FILE_WIN=${SIDEBOT_SESSION_FILE_WIN:-"C:\\Users\\aandr\\.clawdbot\\agents\\main\\sessions\\803e5e1f-4864-4faf-8371-b4868a38a11e.jsonl"}

STATE_DIR=${SIDEBOT_WATCH_STATE_DIR:-"/home/greatcreations/clawd/.sidebot-watch"}
STATE_FILE="$STATE_DIR/unanswered_state"
ARCHIVE_FILE=${SIDEBOT_INBOX_ARCHIVE_FILE:-"$STATE_DIR/last48h.log"}

TAIL_LINES=${SIDEBOT_INBOX_TAIL_LINES:-600}
WINDOW=${SIDEBOT_INBOX_WINDOW:-12}

mkdir -p "$STATE_DIR"

WIN_PATH_ESC=${SIDEBOT_SESSION_FILE_WIN//\/\\}
RAW=$(
  ssh \
    -o BatchMode=yes \
    -o ConnectTimeout=5 \
    -o ServerAliveInterval=5 \
    -o ServerAliveCountMax=1 \
    "$ACER_SSH_TARGET" \
    "cmd /c powershell -NoProfile -Command \"Get-Content -LiteralPath \\\"$WIN_PATH_ESC\\\" -Tail $TAIL_LINES\"" \
  | tr -d '\r' \
  || true
)

if [[ -z "$RAW" ]]; then
  exit 0
fi

LAST_SEEN_ID=""
if [[ -f "$STATE_FILE" ]]; then
  LAST_SEEN_ID=$(cat "$STATE_FILE" 2>/dev/null || true)
fi

python3 - "$LAST_SEEN_ID" "$WINDOW" <<'PY'
import json,sys
last_seen_id = (sys.argv[1] if len(sys.argv) > 1 else '').strip()
window_n = int(sys.argv[2] if len(sys.argv) > 2 else '12')

raw=sys.stdin.read().splitlines()
msgs=[]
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
    mid=obj.get('id')
    ts=obj.get('timestamp')
    m=obj.get('message') or {}
    role=m.get('role')
    if role not in ('user','assistant'):
        continue
    parts=[]
    for c in (m.get('content') or []):
        if isinstance(c,dict) and c.get('type')=='text' and c.get('text'):
            parts.append(c['text'])
    if not parts:
        continue
    text='\n'.join(parts).strip()
    if not text:
        continue
    msgs.append({'id':mid,'ts':ts,'role':role,'text':text})

if not msgs:
    sys.exit(0)

last=msgs[-1]
# Only consider it "unanswered" if the last message is from SideBot (assistant).
if last['role']!='assistant':
    sys.exit(0)

# If we've already processed this exact assistant message id, do nothing.
if last_seen_id and last.get('id')==last_seen_id:
    sys.exit(0)

window=msgs[-window_n:]

print('SIDEBOT_UNANSWERED_ASSISTANT')
for m in window:
    print(f"[{m['ts']}] {m['role']}: {m['text']}")

# Emit marker for caller to store
print('SIDEBOT_LAST_ASSISTANT_ID=' + str(last.get('id') or ''))
PY
<<< "$RAW" | {
  out=$(cat)
  [[ -z "$out" ]] && exit 0

  # Extract last assistant id marker and persist it, while printing the rest.
  last_id=$(printf '%s\n' "$out" | sed -n 's/^SIDEBOT_LAST_ASSISTANT_ID=//p' | tail -n 1)
  if [[ -n "$last_id" ]]; then
    echo -n "$last_id" > "$STATE_FILE"
  fi

  # Append ctx (minus marker) to a rolling local archive for SAM to review.
  mkdir -p "$STATE_DIR"
  ts=$(date -Is)
  ctx=$(printf '%s\n' "$out" | grep -v '^SIDEBOT_LAST_ASSISTANT_ID=' || true)
  if [[ -n "$ctx" ]]; then
    {
      echo "===== $ts ====="
      echo "$ctx"
      echo
    } >> "$ARCHIVE_FILE"
    # Retention: drop entries older than 48 hours (by header timestamp).
    # Format is:
    #   ===== 2026-01-29T04:40:12-08:00 =====
    #   <ctx>
    #
    # Keep only blocks whose header timestamp is within the last 48h.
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
            # parse ISO between markers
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
  fi

  # Print everything except the marker line
  printf '%s\n' "$out" | grep -v '^SIDEBOT_LAST_ASSISTANT_ID=' || true
}
