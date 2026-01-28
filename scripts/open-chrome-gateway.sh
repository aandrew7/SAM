#!/usr/bin/env bash
set -euo pipefail

repo="/home/greatcreations/clawd"
config="$HOME/.clawdbot/clawdbot.json"

token=$(python3 - <<'PY' "$config"
import json, sys
path = sys.argv[1]
with open(path) as fh:
    cfg = json.load(fh)
try:
    token = cfg["gateway"]["auth"]["token"]
except KeyError:
    raise SystemExit("token not found in config")
print(token)
PY
)

url="http://127.0.0.1:18789/?token=$token"

cd "$repo"
./scripts/ensure-gateway.sh >/tmp/ensure-gateway.log 2>&1 || true

flatpak run com.google.Chrome --app="$url"
