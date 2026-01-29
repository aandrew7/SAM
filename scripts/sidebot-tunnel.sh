#!/usr/bin/env bash
set -euo pipefail

# Opens (or reuses) an SSH local port-forward to the Acer Clawdbot Gateway.
# Default: local ws/http on 127.0.0.1:18790 -> acer 127.0.0.1:18789

ACER_SSH_TARGET=${ACER_SSH_TARGET:-"aandr@10.0.0.15"}
LOCAL_PORT=${SIDEBOT_LOCAL_PORT:-18790}
REMOTE_PORT=${SIDEBOT_REMOTE_PORT:-18789}
PIDFILE=${SIDEBOT_TUNNEL_PIDFILE:-"/tmp/sidebot-gateway-tunnel.pid"}

is_listening() {
  lsof -iTCP:${LOCAL_PORT} -sTCP:LISTEN -n -P >/dev/null 2>&1
}

restart=0
if [[ "${1:-}" == "--restart" ]]; then
  restart=1
fi

if is_listening && [[ $restart -eq 0 ]]; then
  echo "Tunnel already listening on 127.0.0.1:${LOCAL_PORT}"
  exit 0
fi

# If something is already listening and we asked for restart, kill the actual listener.
if is_listening && [[ $restart -eq 1 ]]; then
  # Kill whatever owns the listening socket (PID file can go stale).
  listen_pids=$(lsof -t -iTCP:${LOCAL_PORT} -sTCP:LISTEN 2>/dev/null || true)
  if [[ -n "${listen_pids:-}" ]]; then
    for p in $listen_pids; do
      kill "$p" >/dev/null 2>&1 || true
    done
    sleep 0.2
  fi
  rm -f "$PIDFILE" || true
fi

# If PID file exists but no listener, remove it.
if [[ -f "$PIDFILE" ]]; then
  rm -f "$PIDFILE" || true
fi

# Background tunnel
nohup ssh \
  -o BatchMode=yes \
  -o ExitOnForwardFailure=yes \
  -o ConnectTimeout=5 \
  -o ServerAliveInterval=5 \
  -o ServerAliveCountMax=1 \
  -N \
  -L ${LOCAL_PORT}:127.0.0.1:${REMOTE_PORT} \
  "${ACER_SSH_TARGET}" \
  >/tmp/sidebot-tunnel.out 2>/tmp/sidebot-tunnel.err &

echo $! > "$PIDFILE"

# Wait briefly for listener
for _ in 1 2 3 4 5; do
  if is_listening; then
    echo "Tunnel up: http://127.0.0.1:${LOCAL_PORT}/ (ws://127.0.0.1:${LOCAL_PORT})"
    exit 0
  fi
  sleep 0.2
done

echo "Tunnel failed to start. Check /tmp/sidebot-tunnel.err" >&2
exit 1
