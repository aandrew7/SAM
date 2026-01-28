#!/usr/bin/env bash
set -euo pipefail

repo="/home/greatcreations/clawd"
profile_dir="$HOME/.local/share/chrome-clawdbot-profile"
config="$HOME/.clawdbot/clawdbot.json"

mkdir -p "$profile_dir"

token=$(python3 - <<'PY' "$config"
import json, sys
path = sys.argv[1]
with open(path) as fh:
    cfg = json.load(fh)
print(cfg["gateway"]["auth"]["token"])
PY
)

url="http://127.0.0.1:18789/?token=$token"

cd "$repo"
./scripts/ensure-gateway.sh >/tmp/ensure-gateway.log 2>&1 || true
flatpak run com.google.Chrome --user-data-dir="$profile_dir" --app="$url" &
