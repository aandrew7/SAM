#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "$0")/../.." >/dev/null && pwd)"
PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/sbin:$PATH"

tool_names=(
  nmap
  arp-scan
  iproute2
  iputils-ping
  traceroute
  tcpdump
  tshark
  netcat
  dnsutils
  avahi-utils
  smbclient
  rsync
  sshpass
  curl
  jq
  python3
  git
)
tool_commands=(
  nmap
  arp-scan
  ip
  ping
  traceroute
  tcpdump
  tshark
  netcat
  dig
  avahi-browse
  smbclient
  rsync
  sshpass
  curl
  jq
  python3
  git
)

export PS4='[check-toolbox] '

printf "Toolbox audit for Eden network caretaking (%s)\n" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
printf "%-20s %-12s %-40s\n" "Tool" "Status" "Notes"
printf "%-20s %-12s %-40s\n" "----" "------" "-----"
missing=()
for idx in "${!tool_names[@]}"; do
  tool="${tool_names[idx]}"
  cmd="${tool_commands[idx]}"
  if command -v "$cmd" >/dev/null 2>&1; then
    version="$("$cmd" --version 2>&1 | head -n1 | tr -s ' ' ' ' || true)"
    if [[ -z "$version" ]]; then
      version="$(command -v "$cmd" 2>/dev/null)"
    fi
    printf "%-20s %-12s %-40s\n" "$tool" "available" "$version"
  else
    printf "%-20s %-12s %-40s\n" "$tool" "missing" "Please install (apt/dnf/brew)"
    missing+=("$tool")
  fi
done

if [[ ${#missing[@]} -gt 0 ]]; then
  printf "\nMissing tools detected: %s\n" "${missing[*]}"
  echo "You can install them with sudo apt install ${missing[*]} (or your distro's package manager)."
else
  echo "All audited tools are present." 
fi

echo "Toolbox audit output also stored in ~/.clawdbot/network-toolbox.log" >> /dev/null
