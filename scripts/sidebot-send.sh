#!/usr/bin/env bash
set -euo pipefail

# Send a message to SideBot (agent:main:main on the Acer Gateway) via SSH tunnel.
# Token is read from the Acer each run (not stored locally).
#
# Convention for 3-way conversations:
#   - Use a clear prefix in the message body, e.g.:
#       "SAM→SideBot: ..."  (messages sent by this script)
#       "NINETENTWO→SideBot: ..." (messages you send directly)

ACER_SSH_TARGET=${ACER_SSH_TARGET:-"aandr@10.0.0.15"}
LOCAL_PORT=${SIDEBOT_LOCAL_PORT:-18790}
# SESSION_ID is now discovery-based; falling back to a known default if discovery fails.
DEFAULT_SESSION_ID="803e5e1f-4864-4faf-8371-b4868a38a11e"
SESSION_KEY=${SIDEBOT_SESSION_KEY:-"agent:main:main"}
FROM_TAG=${SIDEBOT_FROM_TAG:-"SAM→SideBot"}

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 \"message to SideBot\"" >&2
  echo "Tip: set SIDEBOT_FROM_TAG=\"SAM→SideBot\" (default)" >&2
  exit 2
fi

RAW_MSG="$*"
# Avoid double-prefixing if caller already included a routing tag.
if [[ "$RAW_MSG" =~ ^${FROM_TAG}:\  ]] || [[ "$RAW_MSG" =~ ^SAM→SideBot:\  ]] || [[ "$RAW_MSG" =~ ^NINETENTWO→SideBot:\  ]]; then
  MSG="$RAW_MSG"
else
  MSG="$FROM_TAG: $RAW_MSG"
fi

# Hard block: never send "quick check-in" spam into SideBot chat.
if grep -qiE "quick check-in|any tasks waiting for me\?" <<<"$MSG"; then
  echo "Refusing to send blocked 'quick check-in' message." >&2
  exit 3
fi

tunnel() {
  "$(dirname "$0")/sidebot-tunnel.sh" "$@" >/dev/null
}

read_token() {
  local line token
  line=$(ssh \
    -o BatchMode=yes \
    -o ConnectTimeout=5 \
    -o ServerAliveInterval=5 \
    -o ServerAliveCountMax=1 \
    "$ACER_SSH_TARGET" \
    "cmd /c findstr /I CLAWDBOT_GATEWAY_TOKEN %USERPROFILE%\\.clawdbot\\gateway.cmd" \
    | tr -d "\r")
  token=${line#*=}
  token=$(echo -n "$token" | tr -d " \n")
  if [[ ${#token} -lt 20 ]]; then
    echo "Failed to read Acer gateway token (got len=${#token})." >&2
    return 1
  fi
  echo -n "$token"
}

discover_session_id() {
  local token="$1"
  local sid
  # Try to find the most recently active session for the main agent on the Acer.
  sid=$(clawdbot gateway call sessions.list \
    --url "ws://127.0.0.1:${LOCAL_PORT}" \
    --token "$token" \
    --params '{"limit":1}' \
    --json 2>/dev/null | jq -r '.result.sessions[0].sessionId // empty')
  
  if [[ -z "$sid" ]]; then
    echo "$DEFAULT_SESSION_ID"
  else
    echo "$sid"
  fi
}

health_ok() {
  local token="$1"
  local health_timeout_ms=${SIDEBOT_HEALTH_TIMEOUT_MS:-2000}
  clawdbot gateway health \
    --url "ws://127.0.0.1:${LOCAL_PORT}" \
    --token "$token" \
    --timeout "$health_timeout_ms" \
    >/dev/null 2>&1
}

send_once() {
  local token="$1"
  local sid="$2"
  local idemp params
  idemp="sidebot-$(date +%s%N)"

  # Tunables
  local expect_final=${SIDEBOT_EXPECT_FINAL:-0}
  local call_timeout_ms=${SIDEBOT_SEND_TIMEOUT_MS:-15000}
  local agent_timeout_s=${SIDEBOT_AGENT_TIMEOUT_S:-30}

  params=$(jq -nc \
    --arg msg "$MSG" \
    --arg sid "$sid" \
    --arg sk "$SESSION_KEY" \
    --arg idem "$idemp" \
    --argjson t "$agent_timeout_s" \
    '{message:$msg, sessionId:$sid, sessionKey:$sk, channel:"webchat", deliver:false, timeout:$t, idempotencyKey:$idem}'
  )

  if [[ "$expect_final" == "1" ]]; then
    clawdbot gateway call agent \
      --url "ws://127.0.0.1:${LOCAL_PORT}" \
      --token "$token" \
      --params "$params" \
      --expect-final \
      --timeout "$call_timeout_ms" \
      --json \
    | jq -r '.result.payloads[]?.text? // empty'
  else
    # Fire-and-forget: do not wait for final tool result (prevents hangs when SideBot is busy).
    clawdbot gateway call agent \
      --url "ws://127.0.0.1:${LOCAL_PORT}" \
      --token "$token" \
      --params "$params" \
      --timeout "$call_timeout_ms" \
      --json \
    >/dev/null
  fi
}

# Ensure tunnel, then read token.
tunnel
TOKEN=$(read_token)

# If health check fails (stale tunnel / wrong listener), restart tunnel once and retry.
if ! health_ok "$TOKEN"; then
  tunnel --restart
  TOKEN=$(read_token)
  health_ok "$TOKEN" || {
    echo "SideBot gateway still unhealthy after tunnel restart." >&2
    exit 1
  }
fi

# Discover current session ID
SID=$(discover_session_id "$TOKEN")

# Try send; on auth/tunnel failure, restart tunnel once and retry.
if ! send_once "$TOKEN" "$SID"; then
  tunnel --restart
  TOKEN=$(read_token)
  health_ok "$TOKEN" || {
    echo "SideBot gateway unhealthy after send failure + tunnel restart." >&2
    exit 1
  }
  SID=$(discover_session_id "$TOKEN")
  send_once "$TOKEN" "$SID"
fi
