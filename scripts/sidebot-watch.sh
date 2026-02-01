#!/usr/bin/env bash
set -euo pipefail

# Poll SideBot's Acer session log for new messages addressed to SAM.
# Designed for use by a cron job. Emits nothing if no new messages.
#
# State is stored locally so we only report new lines.

ACER_SSH_TARGET=${ACER_SSH_TARGET:-"aandr@10.0.0.15"}
SIDEBOT_SESSION_FILE_WIN=${SIDEBOT_SESSION_FILE_WIN:-"C:\\Users\\aandr\\.clawdbot\\agents\\main\\sessions\\803e5e1f-4864-4faf-8371-b4868a38a11e.jsonl"}
STATE_DIR=${SIDEBOT_WATCH_STATE_DIR:-"/home/greatcreations/clawd/.sidebot-watch"}
STATE_FILE="$STATE_DIR/state"
LINES=${SIDEBOT_WATCH_TAIL_LINES:-400}

mkdir -p "$STATE_DIR"

# Fetch last N lines from the session jsonl on Acer.
# Note: we keep it simple/robust by tailing; no fragile byte offsets over SSH.
WIN_PATH_ESC=${SIDEBOT_SESSION_FILE_WIN//\/\\}
RAW=$(
  ssh -o BatchMode=yes "$ACER_SSH_TARGET" \
    "cmd /c powershell -NoProfile -Command \"Get-Content -LiteralPath \\\"$WIN_PATH_ESC\\\" -Tail $LINES\"" \
  | tr -d '\r' \
  || true
)

# Parse jsonl and extract lines relevant to SAM.
# We watch BOTH:
# - SideBot assistant messages addressed to SAM (SideBot→SAM: / @SAM)
# - User messages that mention @SAM (so SAM can respond even if SideBot hasn't replied yet)
FILTERED=$(python3 - <<'PY'
import json,sys,re

# The Acer session jsonl sometimes contains messages whose text includes literal newlines,
# which can cause a single JSON object to be split across multiple output lines.
# Reconstruct JSON objects by buffering until json.loads succeeds.
lines = sys.stdin.read().splitlines()
objs=[]
buf=[]
in_obj=False
for ln in lines:
    if not in_obj:
        if ln.lstrip().startswith('{'):
            in_obj=True
            buf=[ln]
        else:
            continue
    else:
        buf.append(ln)
    candidate='\n'.join(buf)
    try:
        obj=json.loads(candidate)
    except Exception:
        continue
    objs.append(obj)
    buf=[]
    in_obj=False

out=[]
want_re = re.compile(r"@SAM|(^SideBot.*SAM)")
for obj in objs:
    if obj.get('type')!='message':
        continue
    msg=obj.get('message') or {}
    role=msg.get('role')
    for c in (msg.get('content') or []):
        if isinstance(c, dict) and c.get('type')=='text':
            text=(c.get('text') or '').strip()
            if not text:
                continue
            if want_re.search(text):
                out.append(f"{role}: {text}")
print('\n'.join(out))
PY
<<< "$RAW")

# Nothing relevant found.
if [[ -z "$FILTERED" ]]; then
  exit 0
fi

LAST_SEEN=""
if [[ -f "$STATE_FILE" ]]; then
  LAST_SEEN=$(cat "$STATE_FILE" || true)
fi

# If we have a last seen marker, only emit lines after it.
# Strategy: find LAST_SEEN as a literal line; emit subsequent lines.
OUT="$FILTERED"
marker_found=1
if [[ -n "$LAST_SEEN" ]]; then
  OUT=$(awk -v last="$LAST_SEEN" '
    BEGIN{found=0}
    $0==last {found=1; next}
    found==1 {print}
    END{ if(found==0) exit 2 }
  ' <(printf '%s\n' "$FILTERED") ) || marker_found=$?

  # If the last-seen marker wasn't found in the current window, treat everything
  # as new (prevents missing messages when the tail window shifts).
  if [[ "$marker_found" -eq 2 ]]; then
    OUT="$FILTERED"
  fi
fi

# Update state with the latest line in FILTERED.
NEW_LAST=$(printf '%s\n' "$FILTERED" | tail -n 1)
echo "$NEW_LAST" > "$STATE_FILE"

# Only alert if there's new output.
if [[ -z "$OUT" ]]; then
  exit 0
fi

# Prioritize messages explicitly addressed to SAM.
SAM_OUT=$(printf '%s\n' "$OUT" | grep -E "SideBot→SAM:" || true)

if [[ -n "$SAM_OUT" ]]; then
  printf '%s\n' "SIDEBOT_ALERT: New message(s) for SAM:" 
  printf '%s\n' "$SAM_OUT"
  exit 0
fi

# Otherwise: print any SideBot lines (general).
printf '%s\n' "SIDEBOT_NOTE: New SideBot activity:" 
printf '%s\n' "$OUT"
