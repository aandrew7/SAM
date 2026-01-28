#!/usr/bin/env bash
set -euo pipefail

packages=(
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

echo "The Eden network toolbox installer will install the following packages:" >&2
printf "  %s\n" "${packages[@]}"

echo "" >&2
read -rp "Proceed with sudo apt install? (only do this if you reviewed the risk) [y/N]: " response
if [[ "${response,,}" != "y" ]]; then
  echo "Aborting toolbox install. Run the script again when ready." >&2
  exit 1
fi

cmd=(sudo apt update)
printf "%s\n" "${cmd[@]}"
"${cmd[@]}"

cmd=(sudo apt install -y --no-install-recommends "${packages[@]}")
printf "%s\n" "${cmd[@]}"
"${cmd[@]}"

echo "Toolbox install complete. If any packages failed, rerun the script once the repo issues are resolved." >&2
