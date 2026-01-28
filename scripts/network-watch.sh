#!/usr/bin/env bash
set -euo pipefail
LOGFILE="/home/greatcreations/clawd/network-watch.log"
TIMESTAMP="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
{
  echo "---- $TIMESTAMP UTC ----"
  echo "Host: $(hostname)"
  echo "Uptime:"; uptime
  echo "Interfaces:"; ip address
  echo "Routes:"; ip route show
  echo "Listening sockets:"; ss -tunap
  echo "Network stats:"; cat /proc/net/dev
  echo "DNS config:"; cat /etc/resolv.conf
  echo "iptables nat (if available):"; if command -v iptables >/dev/null 2>&1; then iptables -t nat -L; else echo "(iptables not installed)"; fi
  echo "ip6tables nat (if available):"; if command -v ip6tables >/dev/null 2>&1; then ip6tables -t nat -L; else echo "(ip6tables not installed)"; fi
  echo
} >> "$LOGFILE"
