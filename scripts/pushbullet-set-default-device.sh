#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  cat <<'EOF'
Usage: pushbullet-set-default-device.sh <device-name>
EOF
  exit 1
fi

device="$1"
file="$HOME/.pushbullet-default-device"

echo "$device" > "$file"
chmod 600 "$file"
echo "Default Pushbullet device set to '$device'."
